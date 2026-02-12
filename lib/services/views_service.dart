import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class SavedView {
  final String name;
  final String searchQuery;
  final Map<String, List<String>> activeFilters;
  final String? sortColumn;
  final bool sortAscending;

  SavedView({
    required this.name,
    required this.searchQuery,
    required this.activeFilters,
    this.sortColumn,
    this.sortAscending = true,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'searchQuery': searchQuery,
      'activeFilters': activeFilters,
      'sortColumn': sortColumn,
      'sortAscending': sortAscending,
    };
  }

  factory SavedView.fromJson(Map<String, dynamic> json) {
    // Handle dynamic map conversion for filters
    var filters = <String, List<String>>{};
    if (json['activeFilters'] != null) {
      Map<String, dynamic> rawFilters = json['activeFilters'];
      rawFilters.forEach((key, value) {
        filters[key] = List<String>.from(value);
      });
    }

    return SavedView(
      name: json['name'],
      searchQuery: json['searchQuery'] ?? '',
      activeFilters: filters,
      sortColumn: json['sortColumn'],
      sortAscending: json['sortAscending'] ?? true,
    );
  }
}

class ViewsService {
  static const String _storageKey = 'maa_yojana_saved_views';

  Future<void> saveView(SavedView view) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> currentList = prefs.getStringList(_storageKey) ?? [];
    
    // Check if name exists and update, or add new
    List<SavedView> views = currentList
        .map((str) => SavedView.fromJson(jsonDecode(str)))
        .toList();
    
    // Remove existing with same name if any
    views.removeWhere((v) => v.name == view.name);
    views.add(view);

    // Save back
    final List<String> newList = views.map((v) => jsonEncode(v.toJson())).toList();
    await prefs.setStringList(_storageKey, newList);
  }

  Future<List<SavedView>> getAllViews() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> list = prefs.getStringList(_storageKey) ?? [];
    return list.map((str) => SavedView.fromJson(jsonDecode(str))).toList();
  }

  Future<void> deleteView(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> currentList = prefs.getStringList(_storageKey) ?? [];
    
    List<SavedView> views = currentList
        .map((str) => SavedView.fromJson(jsonDecode(str)))
        .toList();
        
    views.removeWhere((v) => v.name == name);
    
    final List<String> newList = views.map((v) => jsonEncode(v.toJson())).toList();
    await prefs.setStringList(_storageKey, newList);
  }
}
