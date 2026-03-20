import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../models/smart_search_result.dart';
import '../utils/dev_http_client.dart';

class SmartSearchService extends ChangeNotifier {
  // Server URL for AI-powered search
  static const String _defaultBaseUrl = 'https://peoples-met-depend-operates.trycloudflare.com';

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
        // AI-POWERED SEARCH - Use server for Smart mode
        _result = await _searchWithAI(query);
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
      final response = await _httpClient.post(
        Uri.parse('$_baseUrl/smart-search'),
        headers: {
          'Content-Type': 'application/json',
          'X-API-Key': 'maa_yojana_secret_token_123',
          'ngrok-skip-browser-warning': 'true', // Skip ngrok browser warning
          'User-Agent': 'MaaYojanaApp/1.0', // Required for ngrok
        },
        body: jsonEncode({
          'query': query,
          'mode': _getModeString(),
          'procedure': _procedure,
          'disease': _disease,
          'symptoms': _symptoms,
          'limit': 10,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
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

  /// Local search from JSON files (for Normal mode)
  Future<SmartSearchResult?> _searchLocal(String query) async {
    await loadPackages();

    final allPackages = [..._maaPackages, ..._roboticPackages];
    final queryLower = query.toLowerCase();
    final queryWords = queryLower.split(RegExp(r'\s+')).where((w) => w.length > 2).toList();

    // Search and score packages
    List<Map<String, dynamic>> matchedPackages = allPackages.where((pkg) {
      final name = (pkg['PACKAGE NAME'] ?? pkg['Package Name'] ?? '').toString().toLowerCase();
      final code = (pkg['PACKAGE CODE'] ?? '').toString().toLowerCase();
      final speciality = (pkg['SPECIALITY'] ?? pkg['Speciality'] ?? pkg['SPECIALITY NAME'] ?? '').toString().toLowerCase();

      return queryWords.any((word) =>
        name.contains(word) || code.contains(word) || speciality.contains(word)
      ) || name.contains(queryLower) || code.contains(queryLower);
    }).toList();

    // Score and sort
    matchedPackages.sort((a, b) {
      final scoreA = _calculateScore(a, queryLower, queryWords);
      final scoreB = _calculateScore(b, queryLower, queryWords);
      return scoreB.compareTo(scoreA);
    });

    // Return all matched results
    return _buildSearchResult(matchedPackages, query);
  }

  int _calculateScore(Map<String, dynamic> pkg, String query, List<String> words) {
    int score = 0;
    final name = (pkg['PACKAGE NAME'] ?? pkg['Package Name'] ?? '').toString().toLowerCase();
    final code = (pkg['PACKAGE CODE'] ?? '').toString().toLowerCase();

    if (code.contains(query)) score += 100;
    if (name.contains(query)) score += 80;
    for (final word in words) {
      if (name.contains(word)) score += 20;
    }
    return score;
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
