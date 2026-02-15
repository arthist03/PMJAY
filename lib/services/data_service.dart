import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/medical_package.dart';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';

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
  List<MedicalPackage> _uploadedData = [];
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
  List<MedicalPackage> get uploadedData => _uploadedData;
  bool get hasUploadedData => _uploadedData.isNotEmpty;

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

  // --- Public Methods for UI ---

  void setSearch(String query) {
    _searchQuery = query;
    _currentPage = 1;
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
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );

      if (result != null) {
        _isLoading = true;
        notifyListeners();

        File file = File(result.files.single.path!);
        var bytes = file.readAsBytesSync();
        var excel = Excel.decodeBytes(bytes);

        _uploadedData.clear();

        for (var table in excel.tables.keys) {
          int rowIndex = 0;
          for (var row in excel.tables[table]!.rows) {
            if (rowIndex == 0) { // Skip header
              rowIndex++;
              continue; 
            }
            
            try {
               // rate parsing from Excel (assuming column 3)
               final rateStr = row[3]?.value?.toString() ?? '0';
               final rateNum = num.tryParse(rateStr.replaceAll(',', '')) ?? 0;

               _uploadedData.add(MedicalPackage(
                srNo: row[0]?.value?.toString() ?? '',
                packageCode: row[1]?.value?.toString() ?? '',
                packageName: row[2]?.value?.toString() ?? '',
                rate: rateNum,
                speciality: row[4]?.value?.toString() ?? 'Unknown',
                packageCategory: row[5]?.value?.toString() ?? 'General',
                implant: row[6]?.value?.toString() ?? '',
                govtReserve: '', // Assuming not in simplified excel or col index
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

        _currentDataset = 'uploaded';
        _processData();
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

  Future<void> loadDataset(String type) async {
    _isLoading = true;
    _currentDataset = type;
    notifyListeners();

    if (type == 'uploaded') {
       if (_uploadedData.isEmpty) {
         _filteredData = [];
         _totalRows = 0;
       }
       _processData();
       _isLoading = false;
       notifyListeners();
       return;
    }

    try {
      final String response = await rootBundle.loadString(type == 'robotic' ? 'assets/robotic_surgeries.json' : 'assets/packages.json');
      
      // Compute in background
      _allData = await compute(parsePackages, response);
      
      _processData();
    } catch (e) {
      debugPrint('Error loading dataset: $e');
      _allData = [];
    }

    _isLoading = false;
    notifyListeners();
  }

  void _processData() {
    List<MedicalPackage> sourceData;
    if (_currentDataset == 'uploaded') {
      sourceData = _uploadedData;
    } else {
      sourceData = _allData;
    }
    
    var filtered = sourceData.where((pkg) {
      bool matchesSearch = true;
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        matchesSearch = pkg.packageName.toLowerCase().contains(query) ||
                        pkg.packageCode.toLowerCase().contains(query) || 
                        pkg.speciality.toLowerCase().contains(query);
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

      return matchesSearch && matchesFilters;
    }).toList();

    // Sort
    if (_sortColumn != null) {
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
    if (_currentPage > _totalPages && _totalPages > 0) _currentPage = _totalPages;
    if (_currentPage < 1) _currentPage = 1;
  }

  List<String> getUniqueValues(String field) {
    if (field == 'implant') {
       return _allData.map((e) => e.implant).where((e) => e.isNotEmpty).toSet().toList()..sort();
    }
    switch (field) {
      case 'category': return uniqueCategories.toList()..sort();
      case 'speciality': return uniqueSpecialities.toList()..sort();
      case 'govtReserve': return _allData.map((e) => e.govtReserve).toSet().toList()..sort();
      case 'packageStratification': return _allData.map((e) => e.packageStratification).toSet().toList()..sort();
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
