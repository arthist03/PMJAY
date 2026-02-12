import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/medical_package.dart';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

// Top-level function for compute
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
    // If the file ended with "},", after wrapping we have "},]".
    if (jsonString.endsWith(',]')) {
      jsonString = jsonString.substring(0, jsonString.length - 2) + ']';
    }
    
    // 3. Handle case where file ends with "}" (no comma) but we wrapped it.
    // That case "..., {}]" is valid.
    
    final List<dynamic> parsed = jsonDecode(jsonString);
    return parsed.map<MedicalPackage>((json) => MedicalPackage.fromJson(json)).toList();
  } catch (e) {
    debugPrint("JSON Parse Error: $e");
    // Fallback: If strict parsing fails, try to parse line by line or object by object?
    // For now, return empty to avoid crashing.
    return [];
  }
}

class DataService extends ChangeNotifier {
  List<MedicalPackage> _allData = [];
  List<MedicalPackage> _filteredData = [];
  String _currentDataset = 'packages';
  String _searchQuery = '';
  final Map<String, Set<String>> _activeFilters = {};
  String? _sortColumn;
  bool _sortAscending = true;
  int _currentPage = 1;
  int _pageSize = 25;
  bool _isLoading = false;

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
  int get filteredRows => _filteredData.length; // Added for convenience 
  
  Set<String> get uniqueCodes => _allData.map((e) => e.packageCode).toSet();
  Set<String> get uniqueSpecialities => _allData.map((e) => e.speciality).toSet();
  Set<String> get uniqueCategories => _allData.map((e) => e.packageCategory).toSet();
  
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
    // Using filtered total as context generally makes more sense in search UIs
    // But user prompt example "1-25 of 3,453" suggests total dataset.
    // I will return "X-Y of Z" where Z is filtered count to be standard standard,
    // unless user explicitly meant total dataset even when filtered.
    // Let's assume standard behavior: Z is the count of items matching the criteria.
    return '$start-$end of ${_filteredData.length}'; 
  }

  // Methods
  Future<void> loadDataset(String name) async {
    _isLoading = true;
    notifyListeners();

    try {
      final String fileName = name == 'robotic' 
          ? 'assets/robotic_surgeries.json' 
          : 'assets/packages.json';
          
      final String jsonString = await rootBundle.loadString(fileName);
      
      // Compute in background
      _allData = await compute(parsePackages, jsonString);
      _currentDataset = name;
      _cacheValues();
      
      // Reset state
      _activeFilters.clear();
      _searchQuery = '';
      _sortColumn = null;
      _sortAscending = true;
      _currentPage = 1;
      
      _applyFiltersAndSearch();
    } catch (e) {
      debugPrint('Error loading dataset: $e');
      _allData = [];
      _filteredData = [];
      _applyFiltersAndSearch(); // Ensure filtered data is refined (empty)
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _applyFiltersAndSearch() {
    List<MedicalPackage> temp = List.from(_allData);

    // 1. Active Filters (Applied FIRST as requested)
    if (_activeFilters.isNotEmpty) {
      temp = temp.where((pkg) {
        for (var entry in _activeFilters.entries) {
          final field = entry.key;
          final validValues = entry.value;
          if (validValues.isEmpty) continue;
          
          String val = '';
          switch (field) {
             case 'category': val = pkg.packageCategory; break;
             case 'speciality': val = pkg.speciality; break;
             case 'govtReserve': val = pkg.govtReserve; break;
             case 'implant': val = pkg.implant; break;
             case 'packageStratification': val = pkg.packageStratification; break;
             default: val = '';
          }
          if (!validValues.contains(val)) return false;
        }
        return true;
      }).toList();
    }

    // 2. Advanced Search
    if (_searchQuery.isNotEmpty) {
      // Regex to tokenize: "quoted string" OR key:value OR non-whitespace
      // Matches: 
      // 1. key: "value"  -> \w+:\s*"[^"]+"
      // 2. key:value     -> \w+:\S+
      // 3. "phrase"      -> "[^"]+"
      // 4. word          -> \S+
      final regex = RegExp(r'(\w+:\s*"[^"]+"|\w+:\S+|"[^"]+"|\S+)', caseSensitive: false);
      final tokens = regex.allMatches(_searchQuery)
          .map((m) => m.group(0)!)
          .toList();

      debugPrint('Search Query: $_searchQuery');
      debugPrint('Tokens: $tokens');

      temp = temp.where((pkg) {
        for (var token in tokens) {
            String t = token;
            bool isNegated = false; // Could add -term support later if needed

            // Handle Quotes inside token
            if (t.startsWith('"') && t.endsWith('"') && t.length >= 2) {
              final phrase = t.substring(1, t.length - 1).toLowerCase();
              // Quoted phrase -> Exact match across all fields (or loose match?)
              // Request says: "Burns Management" -> exact phrase match across all fields
              // We'll search concatenated string.
              final fullText = '${pkg.packageCode} ${pkg.packageName} ${pkg.speciality} ${pkg.packageCategory} ${pkg.srNo} ${pkg.govtReserve} ${pkg.implant} ${pkg.preAuthDocument} ${pkg.claimDocument}'.toLowerCase();
              if (!fullText.contains(phrase)) return false;
              continue; 
            }
            
            // Handle Key:Value
            if (t.contains(':') && !t.startsWith('"') && !t.endsWith('"')) {
               final parts = t.split(':');
               if (parts.length >= 2) { 
                 final key = parts[0].toLowerCase();
                 var val = parts.sublist(1).join(':').toLowerCase();
                 
                 // Remove quotes from value if present (e.g. name:"thermal burns")
                 if (val.startsWith('"') && val.endsWith('"') && val.length >= 2) {
                   val = val.substring(1, val.length - 1);
                 }

                 bool match = false;
                 switch (key) {
                   case 'code': match = pkg.packageCode.toLowerCase().contains(val); break;
                   case 'spec': match = pkg.speciality.toLowerCase().contains(val); break;
                   case 'cat': match = pkg.packageCategory.toLowerCase().contains(val); break;
                   case 'name': match = pkg.packageName.toLowerCase().contains(val); break;
                   case 'reserve': match = pkg.govtReserve.toLowerCase().contains(val); break;
                   case 'implant': match = pkg.implant.toLowerCase().contains(val); break;
                   default: 
                     // Unknown key, treat as free text search? 
                     // Or ignore? Let's treat as text for robustness.
                     match = '${pkg.packageCode} ${pkg.packageName}'.toLowerCase().contains(val);
                 }
                 if (!match) return false;
                 continue;
               }
            }
            
            // Plain Text Token -> Search ALL fields
            final q = t.toLowerCase();
            final fullText = '${pkg.packageCode} ${pkg.packageName} ${pkg.speciality} ${pkg.packageCategory} ${pkg.srNo} ${pkg.govtReserve} ${pkg.implant} ${pkg.preAuthDocument} ${pkg.claimDocument}'.toLowerCase();
            if (!fullText.contains(q)) return false;
        }
        return true;
      }).toList();
      
      debugPrint('Results found: ${temp.length}');
    }

    // 3. Sort
    if (_sortColumn != null) {
      temp.sort((a, b) {
        int cmp = 0;
        switch (_sortColumn) {
          case 'rate': cmp = a.rate.compareTo(b.rate); break;
          case 'code': cmp = a.packageCode.compareTo(b.packageCode); break;
          case 'name': cmp = a.packageName.compareTo(b.packageName); break;
          case 'speciality': cmp = a.speciality.compareTo(b.speciality); break;
          case 'category': cmp = a.packageCategory.compareTo(b.packageCategory); break;
          case 'srNo': 
             final nA = num.tryParse(a.srNo) ?? 0;
             final nB = num.tryParse(b.srNo) ?? 0;
             cmp = nA.compareTo(nB);
             break;
          default: cmp = 0;
        }
        return _sortAscending ? cmp : -cmp;
      });
    }

    _filteredData = temp;
    _currentPage = 1;
    notifyListeners();
  }

  Map<String, List<String>> _cachedUniqueValues = {};

  // ... (inside loadDataset after _allData = await compute...)
  
  void _cacheValues() {
    _cachedUniqueValues.clear();
    final fields = ['category', 'speciality', 'govtReserve', 'implant', 'packageStratification'];
    
    for (var field in fields) {
      Set<String> values = {};
      for (var p in _allData) {
         switch(field) {
           case 'category': values.add(p.packageCategory); break;
           case 'speciality': values.add(p.speciality); break;
           case 'govtReserve': values.add(p.govtReserve); break;
           case 'implant': values.add(p.implant); break;
           case 'packageStratification': values.add(p.packageStratification); break;
         }
      }
      final list = values.toList()..sort();
      _cachedUniqueValues[field] = list;
    }
  }

  // Update loadDataset to call this
  // ...

  List<String> getUniqueValues(String field) {
    if (_cachedUniqueValues.containsKey(field)) {
      return _cachedUniqueValues[field]!;
    }
    return [];
  }

  void setSearch(String query) {
    _searchQuery = query;
    _applyFiltersAndSearch();
  }
  
  void toggleFilter(String field, String value) {
     if (!_activeFilters.containsKey(field)) {
       _activeFilters[field] = {};
     }
     if (_activeFilters[field]!.contains(value)) {
       _activeFilters[field]!.remove(value);
     } else {
       _activeFilters[field]!.add(value);
     }
     _applyFiltersAndSearch();
  }

  void clearFilters() {
    _activeFilters.clear();
    _applyFiltersAndSearch();
  }

  void setSort(String col) {
    if (_sortColumn == col) {
      _sortAscending = !_sortAscending;
    } else {
      _sortColumn = col;
      _sortAscending = true;
    }
    _applyFiltersAndSearch(); // apply calling notifyListeners
  }

  void setPage(int p) {
    _currentPage = p;
    notifyListeners();
  }
  
  void setPageSize(int s) {
    _pageSize = s;
    _currentPage = 1; 
    notifyListeners();
  }
  void restoreView(String query, Map<String, List<String>> filters, String? sortCol, bool sortAsc) {
     _searchQuery = query;
     _activeFilters.clear();
     filters.forEach((key, value) {
       _activeFilters[key] = value.toSet();
     });
     _sortColumn = sortCol;
     _sortAscending = sortAsc;
     _currentPage = 1;
     _applyFiltersAndSearch();
  }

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
