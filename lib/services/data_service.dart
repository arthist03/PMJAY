import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/medical_package.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:string_similarity/string_similarity.dart';

// Top-level function for compute
List<MedicalPackage> parsePackages(String jsonString) {
  try {
    jsonString = jsonString.trim();
    if (jsonString.isEmpty) return [];

    // 1. Fix missing outer brackets
    if (!jsonString.startsWith('[')) {
      jsonString = '[$jsonString]';
    }

    // 2. Fix trailing comma inside the array (e.g. "...,]")
    if (jsonString.endsWith(',]')) {
      jsonString = jsonString.substring(0, jsonString.length - 2) + ']';
    }
    
    final List<dynamic> parsed = jsonDecode(jsonString);
    return parsed.map<MedicalPackage>((json) => MedicalPackage.fromJson(json)).toList();
  } catch (e) {
    debugPrint("JSON Parse Error: $e");
    return [];
  }
}

class UploadedFile {
  final String name;
  final List<MedicalPackage> data;
  UploadedFile({required this.name, required this.data});
}

class DataService extends ChangeNotifier {
  List<MedicalPackage> _allData = [];
  List<MedicalPackage> _filteredData = [];
  String _currentDataset = 'packages';
  String _lastActiveDataset = 'packages'; // Track the user's selected tab
  String _searchQuery = '';
  final Map<String, Set<String>> _activeFilters = {};
  String? _sortColumn;
  bool _sortAscending = true;
  int _currentPage = 1;
  int _pageSize = 25;
  bool _isLoading = false;
  
  // Changed from singular _uploadedData list to list of files
  List<UploadedFile> _uploadedFiles = [];
  
  int _totalRows = 0;
  int _totalPages = 0;

  // Getters
  List<MedicalPackage> get allData => _allData;
  List<MedicalPackage> get filteredData => _filteredData;
  String get currentDataset => _currentDataset;
  bool get isLoading => _isLoading;
  int get currentPage => _currentPage;
  int get pageSize => _pageSize;
  String? get sortColumn => _sortColumn;
  bool get sortAscending => _sortAscending;
  Map<String, Set<String>> get activeFilters => _activeFilters;
  String get currentSearchQuery => _searchQuery;
  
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
  int get totalRows => _allData.length;
  int get filteredRows => _filteredData.length;
  
  Set<String> get uniqueCodes => _allData.map((e) => e.packageCode).toSet();
  Set<String> get uniqueSpecialities => _allData.map((e) => e.speciality).toSet();
  Set<String> get uniqueCategories => _allData.map((e) => e.packageCategory).toSet();
  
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
    notifyListeners();
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('favorites', _favoriteIds);
  }

  void toggleFavorite(String packageCode) {
    if (_favoriteIds.contains(packageCode)) {
      _favoriteIds.remove(packageCode);
    } else {
      _favoriteIds.add(packageCode);
    }
    _saveFavorites();
    if (_currentDataset == 'favorites') {
      _processData();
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
        debugPrint('Error loading view counts: $e');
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

    if (query.isNotEmpty) {
      if (_currentDataset != 'all_search') {
        _lastActiveDataset = _currentDataset; // Save current tab
        _currentDataset = 'all_search';
        
        // Load EVERYTHING for global search
        _isLoading = true;
        notifyListeners();
        
        try {
          final String standardJson = await rootBundle.loadString('assets/packages.json');
          final String roboticJson = await rootBundle.loadString('assets/robotic_surgeries.json');
          
          final standardList = await compute(parsePackages, standardJson);
          final roboticList = await compute(parsePackages, roboticJson);
          
          _allData = [...standardList, ...roboticList];
        } catch (e) {
          debugPrint('Error loading all data for search: $e');
        }
        
        _isLoading = false;
      }
    } else {
      // Restore previous state if clearing search
      if (_currentDataset == 'all_search') {
         await loadDataset(_lastActiveDataset);
         return; // loadDataset will notifyListeners
      }
    }

    _processData();
    notifyListeners();
  }

  void setSort(String column) {
    if (_sortColumn == column) {
      _sortAscending = !_sortAscending;
    } else {
      _sortColumn = column;
      _sortAscending = true;
    }
    _processData();
    notifyListeners();
  }

  void toggleFilter(String field, String value) {
    if (_activeFilters.containsKey(field) && _activeFilters[field]!.contains(value)) {
      _activeFilters[field]!.remove(value);
      if (_activeFilters[field]!.isEmpty) _activeFilters.remove(field);
    } else {
      if (!_activeFilters.containsKey(field)) _activeFilters[field] = {};
      _activeFilters[field]!.add(value);
    }
    _currentPage = 1;
    _processData();
    notifyListeners();
  }
  
  void clearFilters() {
    _activeFilters.clear();
    _currentPage = 1;
    _processData();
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

        File file = File(result.files.single.path!);
        String fileName = result.files.single.name;
        
        // Basic check for duplicate file names
        if (_uploadedFiles.any((f) => f.name == fileName)) {
           // Append timestamp or counter if needed, or just block
           // For simplicity, we allow it (user might want to update), but let's append random suffix
           fileName = '$fileName (${DateTime.now().millisecond})';
        }

        var bytes = file.readAsBytesSync();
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
                packageCategory: row[5]?.value?.toString() ?? 'General',
                implant: row[6]?.value?.toString() ?? '',
                govtReserve: '', 
                packageStratification: '',
                preAuthDocument: '',
                claimDocument: '',
               ));
            } catch (e) {
              debugPrint('Error parsing row $rowIndex: $e');
            }
            rowIndex++;
          }
        }
        
        _uploadedFiles.add(UploadedFile(name: fileName, data: newData));

        _currentDataset = 'uploaded';
        _processData(); // This will use the getter uploadedData which combines all files
        _isLoading = false;
        notifyListeners();
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint('Error picking/parsing file: $e');
      rethrow; 
    }
  }

  void removeUploadedFile(UploadedFile file) {
    _uploadedFiles.remove(file);
    if (_uploadedFiles.isEmpty && _currentDataset == 'uploaded') {
      _filteredData = [];
      _totalRows = 0;
    } else {
      _processData();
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
       _processData();
       _isLoading = false;
       notifyListeners();
       return;
    }

    try {
      // Load favorites and view counts if not already
      if (_favoriteIds.isEmpty) await _loadFavorites();
      if (_viewCounts.isEmpty) await _loadViewCounts();

      if (type == 'favorites' || type == 'frequent') {
        // Aggregate ALL data sources for these views
        _isLoading = true;
        notifyListeners();

        final String standardJson = await rootBundle.loadString('assets/packages.json');
        final String roboticJson = await rootBundle.loadString('assets/robotic_surgeries.json');
        
        final standardList = await compute(parsePackages, standardJson);
        final roboticList = await compute(parsePackages, roboticJson);
        
        // Merge lists
        _allData = [...standardList, ...roboticList];
        
        // Also add uploaded if available? User asked for "mix like from robotics and standard". 
        // Keeping uploaded separate usually makes sense, but if they want *everything*, we could include it.
        // For now, let's stick to the built-in assets as they are the main ones.
        
      } else if (_currentDataset != 'uploaded') {
         // Normal switching between specific asset datasets
         final String response = await rootBundle.loadString(type == 'robotic' ? 'assets/robotic_surgeries.json' : 'assets/packages.json');
         _allData = await compute(parsePackages, response);
      }
      
      _processData();
    } catch (e) {
      debugPrint('Error loading dataset: $e');
      if (_allData.isEmpty) _allData = []; // Fallback
    }

    _isLoading = false;
    notifyListeners();
  }

  void _processData() {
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
           if (field == 'category') pkgVal = pkg.packageCategory;
           else if (field == 'speciality') pkgVal = pkg.speciality;
           else if (field == 'implant') pkgVal = pkg.implant;
           else if (field == 'govtReserve') pkgVal = pkg.govtReserve;
           else if (field == 'packageStratification') pkgVal = pkg.packageStratification;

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
    } else {
      final query = _searchQuery.toLowerCase();
      // Scoring list: Pair of (Package, Score)
      // Score > 0.9: Exact/Substring match
      // Score 0.4 - 0.9: Fuzzy match
      // Score < 0.4: Drop
      
      var scoredPackages = <MapEntry<MedicalPackage, double>>[];

      for (var pkg in preFiltered) {
         double score = 0.0;
         final nameLower = pkg.packageName.toLowerCase();
         final codeLower = pkg.packageCode.toLowerCase();
         final specialityLower = pkg.speciality.toLowerCase();

         // 1. Strict substring match (Highest priority)
         if (nameLower.contains(query) || codeLower.contains(query) || specialityLower.contains(query)) {
           score = 1.0;
           // Boost exact code matches
           if (codeLower == query) score = 1.2;
         } else {
           // 2. Fuzzy match
           // We check Similarity with Package Name and Speciality
           // StringSimilarity.compareTwoStrings returns 0.0 to 1.0
           double nameSim = nameLower.similarityTo(query);
           double specSim = specialityLower.similarityTo(query);
           
           score = nameSim > specSim ? nameSim : specSim;
           
           // Penalize very short queries to avoid garbage fuzzy matches
           if (query.length < 3) score *= 0.5;
         }

         if (score > 0.3) { // Threshold for relevance
           scoredPackages.add(MapEntry(pkg, score));
         }
      }

      // Sort by score descending
      scoredPackages.sort((a, b) => b.value.compareTo(a.value));
      
      // --- Fallback: Token-based Fuzzy Search ---
      // If we have no results (or very few) and the query is long enough, 
      // try matching individual words. This helps with typos in long names 
      // (e.g. "pancreak" vs "Excision of Pancreas").
      if (scoredPackages.isEmpty && query.length > 3) {
         final queryWords = query.split(RegExp(r'\s+'));
         
         for (var pkg in preFiltered) {
            double maxWordScore = 0.0;
            // Split package name and speciality into tokens
            final pkgTokens = [
              ...pkg.packageName.toLowerCase().split(RegExp(r'\s+')),
              ...pkg.speciality.toLowerCase().split(RegExp(r'\s+'))
            ];
            
            for (var qWord in queryWords) {
               if (qWord.length < 3) continue; 
               
               for (var pToken in pkgTokens) {
                  // Skip short tokens in package name to avoid matching "of", "in" etc randomly
                  if (pToken.length < 3) continue; 

                  final sim = StringSimilarity.compareTwoStrings(qWord, pToken);
                  if (sim > maxWordScore) maxWordScore = sim;
               }
            }
            
            // Threshold: 0.55 allows "pancreak" (0.85) but filters noise
            if (maxWordScore > 0.55) { 
               // Add with a slight score penalty to ensure they rank below exact matches if mixed
               scoredPackages.add(MapEntry(pkg, maxWordScore * 0.8)); 
            }
         }
         // Re-sort with new additions
         scoredPackages.sort((a, b) => b.value.compareTo(a.value));
      }

      filtered = scoredPackages.map((e) => e.key).toList();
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
    if (_totalPages == 0) _currentPage = 1;
    else if (_currentPage > _totalPages) _currentPage = _totalPages;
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

  List<String> getUniqueValues(String field) {
    // We use _currentTabPackages so options reflect what's possible in this tab
    // We do NOT use _filteredData here, because that would hide options as you select filters (narrowing too much)
    final source = _currentTabPackages;

    if (field == 'implant') {
       return source.map((e) => e.implant).where((e) => e.isNotEmpty).toSet().toList()..sort();
    }
    switch (field) {
      case 'category': return source.map((e) => e.packageCategory).toSet().toList()..sort();
      case 'speciality': return source.map((e) => e.speciality).toSet().toList()..sort();
      case 'govtReserve': return source.map((e) => e.govtReserve).toSet().toList()..sort();
      case 'packageStratification': return source.map((e) => e.packageStratification).toSet().toList()..sort();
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
