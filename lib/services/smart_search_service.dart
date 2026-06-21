import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:fuzzy_bolt/fuzzy_bolt.dart';
import '../models/smart_search_result.dart';
import '../config/app_config.dart';
import 'ai_usage_tracker_service.dart';
import 'interaction_intelligence_service.dart';
import 'intelligence_cache.dart';
import '../utils/dev_http_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_logger.dart';

/// Represents a parsed implant or stratification reference from the package data
class ParsedPackageReference {
  final String code;
  final String name;
  final String description;
  final String procedureType;
  final String implantType;
  final double rate;
  final int? maxQuantity;

  ParsedPackageReference({
    required this.code,
    required this.name,
    required this.description,
    required this.procedureType,
    required this.implantType,
    required this.rate,
    this.maxQuantity,
  });

  @override
  String toString() =>
      'ParsedPackageReference(code: $code, name: $name, rate: $rate, type: $implantType, max: $maxQuantity)';
}

class SmartSearchService extends ChangeNotifier {
  // Server URL for AI-powered search
  static final String _defaultBaseUrl = AppConfig.baseUrl;

  /// Static flag for session conflict — set by AuthService when another device is active.
  /// When true, Smart Search is completely blocked.
  static bool isSessionBlocked = false;

  static final RegExp _wordSplitRegExp = RegExp(r'[^a-zA-Z0-9]');
  static final RegExp _nonAlphanumericRegExp = RegExp(r'[^a-z0-9]+');
  static final RegExp _spaceRegExp = RegExp(r'\s+');
  static final RegExp _nonAlphaNumSpaceRegExp = RegExp(r'[^a-z0-9\s]+');
  static final RegExp _segmentsSplitRegExp = RegExp(r'[,;|]+');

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

  static const Set<String> _clinicalStopWords = {
    'patient', 'has', 'a', 'history', 'of', 'with', 'is', 'suffering', 'from',
    'the', 'and', 'in', 'on', 'at', 'to', 'for', 'who', 'presented',
    'complaining', 'complaints', 'old', 'year', 'male', 'female', 'boy', 'girl',
    'came', 'was', 'admitted', 'diagnosed', 'known', 'case', 'having',
    'severe', 'mild', 'moderate', 'acute', 'chronic', 'suggested', 'advised'
  };

  bool _isSearching = false;
  SmartSearchResult? _result;
  SearchMode _searchMode = SearchMode.normal;
  final List<String> _symptoms = [];
  String _error = '';
  String _baseUrl;
  late final http.Client _httpClient;
  int _aiResultsLimit = 5; // Default to top 5 results
  
  // Vocabulary for spell correction
  final Set<String> _vocabulary = {};
  List<String> _vocabularyList = [];

  // Combined search inputs
  String _procedure = '';
  String _disease = '';

  // Cached package data for local search
  List<Map<String, dynamic>> _maaPackages = [];
  List<Map<String, dynamic>> _roboticPackages = [];
  List<Map<String, dynamic>> _pmjayPackages = [];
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
  int get aiResultsLimit => _aiResultsLimit;

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _aiResultsLimit = prefs.getInt('aiResultsLimit') ?? 5;
    notifyListeners();
  }

  Future<void> setAiResultsLimit(int limit) async {
    _aiResultsLimit = limit;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('aiResultsLimit', limit);
    notifyListeners();
  }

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

  void _preProcessPackages(List<Map<String, dynamic>> list) {
    for (var pkg in list) {
      final name = (pkg['PACKAGE NAME'] ?? pkg['Package Name'] ?? '').toString().toLowerCase();
      final code = (pkg['PACKAGE CODE'] ?? '').toString().toLowerCase();
      final speciality = (pkg['SPECIALITY'] ?? pkg['Speciality'] ?? pkg['SPECIALITY NAME'] ?? '').toString().toLowerCase();
      final category = (pkg['PACKAGE CATEGORY'] ?? pkg['PACKAGE TYPE'] ?? '').toString().toLowerCase();
      final implant = (pkg['IMPLANT PACKAGE'] ?? pkg['IMPLANT'] ?? '').toString().toLowerCase();
      final stratification = (pkg['PACKAGE STRATIFICATION'] ?? pkg['STRATIFICATION PACKAGE'] ?? '').toString().toLowerCase();
      
      pkg['_nameLower'] = name;
      pkg['_codeLower'] = code;
      pkg['_specialityLower'] = speciality;
      pkg['_categoryLower'] = category;
      pkg['_implantLower'] = implant;
      pkg['_stratificationLower'] = stratification;
      pkg['_searchableText'] = '$name $code $speciality $category $implant $stratification';
      
      pkg['_nameTokens'] = name.split(_nonAlphanumericRegExp).where((t) => t.isNotEmpty).toSet();
      pkg['_codeTokens'] = code.split(_nonAlphanumericRegExp).where((t) => t.isNotEmpty).toSet();
      pkg['_specTokens'] = speciality.split(_nonAlphanumericRegExp).where((t) => t.isNotEmpty).toSet();
    }
  }

  /// Load packages from local JSON assets
  Future<void> loadPackages() async {
    if (_isLoaded) return;

    try {
      final maaJson = await rootBundle.loadString('assets/maa_packages.json');
      _maaPackages = List<Map<String, dynamic>>.from(jsonDecode(maaJson)).map((e) => {...e, '_source': 'maa'}).toList();

      final roboticJson = await rootBundle.loadString('assets/maa_robotic_surgeries.json');
      _roboticPackages = List<Map<String, dynamic>>.from(jsonDecode(roboticJson)).map((e) => {...e, '_source': 'maa'}).toList();

      final pmjayJson = await rootBundle.loadString('assets/PMJAY_flattened.json');
      _pmjayPackages = List<Map<String, dynamic>>.from(jsonDecode(pmjayJson)).map((e) => {...e, '_source': 'pmjay'}).toList();

      _preProcessPackages(_maaPackages);
      _preProcessPackages(_roboticPackages);
      _preProcessPackages(_pmjayPackages);

      _isLoaded = true;
      AppLogger.log('Loaded ${_maaPackages.length} MAA + ${_roboticPackages.length} robotic + ${_pmjayPackages.length} PMJAY packages');
      _buildVocabulary();
    } catch (e) {
      _error = 'Failed to load packages';
    }
  }

  void _buildVocabulary() {
    _vocabulary.clear();
    
    // Helper to add terms from a Set
    void addTerms(Set<String>? terms) {
      if (terms == null) return;
      for (var word in terms) {
        if (word.length > 2 && !_genericMedicalTerms.contains(word)) {
          _vocabulary.add(word);
        }
      }
    }

    for (var pkg in _maaPackages) {
      addTerms(pkg['_nameTokens'] as Set<String>?);
      addTerms(pkg['_specTokens'] as Set<String>?);
    }
    for (var pkg in _roboticPackages) {
      addTerms(pkg['_nameTokens'] as Set<String>?);
      addTerms(pkg['_specTokens'] as Set<String>?);
    }
    for (var pkg in _pmjayPackages) {
      addTerms(pkg['_nameTokens'] as Set<String>?);
      addTerms(pkg['_specTokens'] as Set<String>?);
    }

    _vocabularyList = _vocabulary.toList();
  }

  /// Checks the spelling of a query string.
  /// Returns a suggestion if a typo is found, or null if it's correct/not found.
  Future<String?> checkSpelling(String query) async {
    if (query.isEmpty || _vocabulary.isEmpty) return null;

    final queryWords = query.toLowerCase().split(_wordSplitRegExp).where((w) => w.length > 2).toList();
    if (queryWords.isEmpty) return null;

    final suggestions = <String, String>{}; // original -> corrected
    bool foundSomething = false;

    for (var word in queryWords) {
      if (_vocabulary.contains(word)) {
        foundSomething = true;
        continue;
      }

      final results = await FuzzyBolt.searchWithScores<String>(
        _vocabularyList,
        word,
        selectors: [(String s) => s],
        strictThreshold: 0.85,
        typeThreshold: 0.70,
        maxResults: 1,
      );

      if (results.isNotEmpty) {
        final bestMatch = results.first;
        if (bestMatch.score > 0.85) {
          suggestions[word] = bestMatch.item;
          foundSomething = true;
        }
      }
    }

    if (!foundSomething) return null;

    if (suggestions.isNotEmpty) {
      String correctedQuery = query;
      suggestions.forEach((old, corrected) {
        correctedQuery = correctedQuery.replaceAll(RegExp('\\b$old\\b', caseSensitive: false), corrected);
      });
      return correctedQuery == query ? null : correctedQuery;
    }

    return null;
  }

  /// Returns true if the query has at least one word that exists in the clinical database
  Future<bool> isTermInDatabase(String query) async {
    if (query.isEmpty) return true;
    final queryWords = query.toLowerCase().split(_wordSplitRegExp).where((w) => w.length > 2).toList();
    
    for (var word in queryWords) {
      if (_vocabulary.contains(word)) return true;
      
      final results = await FuzzyBolt.searchWithScores<String>(
        _vocabularyList,
        word,
        selectors: [(String s) => s],
        strictThreshold: 0.80,
        typeThreshold: 0.70,
        maxResults: 1,
      );
      if (results.isNotEmpty && results.first.score > 0.82) return true;
    }
    return false;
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
        _result = await _searchLocal(query);
      } else {
        final aiResult = await _searchWithAI(query);
        final localResult = await _searchLocal(query);
        _result = _mergeSmartAndLocalResults(aiResult, localResult, query);
      }
    } catch (e) {
      AppLogger.log('Search error: $e');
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

      // ── Session Conflict Block ──
      if (isSessionBlocked) {
        _error = 'Smart Search is locked because another device is using this account.';
        return null;
      }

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
        'limit': _aiResultsLimit,
        // 🧠 AI Learning: Attach popular package codes from intelligence cache
        'popular_codes': IntelligenceCache.getPopularCodes(query),
      };

      final response = await _httpClient.post(
        Uri.parse('$_baseUrl/smart-search'),
        headers: {
          'Content-Type': 'application/json',
          'X-API-Key': 'maa_yojana_secret_token_123',
          'ngrok-skip-browser-warning': 'true',
          'User-Agent': 'MaaYojanaApp/1.0',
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

        final aiResult = SmartSearchResult.fromJson(data);

        // 🧠 AI Learning: Record what AI suggested
        final suggestedCodes = aiResult.rawPackages.map((p) => p.code).toList();
        InteractionIntelligenceService.recordSmartSearchSuggestion(
          query: query,
          suggestedCodes: suggestedCodes,
        );

        return aiResult;
      } else {
        _error = 'Server error: ${response.statusCode} - ${response.body}';
        return null;
      }
    } catch (e) {
      AppLogger.log('AI search error: $e');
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

  /// Expose local search for offline validation before Interactive AI search
  Future<SmartSearchResult?> searchLocal(String query) => _searchLocal(query);

  /// Local search from JSON files (for Normal mode)
  Future<SmartSearchResult?> _searchLocal(String query) async {
    await loadPackages();
    final allPackages = [..._maaPackages, ..._roboticPackages, ..._pmjayPackages];
    final queryLower = query.toLowerCase().trim();
    final intent = _parseIntentQuery(queryLower);
    final allTerms = intent['allTerms'] as Set<String>;
    final primaryTerms = intent['primaryTerms'] as Set<String>;
    final secondaryTerms = intent['secondaryTerms'] as Set<String>;
    final primaryPhrase = intent['primaryPhrase'] as String;

    List<Map<String, dynamic>> matchedPackages = allPackages.where((pkg) {
      final searchableText = pkg['_searchableText'] as String? ?? '';
      if (queryLower.isNotEmpty && searchableText.contains(queryLower)) return true;
      return _matchesSearchTerms(searchableText, pkg['_allTokens'] as Set<String>? ?? const {}, allTerms);
    }).toList();

    matchedPackages.sort((a, b) {
      final exactA = _exactMatchPriority(a, queryLower);
      final exactB = _exactMatchPriority(b, queryLower);
      if (exactA != exactB) return exactB.compareTo(exactA);

      final scoreA = _calculateScore(a, queryLower, allTerms, primaryTerms, secondaryTerms, primaryPhrase);
      final scoreB = _calculateScore(b, queryLower, allTerms, primaryTerms, secondaryTerms, primaryPhrase);
      return scoreB.compareTo(scoreA);
    });

    return _buildSearchResult(matchedPackages, query);
  }

  int _calculateScore(Map<String, dynamic> pkg, String query, Set<String> terms, Set<String> primaryTerms, Set<String> secondaryTerms, String primaryPhrase) {
    int score = 0;
    final name = pkg['_nameLower'] as String? ?? '';
    final code = pkg['_codeLower'] as String? ?? '';
    final speciality = pkg['_specialityLower'] as String? ?? '';
    final category = pkg['_categoryLower'] as String? ?? '';
    final searchableText = pkg['_searchableText'] as String? ?? '';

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
      } else if (speciality.contains(term) || category.contains(term)) score += 18 + (8 * weightBoost);
      else if (searchableText.contains(term)) score += 10 + (5 * weightBoost);

      if (_hasPrefixTokenMatch(pkg['_nameTokens'] as Set<String>? ?? const {}, term)) score += 10 + (4 * weightBoost);
    }

    // 🧠 AI Learning: Boost from intelligence cache
    final pkgCode = (pkg['PACKAGE CODE'] ?? '').toString();
    if (pkgCode.isNotEmpty) {
      final boosts = IntelligenceCache.getBoosts(query);
      for (final boost in boosts) {
        if (boost.code == pkgCode) {
          // Add a proportional boost based on popularity score
          score += (boost.score * 3).round().clamp(0, 80);
          break;
        }
      }
    }

    return score;
  }

  int _exactMatchPriority(Map<String, dynamic> pkg, String query) {
    if (query.isEmpty) return 0;
    final name = pkg['_nameLower'] as String? ?? '';
    final code = pkg['_codeLower'] as String? ?? '';
    final speciality = pkg['_specialityLower'] as String? ?? '';
    final q = query.trim();

    final nameTokens = pkg['_nameTokens'] as Set<String>? ?? const {};
    final codeTokens = pkg['_codeTokens'] as Set<String>? ?? const {};
    final specTokens = pkg['_specTokens'] as Set<String>? ?? const {};

    if (code == q) return 5;
    if (name == q) return 4;
    if (nameTokens.contains(q) || codeTokens.contains(q)) return 4;
    if (' $name '.contains(' $q ')) return 3;
    if (specTokens.contains(q) || ' $speciality '.contains(' $q ')) return 2;
    return 0;
  }

  Map<String, Object> _parseIntentQuery(String queryLower) {
    String filteredQuery = queryLower;
    // If it's a long sentence without explicit delimiters, strip stop words to help local fuzzy search
    if (!queryLower.contains(',') && !queryLower.contains(';') && queryLower.split(' ').length > 4) {
      final words = queryLower.split(_spaceRegExp);
      filteredQuery = words.where((w) => !_clinicalStopWords.contains(w.replaceAll(_nonAlphanumericRegExp, ''))).join(' ');
      if (filteredQuery.trim().isEmpty) {
        filteredQuery = queryLower;
      }
    }

    final segments = filteredQuery.split(_segmentsSplitRegExp).map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    final primaryPhrase = segments.isNotEmpty ? segments.first : filteredQuery;
    final secondaryPhrase = segments.length > 1 ? segments.skip(1).join(' ') : '';
    final primaryTerms = _preferSpecificTerms(_expandQueryTerms(primaryPhrase));
    final secondaryTerms = _preferSpecificTerms(_expandQueryTerms(secondaryPhrase));
    final allTerms = <String>{...primaryTerms, ...secondaryTerms};
    final primaryCorePhrase = _buildCorePhrase(primaryPhrase);
    if (allTerms.isEmpty && queryLower.isNotEmpty) allTerms.addAll(_expandQueryTerms(queryLower));
    return {'primaryPhrase': primaryCorePhrase, 'primaryTerms': primaryTerms, 'secondaryTerms': secondaryTerms, 'allTerms': allTerms};
  }

  bool _isGenericMedicalTerm(String term) => _genericMedicalTerms.contains(term);

  Set<String> _preferSpecificTerms(Set<String> terms) {
    if (terms.isEmpty) return terms;
    final specificTerms = terms.where((term) => !_isGenericMedicalTerm(term)).toSet();
    return specificTerms.isNotEmpty ? specificTerms : terms;
  }

  String _buildCorePhrase(String phrase) {
    final tokens = phrase.split(_nonAlphanumericRegExp).where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return phrase;
    final specificTokens = tokens.where((t) => !_isGenericMedicalTerm(t)).toList();
    return (specificTokens.isNotEmpty ? specificTokens : tokens).join(' ').trim();
  }

  Set<String> _expandQueryTerms(String queryLower) {
    final baseTerms = queryLower.split(_nonAlphanumericRegExp).where((t) => t.length >= 2).toSet();
    final expanded = <String>{...baseTerms};
    for (final term in baseTerms) {
      if (term.endsWith('ies') && term.length > 4) expanded.add('${term.substring(0, term.length - 3)}y');
      if (term.endsWith('es') && term.length > 4) expanded.add(term.substring(0, term.length - 2));
      if (term.endsWith('s') && term.length > 4) {
        expanded.add(term.substring(0, term.length - 1));
      } else if (term.length > 2) expanded.add('${term}s');
    }
    return expanded;
  }

  bool _matchesSearchTerms(String searchableText, Set<String> allTokens, Set<String> terms) {
    if (terms.isEmpty) return false;
    for (final term in terms) {
      if (searchableText.contains(term)) return true;
      for (final token in allTokens) {
        if (term.length >= 3 && token.length >= 3 && (token.startsWith(term) || term.startsWith(token))) return true;
      }
    }
    return false;
  }

  bool _hasPrefixTokenMatch(Set<String> tokens, String term) {
    if (term.length < 3) return false;
    for (final token in tokens) {
      if (token.length >= 3 && (token.startsWith(term) || term.startsWith(token))) return true;
    }
    return false;
  }

  SmartSearchResult _mergeSmartAndLocalResults(SmartSearchResult? aiResult, SmartSearchResult? localResult, String query) {
    if (aiResult == null) return localResult ?? SmartSearchResult(doctorReasoning: 'No packages found.', rawPackages: const []);
    if (localResult == null || localResult.rawPackages.isEmpty) return aiResult;
    final mergedRaw = _mergeRawPackages(aiResult.rawPackages, localResult.rawPackages, query);
    return SmartSearchResult(
      mainPackage: aiResult.mainPackage ?? localResult.mainPackage,
      autoImplant: aiResult.autoImplant ?? localResult.autoImplant,
      suggestedAddons: aiResult.suggestedAddons.isNotEmpty ? aiResult.suggestedAddons : localResult.suggestedAddons,
      blockedRules: aiResult.blockedRules,
      doctorReasoning: aiResult.doctorReasoning.isNotEmpty ? aiResult.doctorReasoning : localResult.doctorReasoning,
      rawPackages: mergedRaw,
      approvalLikelihood: aiResult.approvalLikelihood.isNotEmpty ? aiResult.approvalLikelihood : localResult.approvalLikelihood,
    );
  }

  List<RawPackage> _mergeRawPackages(List<RawPackage> primary, List<RawPackage> secondary, String query) {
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
      return exactB.compareTo(exactA);
    });
    return merged;
  }

  int _rawExactMatchPriority(RawPackage pkg, String queryLower) {
    if (queryLower.isEmpty) return 0;
    final name = pkg.name.toLowerCase().trim();
    final code = pkg.code.toLowerCase().trim();
    if (code == queryLower) return 6;
    if (name == queryLower) return 5;
    return 0;
  }

  Map<String, dynamic> _identifyPackageType(String name, double rate, String implantField, String source, [String stratificationField = '']) {
    final nameUpper = name.toUpperCase();
    final isImplant = implantField.toUpperCase().contains('IMPLANT') && !implantField.toUpperCase().contains('NO IMPLANT');
    final hasStrat = stratificationField.trim().isNotEmpty && !['NO','NONE','NA','N/A','NO STRATIFICATION'].contains(stratificationField.toUpperCase().trim());
    
    final isMedicalManagementText = nameUpper.contains('MEDICAL MANAGEMENT');
    final isStandalone = nameUpper.contains('[STAND-ALONE]') || nameUpper.contains('[STAND ALONE]');
    final isAddon = nameUpper.contains('[ADD-ON') || nameUpper.contains('[ADD ON') || nameUpper.contains('ADDON');
    final isExtendedLOS = nameUpper.contains('EXTENDED LOS');

    final isMedicalManagement = isMedicalManagementText || (rate == 0 && !isStandalone && !isAddon && !isImplant && !hasStrat);
    final isSurgical = !isMedicalManagement && !isAddon && !isImplant && !isStandalone && (rate > 0 || hasStrat);

    return {
      'isSurgical': isSurgical,
      'isMedicalManagement': isMedicalManagement,
      'isStandalone': isStandalone,
      'isAddon': isAddon,
      'isImplant': isImplant,
      'isExtendedLOS': isExtendedLOS,
      'source': source,
    };
  }

  String? _validatePackageCombination(Map<String, dynamic> mainType, Map<String, dynamic> candidateType, String candidateCode) {
    if (mainType['source'] != candidateType['source']) {
      final srcMap = {'maa': 'MAA Yojana', 'pmjay': 'PMJAY'};
      return 'Rule 6: Cannot combine ${srcMap[mainType['source']] ?? mainType['source']} with ${srcMap[candidateType['source']] ?? candidateType['source']} ($candidateCode)';
    }
    if (candidateType['isStandalone'] == true) return 'Rule 2: $candidateCode is Stand-alone';
    if (mainType['isStandalone'] == true) return 'Rule 2: Main package is Stand-alone';
    if (mainType['isSurgical'] == true && candidateType['isMedicalManagement'] == true) return 'Rule 1: Surgical + Medical Management';
    if (mainType['isMedicalManagement'] == true && candidateType['isSurgical'] == true) return 'Rule 1: Medical Management + Surgical';
    if (candidateType['isExtendedLOS'] == true && mainType['isSurgical'] != true) return 'Rule 5: Extended LOS requires surgery';
    return null;
  }

  List<ParsedPackageReference> _parsePackageReferences(String fieldValue) {
    if (fieldValue.trim().isEmpty || ['no','none','na','n/a','no implant','no stratification'].contains(fieldValue.toLowerCase().trim())) return [];
    return fieldValue.split(';').map((s) => _parseSingleReference(s.trim())).whereType<ParsedPackageReference>().toList();
  }

  ParsedPackageReference? _parseSingleReference(String entry) {
    if (entry.isEmpty) return null;
    final normalized = entry.replaceAll(RegExp(r'\s+'), ' ').trim();
    final codeMatch = RegExp(r'^([A-Z0-9\s\-]+(?:IMP|STR)\s*-?\s*\d+)', caseSensitive: false).firstMatch(normalized);
    if (codeMatch == null) return null;
    final code = codeMatch.group(1)!.toUpperCase().replaceAll(RegExp(r'^[- ]+|[- ]+$'), '').replaceAll(' ', '');
    final segments = normalized.substring(codeMatch.end).split('|').map((s) => s.trim()).toList();
    double rate = 0.0;
    int? maxQ;
    final descriptionSegments = <String>[];
    
    for (int i = 0; i < segments.length; i++) {
      String seg = segments[i].trim();
      final isRate = RegExp(r'\(RATE\s*:', caseSensitive: false).hasMatch(seg);
      final isMax = RegExp(r'MAX\s*:', caseSensitive: false).hasMatch(seg);
      if (isRate) {
        final rm = RegExp(r'\(RATE\s*:\s*(\d+)\)', caseSensitive: false).firstMatch(seg);
        if (rm != null) {
          rate = double.tryParse(rm.group(1)!) ?? 0.0;
        }
        seg = seg.replaceAll(RegExp(r'\s*\(RATE\s*:\s*\d+\)\s*', caseSensitive: false), '').trim();
      } else if (isMax) {
        final mqm = RegExp(r'MAX\s*:\s*(\d+)', caseSensitive: false).firstMatch(seg);
        if (mqm != null) maxQ = int.tryParse(mqm.group(1)!);
        seg = seg.replaceAll(RegExp(r'\s*MAX\s*:\s*\d+\s*', caseSensitive: false), '').trim();
      } 

      if (i > 0 || (segments.length == 1 && seg.isNotEmpty)) {
        // Cleanup repetitive base name
        final baseNameClean = (segments.isNotEmpty ? segments.first : code).replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
        final segClean = seg.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
        if (baseNameClean.isNotEmpty && segClean == baseNameClean) continue;
        
        // Remove [REGULAR PROCEDURE]
        if (seg.toUpperCase() == '[REGULAR PROCEDURE]' || seg.toUpperCase() == 'REGULAR PROCEDURE') continue;
        
        // Strip embedded rate suffix (e.g. " 7500" or "-4700" from "[ICU (WITH VENTILATOR) 7500]")
        if (rate > 0) {
          final rStr = rate.toInt().toString();
          seg = seg.replaceAll(RegExp(r'\s*-?\s*' + rStr + r'(?=\s*\]|\s*$)'), '').trim();
        }
        
        // Remove empty brackets
        seg = seg.replaceAll(RegExp(r'\[\s*\]'), '').trim();
        
        if (seg.isNotEmpty && (i > 0 || segments.length == 1)) {
          descriptionSegments.add(seg);
        }
      }
    }
    
    return ParsedPackageReference(
      code: code, 
      name: segments.isNotEmpty ? segments.first : code, 
      description: descriptionSegments.join(' • '), 
      procedureType: '', 
      implantType: '', 
      rate: rate, 
      maxQuantity: maxQ
    );
  }

  Map<String, dynamic>? _lookupPackageByCode(String code, List<Map<String, dynamic>> allPackages) {
    final target = code.toUpperCase().replaceAll(' ', '');
    for (final pkg in allPackages) {
      final pkgCode = (pkg['PACKAGE CODE'] ?? pkg['PACKAGE_CODE'] ?? '').toString().toUpperCase().replaceAll(' ', '');
      if (pkgCode == target) return pkg;
    }
    return null;
  }

  List<PackageResult> _resolveImplantPackages(String field, List<Map<String, dynamic>> allPackages) {
    final seen = <String>{};
    final results = <PackageResult>[];
    for (var ref in _parsePackageReferences(field)) {
      if (!seen.add(ref.code)) {
        continue;
      }
      
      final fullPkg = _lookupPackageByCode(ref.code, allPackages);
      
      String extraContext = ref.description;
      if (fullPkg != null && extraContext.isEmpty) {
         extraContext = (fullPkg['PACKAGE STRATIFICATION'] ?? fullPkg['STRATIFICATION PACKAGE'] ?? fullPkg['PACKAGE CATEGORY'] ?? '').toString().trim();
      }

      results.add(PackageResult(
        packageCode: ref.code,
        packageName: fullPkg != null ? (fullPkg['PACKAGE NAME'] ?? fullPkg['Package Name'] ?? ref.name).toString().split('\n').first.trim() : ref.name,
        rate: fullPkg != null ? ((fullPkg['RATE'] ?? fullPkg['Rate']) as num).toDouble() : ref.rate,
        speciality: fullPkg != null ? (fullPkg['SPECIALITY'] ?? fullPkg['Speciality'] ?? '').toString() : '',
        category: 'Implant',
        implantType: extraContext,
        isImplant: true,
        maxQuantity: ref.maxQuantity,
      ));
    }
    return results;
  }

  List<PackageResult> _resolveStratificationPackages(String field, List<Map<String, dynamic>> allPackages) {
    final seen = <String>{};
    final results = <PackageResult>[];
    for (var ref in _parsePackageReferences(field)) {
      if (!seen.add(ref.code)) continue;
      
      final fullPkg = _lookupPackageByCode(ref.code, allPackages);
      
      String extraContext = ref.description;
      if (fullPkg != null && extraContext.isEmpty) {
         extraContext = (fullPkg['PACKAGE STRATIFICATION'] ?? fullPkg['STRATIFICATION PACKAGE'] ?? fullPkg['PACKAGE CATEGORY'] ?? '').toString().trim();
      }

      results.add(PackageResult(
        packageCode: ref.code,
        packageName: fullPkg != null ? (fullPkg['PACKAGE NAME'] ?? fullPkg['Package Name'] ?? ref.name).toString().split('\n').first.trim() : ref.name,
        rate: fullPkg != null ? ((fullPkg['RATE'] ?? fullPkg['Rate']) as num).toDouble() : ref.rate,
        speciality: fullPkg != null ? (fullPkg['SPECIALITY'] ?? fullPkg['Speciality'] ?? '').toString() : '',
        category: 'Stratification',
        implantType: extraContext,
        isStratification: true,
        maxQuantity: ref.maxQuantity,
      ));
    }
    return results;
  }

  Map<String, dynamic>? getPackageByCode(String code) {
    if (!_isLoaded) return null;
    return _lookupPackageByCode(code, [..._maaPackages, ..._roboticPackages]);
  }

  Map<String, List<PackageResult>> resolveImplantsAndStratifications(String code) {
    final all = [..._maaPackages, ..._roboticPackages, ..._pmjayPackages];
    final pkg = _lookupPackageByCode(code, all);
    if (pkg == null) return {'implants': [], 'stratifications': []};
    return {
      'implants': _resolveImplantPackages((pkg['IMPLANT PACKAGE'] ?? '').toString(), all),
      'stratifications': _resolveStratificationPackages((pkg['PACKAGE STRATIFICATION'] ?? pkg['STRATIFICATION PACKAGE'] ?? '').toString(), all),
    };
  }

  SmartSearchResult _buildSearchResult(List<Map<String, dynamic>> packages, String query) {
    if (packages.isEmpty) return SmartSearchResult(doctorReasoning: 'No packages found.', rawPackages: []);
    PackageResult? main;
    Map<String, dynamic>? mainType;
    PackageResult? autoImp;
    List<PackageResult> imps = [], strats = [], addons = [];
    List<String> blocked = [];
    List<RawPackage> raw = [];

    for (final pkg in packages) {
      final name = (pkg['PACKAGE NAME'] ?? pkg['Package Name'] ?? '').toString();
      final code = (pkg['PACKAGE CODE'] ?? '').toString();
      final rateNum = ((pkg['RATE'] ?? pkg['Rate'] ?? 0) as num).toDouble();
      final source = (pkg['_source'] ?? 'maa').toString();
      final pType = _identifyPackageType(name, rateNum, (pkg['IMPLANT PACKAGE'] ?? '').toString(), source, (pkg['STRATIFICATION PACKAGE'] ?? '').toString());
      raw.add(RawPackage(code: code, name: name.split('\n').first, rate: rateNum, speciality: (pkg['SPECIALITY'] ?? '').toString(), source: source));

      if (main == null && pType['isAddon'] != true && pType['isImplant'] != true) {
        main = PackageResult(packageCode: code, packageName: name, rate: rateNum, speciality: (pkg['SPECIALITY'] ?? '').toString(), category: (pkg['PACKAGE CATEGORY'] ?? '').toString(), isMain: true, source: source);
        mainType = pType;
        continue;
      }
      if (main == null) continue;
      if (pType['isAddon'] == true) {
        final err = _validatePackageCombination(mainType!, pType, code);
        if (err == null) {
          addons.add(PackageResult(packageCode: code, packageName: name, rate: rateNum, speciality: '', category: '', isAddon: true, source: source));
        } else {
          blocked.add(err);
        }
      }
    }

    if (main != null) {
      final all = [..._maaPackages, ..._roboticPackages, ..._pmjayPackages];
      final mData = _lookupPackageByCode(main.packageCode, all);
      if (mData != null) {
        imps = _resolveImplantPackages((mData['IMPLANT PACKAGE'] ?? '').toString(), all);
        strats = _resolveStratificationPackages((mData['STRATIFICATION PACKAGE'] ?? mData['PACKAGE STRATIFICATION'] ?? '').toString(), all);
        if (imps.isNotEmpty) autoImp = imps.first;
      }
    }

    final reason = StringBuffer('📋 Results for "$query"\n');
    if (main != null) reason.writeln('\n✅ MAIN: ${main.packageCode} (${main.rate == 0 ? '₹____' : '₹${main.rate.toInt()}'})');
    if (autoImp != null) reason.writeln('💎 IMPLANT: ${autoImp.packageCode}');

    // Rule 1 Verification: Distinct terms for Surgical + Medical Management (₹0)
    final intent = _parseIntentQuery(query.toLowerCase());
    final allTerms = intent['allTerms'] as Set<String>;
    
    bool hasDistinctSurgicalTerm = false;
    bool hasDistinctMedicalTerm = false;

    for (final term in allTerms) {
      if (term.length <= 2) continue;
      
      int surgicalCount = 0;
      int medicalCount = 0;
      
      for (final p in raw) {
        final searchableText = '${p.name} ${p.speciality}'.toLowerCase();
        if (searchableText.contains(term)) {
          final type = _identifyPackageType(p.name, p.rate.toDouble(), '', p.source);
          if (type['isSurgical'] == true) surgicalCount++;
          if (type['isMedicalManagement'] == true && p.rate == 0) medicalCount++;
        }
      }

      if (surgicalCount > 0 && surgicalCount > medicalCount) {
        hasDistinctSurgicalTerm = true;
      } else if (medicalCount > 0 && medicalCount >= surgicalCount) {
        hasDistinctMedicalTerm = true;
      }
    }

    if (hasDistinctSurgicalTerm && hasDistinctMedicalTerm) {
            final medicalPkg = raw.where((p) => 
        _identifyPackageType(p.name, p.rate.toDouble(), '', p.source)['isMedicalManagement'] == true && p.rate == 0,
      ).firstOrNull ?? raw.firstOrNull;
      final medicalCode = medicalPkg?.code ?? '';
      blocked.add('Rule 1 Violation: Found both Surgical and ₹____ Medical Management packages ($medicalCode). These cannot be used together.');
    }

    return SmartSearchResult(mainPackage: main, autoImplant: autoImp, compatibleImplants: imps, compatibleStratifications: strats, suggestedAddons: addons, blockedRules: blocked, doctorReasoning: reason.toString(), rawPackages: raw);
  }

  void clearResult() { _result = null; _error = ''; notifyListeners(); }
  @override
  void dispose() { _httpClient.close(); super.dispose(); }
}
