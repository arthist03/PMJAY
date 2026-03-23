import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../models/smart_search_result.dart';
import 'ai_usage_tracker_service.dart';
import '../utils/dev_http_client.dart';

class SmartSearchService extends ChangeNotifier {
  // Server URL for AI-powered search
  static const String _defaultBaseUrl = 'https://medi-packages-server--claimsureadmin.replit.app';
  static const Set<String> _genericMedicalTerms = {
    'surgery',
    'surgeries',
    'surgical',
    'procedure',
    'procedures',
    'operation',
    'operations',
    'management',
    'care',
    'package',
    'packages',
    'treatment',
    'treatments',
  };

  bool _isSearching = false;
  SmartSearchResult? _result;
  SearchMode _searchMode = SearchMode.normal;
  List<String> _symptoms = [];
  String _error = '';
  String _baseUrl;
  late final http.Client _httpClient;

  // Combined search inputs
  String _procedure = '';
  String _disease = '';

  // Cached package data for local search
  List<Map<String, dynamic>> _maaPackages = [];
  List<Map<String, dynamic>> _roboticPackages = [];
  bool _isLoaded = false;

  SmartSearchService({String? baseUrl}) : _baseUrl = baseUrl ?? _defaultBaseUrl {
    // Use custom HTTP client for ngrok SSL compatibility
    _httpClient = DevHttpClient.createClient();
  }

  // Getters
  bool get isSearching => _isSearching;
  SmartSearchResult? get result => _result;
  SearchMode get searchMode => _searchMode;
  List<String> get symptoms => _symptoms;
  String get error => _error;
  bool get isLoaded => _isLoaded;
  String get procedure => _procedure;
  String get disease => _disease;

  void setBaseUrl(String url) {
    _baseUrl = url;
    notifyListeners();
  }

  void setSearchMode(SearchMode mode) {
    _searchMode = mode;
    notifyListeners();
  }

  void setProcedure(String procedure) {
    _procedure = procedure.trim();
    notifyListeners();
  }

  void setDisease(String disease) {
    _disease = disease.trim();
    notifyListeners();
  }

  void clearProcedureAndDisease() {
    _procedure = '';
    _disease = '';
    notifyListeners();
  }

  void addSymptom(String symptom) {
    if (symptom.trim().isNotEmpty && !_symptoms.contains(symptom.trim())) {
      _symptoms.add(symptom.trim());
      notifyListeners();
    }
  }

  void removeSymptom(String symptom) {
    _symptoms.remove(symptom);
    notifyListeners();
  }

  void clearSymptoms() {
    _symptoms.clear();
    notifyListeners();
  }

  void clearSearch() {
    _result = null;
    _error = '';
    _isSearching = false;
    notifyListeners();
  }

  /// Load packages from local JSON assets
  Future<void> loadPackages() async {
    if (_isLoaded) return;

    try {
      final maaJson = await rootBundle.loadString('assets/maa_packages.json');
      _maaPackages = List<Map<String, dynamic>>.from(jsonDecode(maaJson));

      final roboticJson = await rootBundle.loadString('assets/maa_robotic_surgeries.json');
      _roboticPackages = List<Map<String, dynamic>>.from(jsonDecode(roboticJson));

      _isLoaded = true;
      debugPrint('Loaded ${_maaPackages.length} MAA + ${_roboticPackages.length} robotic packages');
    } catch (e) {
      debugPrint('Error loading packages: $e');
      _error = 'Failed to load packages';
    }
  }

  String _getModeString() {
    switch (_searchMode) {
      case SearchMode.normal:
        return 'normal';
      case SearchMode.smart:
        return 'smart';
    }
  }

  /// Main search method - routes to local or AI based on mode
  Future<SmartSearchResult?> search(String query) async {
    // For smart mode, allow search even with empty query if procedure/disease is set
    final hasInput = query.trim().isNotEmpty || _procedure.isNotEmpty || _disease.isNotEmpty;

    if (!hasInput) {
      _result = null;
      _error = '';
      notifyListeners();
      return null;
    }

    _isSearching = true;
    _error = '';
    notifyListeners();

    try {
      if (_searchMode == SearchMode.normal) {
        // LOCAL SEARCH - No AI needed
        _result = await _searchLocal(query);
      } else {
        // Smart mode keeps AI recommendations, but always merges full local matches for complete package listing.
        final aiResult = await _searchWithAI(query);
        final localResult = await _searchLocal(query);
        _result = _mergeSmartAndLocalResults(aiResult, localResult, query);
      }
    } catch (e) {
      debugPrint('Search error: $e');
      _error = 'Search failed: $e';
      _result = null;
    }

    _isSearching = false;
    notifyListeners();
    return _result;
  }

  /// AI-powered search via server (for Smart mode)
  Future<SmartSearchResult?> _searchWithAI(String query) async {
    try {
      final limitStatus = await AiUsageTrackerService.getLimitStatus();
      if (!limitStatus.allowed) {
        _error = 'Today\'s AI limit reached (${limitStatus.usedToday}/${limitStatus.limit}). Please contact Super Admin.';
        return null;
      }

      final requestPayload = {
        'query': query,
        'mode': _getModeString(),
        'procedure': _procedure,
        'disease': _disease,
        'symptoms': _symptoms,
        'limit': 10,
      };

      final response = await _httpClient.post(
        Uri.parse('$_baseUrl/smart-search'),
        headers: {
          'Content-Type': 'application/json',
          'X-API-Key': 'maa_yojana_secret_token_123',
          'ngrok-skip-browser-warning': 'true', // Skip ngrok browser warning
          'User-Agent': 'MaaYojanaApp/1.0', // Required for ngrok
        },
        body: jsonEncode(requestPayload),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final usage = _extractUsageFromResponse(data);
        final fallbackPromptText = '${requestPayload['query']} | ${requestPayload['procedure']} | ${requestPayload['disease']} | ${(_symptoms).join(' ')}';
        final fallbackCompletionText = '${data['doctor_reasoning'] ?? ''} ${response.body}';

        final promptTokens = usage['promptTokens'] ?? _estimateTokensFromText(fallbackPromptText);
        final completionTokens = usage['completionTokens'] ?? _estimateTokensFromText(fallbackCompletionText);

        await AiUsageTrackerService.recordSmartSearch(
          promptTokens: promptTokens,
          completionTokens: completionTokens,
        );

        return SmartSearchResult.fromJson(data);
      } else {
        _error = 'Server error: ${response.statusCode}';
        return null;
      }
    } catch (e) {
      debugPrint('AI search error: $e');
      _error = 'AI server unavailable. Try Normal mode for offline search.';
      return null;
    }
  }

  int _estimateTokensFromText(String text) {
    final normalized = text.trim();
    if (normalized.isEmpty) return 0;
    return (normalized.length / 4).ceil();
  }

  Map<String, int?> _extractUsageFromResponse(dynamic data) {
    if (data is! Map<String, dynamic>) {
      return {'promptTokens': null, 'completionTokens': null};
    }

    dynamic usage = data['usage'] ?? data['token_usage'];
    if (usage == null && data['meta'] is Map<String, dynamic>) {
      usage = (data['meta'] as Map<String, dynamic>)['usage'];
    }

    if (usage is! Map<String, dynamic>) {
      return {'promptTokens': null, 'completionTokens': null};
    }

    int? asInt(dynamic value) {
      final parsed = int.tryParse(value?.toString() ?? '');
      if (parsed == null || parsed < 0) return null;
      return parsed;
    }

    return {
      'promptTokens': asInt(usage['prompt_tokens'] ?? usage['promptTokens'] ?? usage['input_tokens'] ?? usage['inputTokens']),
      'completionTokens': asInt(usage['completion_tokens'] ?? usage['completionTokens'] ?? usage['output_tokens'] ?? usage['outputTokens']),
    };
  }

  /// Local search from JSON files (for Normal mode)
  Future<SmartSearchResult?> _searchLocal(String query) async {
    await loadPackages();

    final allPackages = [..._maaPackages, ..._roboticPackages];
    final queryLower = query.toLowerCase().trim();
    final intent = _parseIntentQuery(queryLower);
    final allTerms = intent['allTerms'] as Set<String>;
    final primaryTerms = intent['primaryTerms'] as Set<String>;
    final secondaryTerms = intent['secondaryTerms'] as Set<String>;
    final primaryPhrase = intent['primaryPhrase'] as String;

    // Search and score packages
    List<Map<String, dynamic>> matchedPackages = allPackages.where((pkg) {
      final name = (pkg['PACKAGE NAME'] ?? pkg['Package Name'] ?? '').toString().toLowerCase();
      final code = (pkg['PACKAGE CODE'] ?? '').toString().toLowerCase();
      final speciality = (pkg['SPECIALITY'] ?? pkg['Speciality'] ?? pkg['SPECIALITY NAME'] ?? '').toString().toLowerCase();
      final category = (pkg['PACKAGE CATEGORY'] ?? pkg['PACKAGE TYPE'] ?? '').toString().toLowerCase();
      final implant = (pkg['IMPLANT PACKAGE'] ?? pkg['IMPLANT'] ?? '').toString().toLowerCase();
      final stratification = (pkg['PACKAGE STRATIFICATION'] ?? pkg['STRATIFICATION PACKAGE'] ?? '').toString().toLowerCase();
      final searchableText = '$name $code $speciality $category $implant $stratification';

      if (queryLower.isNotEmpty && searchableText.contains(queryLower)) {
        return true;
      }

      return _matchesSearchTerms(searchableText, allTerms);
    }).toList();

    // Score and sort
    matchedPackages.sort((a, b) {
      final exactA = _exactMatchPriority(a, queryLower);
      final exactB = _exactMatchPriority(b, queryLower);
      if (exactA != exactB) {
        return exactB.compareTo(exactA);
      }

      final scoreA = _calculateScore(
        a,
        queryLower,
        allTerms,
        primaryTerms,
        secondaryTerms,
        primaryPhrase,
      );
      final scoreB = _calculateScore(
        b,
        queryLower,
        allTerms,
        primaryTerms,
        secondaryTerms,
        primaryPhrase,
      );
      return scoreB.compareTo(scoreA);
    });

    // Return all matched results
    return _buildSearchResult(matchedPackages, query);
  }

  int _calculateScore(
    Map<String, dynamic> pkg,
    String query,
    Set<String> terms,
    Set<String> primaryTerms,
    Set<String> secondaryTerms,
    String primaryPhrase,
  ) {
    int score = 0;
    final name = (pkg['PACKAGE NAME'] ?? pkg['Package Name'] ?? '').toString().toLowerCase();
    final code = (pkg['PACKAGE CODE'] ?? '').toString().toLowerCase();
    final speciality = (pkg['SPECIALITY'] ?? pkg['Speciality'] ?? pkg['SPECIALITY NAME'] ?? '').toString().toLowerCase();
    final category = (pkg['PACKAGE CATEGORY'] ?? pkg['PACKAGE TYPE'] ?? '').toString().toLowerCase();
    final searchableText = '$name $code $speciality $category';

    if (primaryPhrase.isNotEmpty && name.contains(primaryPhrase)) score += 260;
    if (primaryPhrase.isNotEmpty && searchableText.contains(primaryPhrase)) score += 140;
    if (query.isNotEmpty && code == query) score += 180;
    if (query.isNotEmpty && code.contains(query)) score += 120;
    if (query.isNotEmpty && name.contains(query)) score += 90;
    if (query.isNotEmpty && searchableText.contains(query)) score += 50;

    for (final term in terms) {
      if (term.length < 2) continue;

      final isPrimary = primaryTerms.contains(term);
      final isSecondary = secondaryTerms.contains(term);
      final weightBoost = isPrimary ? 2 : (isSecondary ? 1 : 0);

      if (name.contains(term)) {
        score += 28 + (12 * weightBoost);
      } else if (speciality.contains(term) || category.contains(term)) {
        score += 18 + (8 * weightBoost);
      } else if (searchableText.contains(term)) {
        score += 10 + (5 * weightBoost);
      }

      if (_hasPrefixTokenMatch(name, term)) {
        score += 10 + (4 * weightBoost);
      }
    }

    return score;
  }

  int _exactMatchPriority(Map<String, dynamic> pkg, String query) {
    if (query.isEmpty) return 0;

    final name = (pkg['PACKAGE NAME'] ?? pkg['Package Name'] ?? '').toString().toLowerCase().trim();
    final code = (pkg['PACKAGE CODE'] ?? '').toString().toLowerCase().trim();
    final speciality = (pkg['SPECIALITY'] ?? pkg['Speciality'] ?? pkg['SPECIALITY NAME'] ?? '')
        .toString()
        .toLowerCase()
        .trim();
    final q = query.trim();

    final nameTokens = name.split(RegExp(r'[^a-z0-9]+')).where((t) => t.isNotEmpty).toSet();
    final codeTokens = code.split(RegExp(r'[^a-z0-9]+')).where((t) => t.isNotEmpty).toSet();
    final specTokens = speciality.split(RegExp(r'[^a-z0-9]+')).where((t) => t.isNotEmpty).toSet();

    if (code == q) return 5;
    if (name == q) return 4;
    if (nameTokens.contains(q) || codeTokens.contains(q)) return 4;
    if (' $name '.contains(' $q ')) return 3;
    if (specTokens.contains(q) || ' $speciality '.contains(' $q ')) return 2;
    return 0;
  }

  Map<String, Object> _parseIntentQuery(String queryLower) {
    final segments = queryLower
        .split(RegExp(r'[,;|]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final primaryPhrase = segments.isNotEmpty ? segments.first : queryLower;
    final secondaryPhrase = segments.length > 1 ? segments.skip(1).join(' ') : '';

    final primaryTerms = _preferSpecificTerms(_expandQueryTerms(primaryPhrase));
    final secondaryTerms = _preferSpecificTerms(_expandQueryTerms(secondaryPhrase));
    final allTerms = <String>{...primaryTerms, ...secondaryTerms};
    final primaryCorePhrase = _buildCorePhrase(primaryPhrase);

    if (allTerms.isEmpty && queryLower.isNotEmpty) {
      allTerms.addAll(_expandQueryTerms(queryLower));
    }

    return {
      'primaryPhrase': primaryCorePhrase,
      'primaryTerms': primaryTerms,
      'secondaryTerms': secondaryTerms,
      'allTerms': allTerms,
    };
  }

  bool _isGenericMedicalTerm(String term) {
    return _genericMedicalTerms.contains(term);
  }

  Set<String> _preferSpecificTerms(Set<String> terms) {
    if (terms.isEmpty) return terms;

    final specificTerms = terms.where((term) => !_isGenericMedicalTerm(term)).toSet();
    return specificTerms.isNotEmpty ? specificTerms : terms;
  }

  String _buildCorePhrase(String phrase) {
    final tokens = phrase
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.isNotEmpty)
        .toList();

    if (tokens.isEmpty) return phrase;

    final specificTokens = tokens.where((t) => !_isGenericMedicalTerm(t)).toList();
    return (specificTokens.isNotEmpty ? specificTokens : tokens).join(' ').trim();
  }

  Set<String> _expandQueryTerms(String queryLower) {
    final baseTerms = queryLower
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length >= 2)
        .toSet();

    final expanded = <String>{...baseTerms};

    for (final term in baseTerms) {
      if (term.endsWith('ies') && term.length > 3) {
        expanded.add('${term.substring(0, term.length - 3)}y');
      }
      if (term.endsWith('es') && term.length > 3) {
        expanded.add(term.substring(0, term.length - 2));
      }
      if (term.endsWith('s') && term.length > 3) {
        expanded.add(term.substring(0, term.length - 1));
      } else if (term.length > 2) {
        expanded.add('${term}s');
      }
      if (term.endsWith('ing') && term.length > 5) {
        expanded.add(term.substring(0, term.length - 3));
      }
      if (term.endsWith('ed') && term.length > 4) {
        expanded.add(term.substring(0, term.length - 2));
      }
    }

    return expanded;
  }

  bool _matchesSearchTerms(String searchableText, Set<String> terms) {
    if (terms.isEmpty) return false;

    final tokens = searchableText
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length >= 2)
        .toList();

    for (final term in terms) {
      if (searchableText.contains(term)) {
        return true;
      }

      for (final token in tokens) {
        if (term.length >= 3 && token.length >= 3) {
          if (token.startsWith(term) || term.startsWith(token)) {
            return true;
          }
        }
      }
    }

    return false;
  }

  bool _hasPrefixTokenMatch(String searchableText, String term) {
    if (term.length < 3) return false;

    final tokens = searchableText
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length >= 3);

    for (final token in tokens) {
      if (token.startsWith(term) || term.startsWith(token)) {
        return true;
      }
    }

    return false;
  }

  SmartSearchResult _mergeSmartAndLocalResults(
    SmartSearchResult? aiResult,
    SmartSearchResult? localResult,
    String query,
  ) {
    if (aiResult == null) {
      return localResult ??
          SmartSearchResult(
            doctorReasoning: 'No packages found for "$query". Try different keywords.',
            rawPackages: const [],
          );
    }

    if (localResult == null || localResult.rawPackages.isEmpty) {
      return aiResult;
    }

    final mergedRaw = _mergeRawPackages(aiResult.rawPackages, localResult.rawPackages, query);

    return SmartSearchResult(
      mainPackage: aiResult.mainPackage ?? localResult.mainPackage,
      autoImplant: aiResult.autoImplant ?? localResult.autoImplant,
      suggestedAddons: aiResult.suggestedAddons.isNotEmpty
          ? aiResult.suggestedAddons
          : localResult.suggestedAddons,
      blockedRules: aiResult.blockedRules,
      doctorReasoning: aiResult.doctorReasoning.isNotEmpty
          ? aiResult.doctorReasoning
          : localResult.doctorReasoning,
      rawPackages: mergedRaw,
      approvalLikelihood: aiResult.approvalLikelihood.isNotEmpty
          ? aiResult.approvalLikelihood
          : localResult.approvalLikelihood,
    );
  }

  List<RawPackage> _mergeRawPackages(
    List<RawPackage> primary,
    List<RawPackage> secondary,
    String query,
  ) {
    final byCode = <String, RawPackage>{};

    for (final item in primary) {
      byCode[item.code] = item;
    }

    for (final item in secondary) {
      byCode.putIfAbsent(item.code, () => item);
    }

    final merged = byCode.values.toList();
    final queryLower = query.toLowerCase().trim();

    merged.sort((a, b) {
      final exactA = _rawExactMatchPriority(a, queryLower);
      final exactB = _rawExactMatchPriority(b, queryLower);
      if (exactA != exactB) return exactB.compareTo(exactA);
      return 0;
    });

    return merged;
  }

  int _rawExactMatchPriority(RawPackage pkg, String queryLower) {
    if (queryLower.isEmpty) return 0;

    final name = pkg.name.toLowerCase().trim();
    final code = pkg.code.toLowerCase().trim();
    final speciality = pkg.speciality.toLowerCase().trim();
    final queryTokens = queryLower
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.isNotEmpty)
        .toList();

    final nameTokens = name.split(RegExp(r'[^a-z0-9]+')).where((t) => t.isNotEmpty).toSet();
    final codeTokens = code.split(RegExp(r'[^a-z0-9]+')).where((t) => t.isNotEmpty).toSet();
    final specTokens = speciality.split(RegExp(r'[^a-z0-9]+')).where((t) => t.isNotEmpty).toSet();

    if (code == queryLower) return 6;
    if (name == queryLower) return 5;

    if (queryTokens.length == 1) {
      final token = queryTokens.first;
      if (nameTokens.contains(token)) return 5;
      if (codeTokens.contains(token)) return 4;
      if (specTokens.contains(token)) return 3;
    }

    if (' $name '.contains(' $queryLower ')) return 4;
    if (' $speciality '.contains(' $queryLower ')) return 2;
    return 0;
  }

  /// Helper to identify package type based on name and rate
  Map<String, bool> _identifyPackageType(String name, double rate, String implantField) {
    final nameUpper = name.toUpperCase();
    final isImplant = implantField.toUpperCase().contains('IMPLANT') &&
                     !implantField.toUpperCase().contains('NO IMPLANT');

    return {
      'isSurgical': rate > 0 && nameUpper.contains('[REGULAR PROCEDURE]'),
      'isMedicalManagement': rate == 0 && !nameUpper.contains('[ADD'),
      'isStandalone': nameUpper.contains('[STAND-ALONE]') || nameUpper.contains('[STAND ALONE]'),
      'isAddon': nameUpper.contains('[ADD-ON') || nameUpper.contains('[ADD ON') || nameUpper.contains('ADDON'),
      'isImplant': isImplant,
      'isExtendedLOS': nameUpper.contains('EXTENDED LOS'),
    };
  }

  /// Validate if two packages can be combined based on booking rules
  String? _validatePackageCombination(
    Map<String, bool> mainType,
    Map<String, bool> candidateType,
    String candidateCode,
  ) {
    // Rule 2: Stand-alone packages cannot be booked with any other package
    if (candidateType['isStandalone'] == true) {
      return 'Rule 2: $candidateCode is Stand-alone - cannot combine with any other package';
    }

    if (mainType['isStandalone'] == true) {
      return 'Rule 2: Main package is Stand-alone - cannot add $candidateCode';
    }

    // Rule 1: Surgical and medical management packages cannot be booked together
    if (mainType['isSurgical'] == true && candidateType['isMedicalManagement'] == true) {
      return 'Rule 1: Cannot combine surgical package with medical management ($candidateCode)';
    }

    if (mainType['isMedicalManagement'] == true && candidateType['isSurgical'] == true) {
      return 'Rule 1: Cannot combine medical management package with surgical ($candidateCode)';
    }

    // Rule 5: Extended length of stay can ONLY be booked with surgery packages
    if (candidateType['isExtendedLOS'] == true && mainType['isSurgical'] != true) {
      return 'Rule 5: Extended LOS ($candidateCode) can only be booked with surgery packages';
    }

    return null; // Valid combination
  }

  SmartSearchResult _buildSearchResult(List<Map<String, dynamic>> packages, String query) {
    if (packages.isEmpty) {
      return SmartSearchResult(
        doctorReasoning: 'No packages found for "$query". Try different keywords.',
        rawPackages: [],
      );
    }

    PackageResult? mainPackage;
    Map<String, bool>? mainPackageType;
    PackageResult? autoImplant;
    List<PackageResult> addons = [];
    List<String> blockedRules = [];
    List<RawPackage> rawPackages = [];

    for (final pkg in packages) {
      final name = (pkg['PACKAGE NAME'] ?? pkg['Package Name'] ?? '').toString();
      final code = (pkg['PACKAGE CODE'] ?? '').toString();
      final rate = pkg['RATE'] ?? pkg['Rate'] ?? 0;
      final speciality = (pkg['SPECIALITY'] ?? pkg['Speciality'] ?? pkg['SPECIALITY NAME'] ?? '').toString();
      final category = (pkg['PACKAGE CATEGORY'] ?? pkg['PACKAGE TYPE'] ?? '').toString();
      final implantField = (pkg['IMPLANT PACKAGE'] ?? '').toString();

      final rateNum = rate is num ? rate.toDouble() : double.tryParse(rate.toString()) ?? 0;
      final packageType = _identifyPackageType(name, rateNum, implantField);

      // Add to raw packages
      rawPackages.add(RawPackage(
        code: code,
        name: name.split('\n').first,
        rate: rateNum,
        speciality: speciality,
      ));

      // Select main package (first non-addon, non-implant package)
      if (mainPackage == null && !packageType['isAddon']! && !packageType['isImplant']!) {
        mainPackage = PackageResult(
          packageCode: code,
          packageName: name,
          rate: rateNum,
          speciality: speciality,
          category: category,
          isMain: true,
        );
        mainPackageType = packageType;
        continue;
      }

      // Skip if no main package yet
      if (mainPackage == null || mainPackageType == null) continue;

      // Rule 4: Auto-suggest implant packages with compatible procedures
      if (packageType['isImplant']! && autoImplant == null) {
        final validationError = _validatePackageCombination(mainPackageType, packageType, code);
        if (validationError == null) {
          autoImplant = PackageResult(
            packageCode: code,
            packageName: name,
            rate: rateNum,
            speciality: speciality,
            category: category,
            isImplant: true,
            medicalReason: 'Rule 4: Auto-suggested implant for procedure',
          );
        } else {
          blockedRules.add(validationError);
        }
        continue;
      }

      // Rule 3: Add-on packages can be booked with regular packages (with validation)
      if (packageType['isAddon']! && addons.length < 5) {
        final validationError = _validatePackageCombination(mainPackageType, packageType, code);
        if (validationError == null) {
          addons.add(PackageResult(
            packageCode: code,
            packageName: name,
            rate: rateNum,
            speciality: speciality,
            category: category,
            isAddon: true,
            medicalReason: 'Rule 3: Compatible add-on package',
          ));
        } else {
          blockedRules.add(validationError);
        }
      }
    }

    // Generate reasoning with business rules explanation
    final reasoning = StringBuffer();
    reasoning.writeln('📋 Smart Search Results for "$query"');
    reasoning.writeln('─' * 50);

    if (mainPackage != null) {
      final pkgType = mainPackageType!['isSurgical']! ? 'Surgical' :
                     mainPackageType['isMedicalManagement']! ? 'Medical Management' :
                     mainPackageType['isStandalone']! ? 'Stand-alone' : 'Regular';
      reasoning.writeln('\n✅ PRIMARY PACKAGE:');
      reasoning.writeln('   Code: ${mainPackage.packageCode}');
      reasoning.writeln('   Type: $pkgType');
      reasoning.writeln('   Rate: ₹${mainPackage.rate.toStringAsFixed(0)}');
    }

    if (autoImplant != null) {
      reasoning.writeln('\n💎 AUTO-SUGGESTED IMPLANT:');
      reasoning.writeln('   Code: ${autoImplant.packageCode}');
      reasoning.writeln('   Rate: ₹${autoImplant.rate.toStringAsFixed(0)}');
    }

    if (addons.isNotEmpty) {
      reasoning.writeln('\n➕ COMPATIBLE ADD-ONS (${addons.length}):');
      for (final addon in addons.take(3)) {
        final addonTypeDesc = addon.packageName.toUpperCase().contains('EXTENDED LOS')
            ? 'Extended LOS' : 'Add-on';
        reasoning.writeln('   • ${addon.packageCode} ($addonTypeDesc)');
      }
    }

    if (blockedRules.isNotEmpty) {
      reasoning.writeln('\n⚠️ BLOCKED COMBINATIONS:');
      for (final rule in blockedRules.take(5)) {
        reasoning.writeln('   • $rule');
      }
    }

    reasoning.writeln('\n💡 Business Rules Applied:');
    reasoning.writeln('   1. Surgical ⚔️ Medical Management packages');
    reasoning.writeln('   2. Stand-alone packages cannot combine');
    reasoning.writeln('   3. Add-ons can combine with regular packages');
    reasoning.writeln('   4. Implants auto-suggested with procedures');
    reasoning.writeln('   5. Extended LOS only with surgery packages');

    return SmartSearchResult(
      mainPackage: mainPackage,
      autoImplant: autoImplant,
      suggestedAddons: addons,
      blockedRules: blockedRules,
      doctorReasoning: reasoning.toString(),
      rawPackages: rawPackages,
    );
  }

  void clearResult() {
    _result = null;
    _error = '';
    notifyListeners();
  }

  @override
  void dispose() {
    _httpClient.close();
    super.dispose();
  }
}
