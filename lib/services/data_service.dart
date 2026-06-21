import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/medical_package.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:universal_io/io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fuzzy_bolt/fuzzy_bolt.dart';
import '../utils/app_logger.dart';

// Helper class to pass multiple arguments to compute
class ParseArgs {
  final String jsonString;
  final String packageList;

  ParseArgs(this.jsonString, this.packageList);
}

// Top-level function for compute
List<MedicalPackage> parsePackages(ParseArgs args) {
  try {
    String jsonString = args.jsonString.trim();
    if (jsonString.isEmpty) return [];

    // 1. Fix missing outer brackets
    if (!jsonString.startsWith('[')) {
      jsonString = '[$jsonString]';
    }

    // 2. Fix trailing comma inside the array (e.g. "...,]")
    if (jsonString.endsWith(',]')) {
      jsonString = '${jsonString.substring(0, jsonString.length - 2)}]';
    }
    
    final List<dynamic> parsed = jsonDecode(jsonString);
    return parsed.map<MedicalPackage>((json) => MedicalPackage.fromJson(json, packageList: args.packageList)).toList();
  } catch (e) {
    AppLogger.log("JSON Parse Error: $e");
    return [];
  }
}

class UploadedFile {
  final String name;
  final List<MedicalPackage> data;
  UploadedFile({required this.name, required this.data});
}

class DataService extends ChangeNotifier {
  static final RegExp _spaceRegExp = RegExp(r'\s+');
  static final RegExp _nonWordRegExp = RegExp(r'\W+');
  static final RegExp _standalonePattern = RegExp(r'stand\s*-?\s*alone|standalone', caseSensitive: false);
  static final RegExp _addonPattern = RegExp(r'\badd\s*-?\s*on\b|\baddon\b|extended\s+los', caseSensitive: false);
  static final RegExp _implantPattern = RegExp(r'\bimp\b|implant', caseSensitive: false);

  List<MedicalPackage> _allData = [];
  List<String>? _cachedVocabulary;
  List<MedicalPackage> _filteredData = [];
  String _currentDataset = 'packages';
  final String _lastActiveDataset = 'packages'; // Track the user's selected tab
  String _searchQuery = '';
  String? _correctedSearchQuery; // Track if fuzzy matching corrected the query
  final Map<String, Set<String>> _activeFilters = {};
  String? _sortColumn;
  bool _sortAscending = true;
  int _currentPage = 1;
  int _pageSize = 25;
  bool _fuzzySearchEnabled = true;
  bool _isLoading = false;
  
  // Changed from singular _uploadedData list to list of files
  final List<UploadedFile> _uploadedFiles = [];
  
  int _totalRows = 0;
  int _totalPages = 0;

  // Getters
  List<MedicalPackage> get allData => _allData;
  List<MedicalPackage> get filteredData => _filteredData;
  String get currentDataset => _currentDataset;
  int get pageSize => _pageSize;
  bool get fuzzySearchEnabled => _fuzzySearchEnabled;
  bool get isLoading => _isLoading;
  int get currentPage => _currentPage;
  String? get sortColumn => _sortColumn;
  bool get sortAscending => _sortAscending;
  Map<String, Set<String>> get activeFilters => _activeFilters;
  String get currentSearchQuery => _searchQuery;
  String? get correctedSearchQuery => _correctedSearchQuery; // For showing "Did you mean: X?"
  
  // Public access to files
  List<UploadedFile> get uploadedFiles => _uploadedFiles;
  
  // Flattened data for display
  List<MedicalPackage> get uploadedData {
    return _uploadedFiles.expand((file) => file.data).toList();
  }
  
  bool get hasUploadedData => _uploadedFiles.isNotEmpty;

  // ... (keep existing getters)

  List<MedicalPackage> get currentPageData {
    if (_filteredData.isEmpty) return [];
    final start = (_currentPage - 1) * _pageSize;
    if (start >= _filteredData.length) return [];
    final end = (start + _pageSize < _filteredData.length) 
        ? start + _pageSize 
        : _filteredData.length;
    return _filteredData.sublist(start, end);
  }

  int get totalPages => (_filteredData.length / _pageSize).ceil();
  int get totalRows => _filteredData.length;
  int get filteredRows => _filteredData.length;
  
  Set<String> get uniqueCodes => _allData.map((e) => e.packageCode).toSet();
  Set<String> get uniqueSpecialities => _allData.map((e) => e.speciality).toSet();
  Set<String> get uniqueCategories => _allData.map((e) => e.packageCategory).toSet();
  Set<String> get uniquePackageLists => _allData.map((e) => e.packageList).where((e) => e.isNotEmpty).toSet();
  
  int get displayedSpecialityCount => _filteredData.map((e) => e.speciality).toSet().length;
  int get displayedCategoryCount => _filteredData.map((e) => e.packageCategory).toSet().length;
  
  Map<String, int> get specialityCounts {
     final map = <String, int>{};
     for (var pkg in _allData) {
       map[pkg.speciality] = (map[pkg.speciality] ?? 0) + 1;
     }
     return Map.fromEntries(map.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));
  }

  int get duplicateCount {
     if (_allData.isEmpty) return 0;
     final codes = _allData.map((e) => e.packageCode).toList();
     return codes.length - codes.toSet().length;
  }

  String get pageInfo {
    if (_filteredData.isEmpty) return '0-0 of 0';
    final start = (_currentPage - 1) * _pageSize + 1;
    final end = (start + _pageSize - 1 < _filteredData.length)
        ? start + _pageSize - 1
        : _filteredData.length;
    return '$start-$end of ${_filteredData.length}'; 
  }

  List<String> _favoriteIds = [];
  
  // Getters
  List<String> get favoriteIds => _favoriteIds;

  // ... (keep existing methods)

  // --- Favorites Management ---
  
  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    _favoriteIds = prefs.getStringList('favorites') ?? [];
    _pageSize = prefs.getInt('pageSize') ?? 25;
    _fuzzySearchEnabled = prefs.getBool('fuzzySearchEnabled') ?? true;
    notifyListeners();
  }

  Future<void> _savePageSize(int size) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('pageSize', size);
  }

  Future<void> _saveFuzzySearch(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('fuzzySearchEnabled', enabled);
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('favorites', _favoriteIds);
  }

  Future<void> toggleFavorite(String packageCode) async {
    if (_favoriteIds.contains(packageCode)) {
      _favoriteIds.remove(packageCode);
    } else {
      _favoriteIds.add(packageCode);
    }
    _saveFavorites();
    if (_currentDataset == 'favorites') {
      await _processData();
    }
    notifyListeners();
  }

  bool isFavorite(String packageCode) {
    return _favoriteIds.contains(packageCode);
  }

  // --- View Count Management ---
  Map<String, int> _viewCounts = {};

  Future<void> _loadViewCounts() async {
    final prefs = await SharedPreferences.getInstance();
    final String? encoded = prefs.getString('viewChecks');
    if (encoded != null) {
      try {
        final Map<String, dynamic> decoded = jsonDecode(encoded);
        _viewCounts = decoded.map((key, value) => MapEntry(key, value as int));
      } catch (e) {
        AppLogger.log('Error loading view counts: $e');
      }
    }
  }

  Future<void> _saveViewCounts() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(_viewCounts);
    await prefs.setString('viewChecks', encoded);
  }

  void incrementViewCount(String packageCode) {
    _viewCounts[packageCode] = (_viewCounts[packageCode] ?? 0) + 1;
    _saveViewCounts();
    // Only refresh if currently viewing 'frequent' list to avoid jitter elsewhere
    if (_currentDataset == 'frequent') {
      _processData(); 
      notifyListeners();
    }
  }

  // --- Public Methods for UI ---

  Future<void> setSearch(String query) async {
    _searchQuery = query;
    _currentPage = 1;
    _processData();
    notifyListeners();
  }

  Future<void> setSort(String column) async {
    if (_sortColumn == column) {
      _sortAscending = !_sortAscending;
    } else {
      _sortColumn = column;
      _sortAscending = true;
    }
    await _processData();
    notifyListeners();
  }

  Future<void> toggleFilter(String field, String value) async {
    if (_activeFilters.containsKey(field) && _activeFilters[field]!.contains(value)) {
      _activeFilters[field]!.remove(value);
      if (_activeFilters[field]!.isEmpty) _activeFilters.remove(field);
    } else {
      if (!_activeFilters.containsKey(field)) _activeFilters[field] = {};
      _activeFilters[field]!.add(value);
    }
    _currentPage = 1;
    await _processData();
    notifyListeners();
  }
  
  Future<void> clearFilters() async {
    _activeFilters.clear();
    _currentPage = 1;
    await _processData();
    notifyListeners();
  }

  void setPage(int page) {
    _currentPage = page;
    notifyListeners();
  }

  void setPageSize(int size) {
    _pageSize = size;
    _currentPage = 1;
    _totalPages = (_totalRows / _pageSize).ceil();
    _savePageSize(size);
    notifyListeners();
  }

  void toggleFuzzySearch(bool enabled) {
    _fuzzySearchEnabled = enabled;
    _saveFuzzySearch(enabled);
    _processData();
    notifyListeners();
  }

  // --- Data Loading & Processing ---

  Future<void> uploadExcelFile() async {
    if (_uploadedFiles.length >= 3) {
      throw 'Maximum 3 files allowed. Please remove a file to add another.';
    }
    
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );

      if (result != null) {
        _isLoading = true;
        notifyListeners();

        final bytes = kIsWeb
            ? result.files.single.bytes!
            : await File(result.files.single.path!).readAsBytes();
        String fileName = result.files.single.name;
        
        // Basic check for duplicate file names
        if (_uploadedFiles.any((f) => f.name == fileName)) {
           // Append timestamp or counter if needed, or just block
           // For simplicity, we allow it (user might want to update), but let's append random suffix
           fileName = '$fileName (${DateTime.now().millisecond})';
        }

        var excel = Excel.decodeBytes(bytes);

        List<MedicalPackage> newData = [];

        for (var table in excel.tables.keys) {
          int rowIndex = 0;
          for (var row in excel.tables[table]!.rows) {
            if (rowIndex == 0) { // Skip header as per request
              rowIndex++;
              continue; 
            }
            
            try {
               // rate parsing from Excel (assuming column 3 based on prev logic)
               // Note: row indexing depends on excel package. usually 0-indexed.
               final rateStr = row[3]?.value?.toString() ?? '0';
               final rateNum = num.tryParse(rateStr.replaceAll(',', '')) ?? 0;

               newData.add(MedicalPackage(
                srNo: row[0]?.value?.toString() ?? '',
                packageCode: row[1]?.value?.toString() ?? '',
                packageName: row[2]?.value?.toString() ?? '',
                rate: rateNum,
                speciality: row[4]?.value?.toString() ?? 'Unknown',
                specialityName: row[4]?.value?.toString() ?? 'Unknown',
                shortName: '',
                lityCode: 0,
                packageCategory: row[5]?.value?.toString() ?? 'General',
                implant: row[6]?.value?.toString() ?? '',
                govtReserve: '', 
                packageStratification: '',
                preAuthDocument: '',
                claimDocument: '',
                packageList: 'Uploaded',
               ));
            } catch (e) {
              AppLogger.log('Error parsing row $rowIndex: $e');
            }
            rowIndex++;
          }
        }
        
        _uploadedFiles.add(UploadedFile(name: fileName, data: newData));

        _currentDataset = 'uploaded';
        await _processData(); // This will use the getter uploadedData which combines all files
        _isLoading = false;
        notifyListeners();
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      AppLogger.log('Error picking/parsing file: $e');
      rethrow; 
    }
  }

  Future<void> removeUploadedFile(UploadedFile file) async {
    _uploadedFiles.remove(file);
    if (_uploadedFiles.isEmpty && _currentDataset == 'uploaded') {
      _filteredData = [];
      _totalRows = 0;
      _currentPage = 1;
    } else {
      await _processData();
    }
    notifyListeners();
  }

  Future<void> loadDataset(String type) async {
    _isLoading = true;
    _currentDataset = type;
    notifyListeners();

    if (type == 'uploaded') {
       if (!hasUploadedData) {
         _filteredData = [];
         _totalRows = 0;
       }
       await _processData();
       _isLoading = false;
       notifyListeners();
       return;
    }

    try {
      // Load favorites and view counts if not already
      if (_favoriteIds.isEmpty) await _loadFavorites();
      if (_viewCounts.isEmpty) await _loadViewCounts();

      // ALWAYS ensure `_allData` contains the full global catalog
      if (_allData.isEmpty && _currentDataset != 'uploaded') {
         List<MedicalPackage> standardList = [];
         List<MedicalPackage> roboticList = [];

         try {
           final String standardJson = await rootBundle.loadString('assets/maa_packages.json');
           standardList = await compute(parsePackages, ParseArgs(standardJson, 'Standard'));
           AppLogger.log('✅ Loaded ${standardList.length} Standard packages');
         } catch (e) {
           AppLogger.log('❌ Error loading Standard packages: $e');
         }

         try {
           final String roboticJson = await rootBundle.loadString('assets/maa_robotic_surgeries.json');
           roboticList = await compute(parsePackages, ParseArgs(roboticJson, 'Robotic'));
           AppLogger.log('✅ Loaded ${roboticList.length} Robotic packages');
         } catch (e) {
           AppLogger.log('❌ Error loading Robotic packages: $e');
         }

         List<MedicalPackage> pmjayList = [];
         try {
           final String pmjayJson = await rootBundle.loadString('assets/PMJAY_flattened.json');
           pmjayList = await compute(parsePackages, ParseArgs(pmjayJson, 'PMJAY'));
           AppLogger.log('✅ Loaded ${pmjayList.length} PMJAY packages');
         } catch (e) {
           AppLogger.log('❌ Error loading PMJAY packages: $e');
         }

         _allData = [...standardList, ...roboticList, ...pmjayList];
         _cachedVocabulary = null;
         AppLogger.log('📦 Total packages loaded: ${_allData.length}');
      }
      
      await _processData();
    } catch (e) {
      AppLogger.log('Error loading dataset: $e');
      if (_allData.isEmpty) _allData = []; // Fallback
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _processData() async {
    List<MedicalPackage> sourceData;
    if (_currentDataset == 'uploaded') {
      sourceData = uploadedData;
    } else {
      sourceData = _allData;
    }
    
    // Pre-calculate filter matches to avoid re-checking in the search loop
    // minimizing the workload if filters are active
    final preFiltered = sourceData.where((pkg) {
      // 0. Filter by Favorites if selected
      if (_currentDataset == 'favorites') {
        if (!_favoriteIds.contains(pkg.packageCode)) return false;
      }
      
      // 0.1 Filter by Frequent if selected
      if (_currentDataset == 'frequent') {
        final count = _viewCounts[pkg.packageCode] ?? 0;
        if (count < 2) return false; // Threshold: Must be seen at least 2 times
      }

      bool matchesFilters = true;
      if (_activeFilters.isNotEmpty) {
         for (var entry in _activeFilters.entries) {
           final field = entry.key;
           final values = entry.value;
           if (values.isEmpty) continue;
           
           String? pkgVal;
           if (field == 'category') {
             pkgVal = _normalizeCategoryBucket(pkg);
           } else if (field == 'speciality') pkgVal = pkg.speciality;
           else if (field == 'implant') {
             // Normalize implant for filter matching
             final isNoImplant = pkg.implant.isEmpty || pkg.implant.toUpperCase() == 'NO IMPLANT' || pkg.implant.toUpperCase() == 'NO';
             pkgVal = isNoImplant ? 'NO' : 'YES';
           }
           else if (field == 'govtReserve') pkgVal = pkg.govtReserve;
           else if (field == 'packageStratification') pkgVal = pkg.packageStratification;
           else if (field == 'packageList') pkgVal = pkg.packageList;

           if (pkgVal == null || !values.contains(pkgVal)) {
             matchesFilters = false;
             break;
           }
         }
      }
      return matchesFilters;
    }).toList();

    List<MedicalPackage> filtered;

    if (_searchQuery.isEmpty) {
      filtered = preFiltered;
      _correctedSearchQuery = null; // Clear correction when no search
    } else {
      final query = _searchQuery.toLowerCase().trim();
      _correctedSearchQuery = null; // Reset before searching

      final queryTerms = query.split(_spaceRegExp);
      bool matchesQuery(MedicalPackage pkg, List<String> terms) {
         if (terms.isEmpty) return false;
         final target = pkg.searchableTargetLower;
         return terms.every((term) => target.contains(term));
      }

      var matchedPackages = preFiltered.where((pkg) => matchesQuery(pkg, queryTerms)).toList();

      if (matchedPackages.isEmpty && query.length >= 3) {
         // Use cached vocabulary for blazing fast typo-correction
         if (_cachedVocabulary == null) {
            final Set<String> vocab = {};
            for (var pkg in _allData) {
               final words = "${pkg.packageName} ${pkg.speciality}".toLowerCase().split(_nonWordRegExp);
               for (var w in words) {
                  if (w.length >= 3) vocab.add(w);
               }
            }
            _cachedVocabulary = vocab.toList();
         }
         final vocabularyList = _cachedVocabulary!;

         final queryWords = query.split(_spaceRegExp);
         bool hasCorrected = false;
         List<String> correctedTerms = [];

         // Helper to check if two words are actually similar (share starting chars or significant overlap)
         bool isTrulySimilar(String queryWord, String matchWord) {
            int editDistance(String a, String b) {
               if (a == b) return 0;
               if (a.isEmpty) return b.length;
               if (b.isEmpty) return a.length;

               // Optimized 1D array approach to prevent severe memory allocation lag
               var v0 = List<int>.filled(b.length + 1, 0);
               var v1 = List<int>.filled(b.length + 1, 0);

               for (int i = 0; i <= b.length; i++) {
                 v0[i] = i;
               }

               for (int i = 0; i < a.length; i++) {
                 v1[0] = i + 1;
                 for (int j = 0; j < b.length; j++) {
                   final deletionCost = v0[j + 1] + 1;
                   final insertionCost = v1[j] + 1;
                   final substitutionCost = a[i] == b[j] ? v0[j] : v0[j] + 1;

                   int min = deletionCost;
                   if (insertionCost < min) min = insertionCost;
                   if (substitutionCost < min) min = substitutionCost;
                   v1[j + 1] = min;
                 }
                 final temp = v0;
                 v0 = v1;
                 v1 = temp;
               }
               return v0[b.length];
            }

            // Strong guardrails: same first letter and small length difference.
            if (queryWord[0] != matchWord[0]) return false;
            if ((queryWord.length - matchWord.length).abs() > 2) return false;

            // Prefer near-typo edits only.
            final distance = editDistance(queryWord, matchWord);
            final maxLen = queryWord.length > matchWord.length ? queryWord.length : matchWord.length;
            if (distance <= 2 && (distance / maxLen) <= 0.34) return true;

            // Fallback overlap check for medical tokens.
            final qChars = queryWord.split('').toSet();
            final mChars = matchWord.split('').toSet();
            final common = qChars.intersection(mChars).length;
            final maxSetLen = qChars.length > mChars.length ? qChars.length : mChars.length;
            return (common / maxSetLen) >= 0.72;
         }

         for (var qWord in queryWords) {
            if (qWord.length < 3) {
               correctedTerms.add(qWord);
               continue;
            }

            final results = await FuzzyBolt.searchWithScores<String>(
               vocabularyList,
               qWord,
               selectors: [(String s) => s],
               strictThreshold: 0.80,
               typeThreshold: 0.70,
               maxResults: 1,
            );

            // Only use correction if score is high AND words are truly similar
            if (results.isNotEmpty && results.first.score > 0.82 && isTrulySimilar(qWord, results.first.item)) {
               final bestWord = results.first.item;
               correctedTerms.add(bestWord);
               if (bestWord != qWord) hasCorrected = true;
            } else {
               correctedTerms.add(qWord);
            }
         }

         if (hasCorrected) {
             final correctedQuery = correctedTerms.join(' ');
             final correctedQueryTerms = correctedQuery.split(_spaceRegExp);
             matchedPackages = preFiltered.where((pkg) => matchesQuery(pkg, correctedQueryTerms)).toList();
             // Only set corrected query if we found results with the correction
             if (matchedPackages.isNotEmpty) {
               _correctedSearchQuery = correctedQuery;
             }
         }
      }

      // Restore exact match boosting / sorting
      matchedPackages.sort((a, b) {
          // Boost exact code match
          if (a.packageCode.toLowerCase() == query) return -1;
          if (b.packageCode.toLowerCase() == query) return 1;

          // Push those that start with the first search term to the top
          final firstTerm = query.split(_spaceRegExp).first;
          final aStarts = a.packageName.toLowerCase().startsWith(firstTerm);
          final bStarts = b.packageName.toLowerCase().startsWith(firstTerm);
          if (aStarts && !bStarts) return -1;
          if (!aStarts && bStarts) return 1;

          return a.packageName.compareTo(b.packageName);
      });

      filtered = matchedPackages;
    }

    // Sort (Only if not searching or if explicit sort column is set overriding relevance)
    if (_searchQuery.isNotEmpty && _sortColumn == null) {
       // already sorted by relevance in the search block above
    } else if (_currentDataset == 'frequent' && _sortColumn == null) {
      // Default sort for frequent: Descending view count
      filtered.sort((a, b) {
        final countA = _viewCounts[a.packageCode] ?? 0;
        final countB = _viewCounts[b.packageCode] ?? 0;
        return countB.compareTo(countA); // Descending
      });
    } else if (_sortColumn != null) {
      filtered.sort((a, b) {
        int cmp = 0;
        switch (_sortColumn) {
          case 'rate': cmp = a.rate.compareTo(b.rate); break;
          case 'code': cmp = a.packageCode.compareTo(b.packageCode); break;
          case 'name': cmp = a.packageName.compareTo(b.packageName); break;
          case 'srNo': 
             final sA = int.tryParse(a.srNo) ?? 0;
             final sB = int.tryParse(b.srNo) ?? 0;
             cmp = sA.compareTo(sB);
             break;
        }
        return _sortAscending ? cmp : -cmp;
      });
    }

    _filteredData = filtered;
    _totalRows = _filteredData.length;
    _totalPages = (_totalRows / _pageSize).ceil();
    if (_totalPages == 0) {
      _currentPage = 1;
    } else if (_currentPage > _totalPages) _currentPage = _totalPages;
  }

  List<MedicalPackage> get _currentTabPackages {
    if (_currentDataset == 'uploaded') return uploadedData;
    
    // For favorites/frequent, we start with allData but strictly limited to the subset
    if (_currentDataset == 'favorites') {
      return _allData.where((p) => _favoriteIds.contains(p.packageCode)).toList();
    }
    if (_currentDataset == 'frequent') {
      return _allData.where((p) => (_viewCounts[p.packageCode] ?? 0) >= 2).toList();
    }
    
    // For normal datasets (packages/robotic), _allData is already loaded with just that content
    return _allData;
  }

  String _normalizeCategoryBucket(MedicalPackage pkg) {
    final category = pkg.packageCategory.toLowerCase();
    final name = pkg.packageName.toLowerCase();
    final stratification = pkg.packageStratification.toLowerCase();
    final combined = '$category $name $stratification';

    if (_standalonePattern.hasMatch(combined)) {
      return 'Stand Alone';
    }

    if (_addonPattern.hasMatch(combined)) {
      return 'Add Ons';
    }

    final hasImplantValue = pkg.implant.isNotEmpty &&
        pkg.implant.toUpperCase() != 'NO IMPLANT' &&
        pkg.implant.toUpperCase() != 'NO';
    if (hasImplantValue || _implantPattern.hasMatch(combined)) {
      return 'Implant';
    }

    return 'Regular';
  }

  List<String> getUniqueValues(String field) {
    // We use _currentTabPackages so options reflect what's possible in this tab
    // We do NOT use _filteredData here, because that would hide options as you select filters (narrowing too much)
    final source = _currentTabPackages;

    if (field == 'implant') {
       // Normalize: if implant is 'NO IMPLANT', 'No', or empty => NO, otherwise YES
       final hasYes = source.any((e) => e.implant.isNotEmpty && e.implant.toUpperCase() != 'NO IMPLANT' && e.implant.toUpperCase() != 'NO');
       final hasNo = source.any((e) => e.implant.isEmpty || e.implant.toUpperCase() == 'NO IMPLANT' || e.implant.toUpperCase() == 'NO');
       return [
         if (hasYes) 'YES',
         if (hasNo) 'NO',
       ];
    }
    switch (field) {
      case 'category':
        final available = source
            .map((e) => _normalizeCategoryBucket(e))
            .toSet();
        const preferredOrder = ['Regular', 'Add Ons', 'Implant', 'Stand Alone'];
        return preferredOrder.where((v) => available.contains(v)).toList();
      case 'speciality': return source.map((e) => e.speciality).toSet().toList()..sort();
      case 'govtReserve': return source.map((e) => e.govtReserve).where((e) => e.isNotEmpty).toSet().toList()..sort();
      case 'packageStratification': return source.map((e) => e.packageStratification).toSet().toList()..sort();
      case 'packageList': return source.map((e) => e.packageList).where((e) => e.isNotEmpty).toSet().toList()..sort();
      default: return [];
    }
  }

  String? findMatchingSpeciality(String userSpeciality) {
    if (userSpeciality.isEmpty) return null;
    final normalizedInput = userSpeciality.toLowerCase().trim();
    
    // 1. Exact match (case-insensitive)
    for (var spec in uniqueSpecialities) {
      if (spec.toLowerCase() == normalizedInput) return spec;
    }

    // 2. Contains match (e.g. "Cardio" in "Cardiology")
    for (var spec in uniqueSpecialities) {
      if (spec.toLowerCase().contains(normalizedInput) || normalizedInput.contains(spec.toLowerCase())) {
        return spec;
      }
    }
    
    return null;
  }

  // Keeping export methods as helpers
  Future<String> generateCsv() async {
    List<List<dynamic>> rows = [];
    rows.add([
      'SR NO', 'PACKAGE CATEGORY', 'SPECIALITY', 'PACKAGE CODE', 
      'PACKAGE NAME', 'RATE', 'GOVT RESERVE', 'IMPLANT', 
      'PACKAGE STRATIFICATION', 'PRE AUTH DOCUMENT', 'CLAIM DOCUMENT'
    ]);

    for (var pkg in _filteredData) {
      rows.add([
        pkg.srNo, pkg.packageCategory, pkg.speciality, pkg.packageCode,
        pkg.packageName, pkg.rate, pkg.govtReserve, pkg.implant,
        pkg.packageStratification, pkg.preAuthDocument, pkg.claimDocument
      ]);
    }

    final csvString = const ListToCsvConverter().convert(rows);
    return csvString; 
  }

  Future<List<int>?> generateExcelData() async {
     final excel = Excel.createExcel();
     final Sheet sheet = excel['Sheet1'];
     
     sheet.appendRow([
       TextCellValue('SR NO'), TextCellValue('PACKAGE CATEGORY'), TextCellValue('SPECIALITY'), TextCellValue('PACKAGE CODE'),
       TextCellValue('PACKAGE NAME'), TextCellValue('RATE'), TextCellValue('GOVT RESERVE'), TextCellValue('IMPLANT'),
       TextCellValue('PACKAGE STRATIFICATION'), TextCellValue('PRE AUTH DOCUMENT'), TextCellValue('CLAIM DOCUMENT')
     ]);

     for (var pkg in _filteredData) {
       sheet.appendRow([
         TextCellValue(pkg.srNo), TextCellValue(pkg.packageCategory), TextCellValue(pkg.speciality), TextCellValue(pkg.packageCode),
         TextCellValue(pkg.packageName), IntCellValue(pkg.rate.toInt()), TextCellValue(pkg.govtReserve), TextCellValue(pkg.implant),
         TextCellValue(pkg.packageStratification), TextCellValue(pkg.preAuthDocument), TextCellValue(pkg.claimDocument)
       ]);
     }
     
     return excel.encode();
  }
}
