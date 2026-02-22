import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  bool get isDarkMode {
    if (_themeMode == ThemeMode.system) {
       // We can't cleanly get platform brightness here without context or window, 
       // so this is mostly for the manual override check. Actually Flutter's 
       // MaterialApp handles 'system', but if UI needs to know if the CURRENT 
       // active theme is dark for a toggle switch, it's better to pass context.
       // However, we'll keep it simple for now or rely on Theme.of(context).brightness
      return false; 
    }
    return _themeMode == ThemeMode.dark;
  }

  ThemeProvider() {
    _loadTheme();
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    _saveTheme();
    notifyListeners();
  }

  // Legacy method for backwards compatibility with the quick switch
  void toggleTheme(bool isDark) {
    setThemeMode(isDark ? ThemeMode.dark : ThemeMode.light);
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final String? themeStr = prefs.getString('themeMode');
    
    if (themeStr != null) {
      switch (themeStr) {
        case 'light':
          _themeMode = ThemeMode.light;
          break;
        case 'dark':
          _themeMode = ThemeMode.dark;
          break;
        case 'system':
        default:
          _themeMode = ThemeMode.system;
          break;
      }
      notifyListeners();
    } else {
      // Legacy migration: check old boolean key
      final isDark = prefs.getBool('isDarkMode');
      if (isDark != null) {
        _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
        _saveTheme(); // Migrate to new format
        notifyListeners();
      }
    }
  }

  Future<void> _saveTheme() async {
    final prefs = await SharedPreferences.getInstance();
    String themeStr = 'system';
    if (_themeMode == ThemeMode.light) themeStr = 'light';
    if (_themeMode == ThemeMode.dark) themeStr = 'dark';
    await prefs.setString('themeMode', themeStr);
  }
}
