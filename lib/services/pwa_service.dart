import 'package:flutter/foundation.dart';
import 'dart:js_interop';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

@JS('isInstallPromptAvailable')
external JSBoolean _isInstallPromptAvailableJs();

@JS('promptInstall')
external JSBoolean _promptInstallJs();

class PwaService {
  static const String _pwaDismissedKey = 'pwa_install_dismissed';

  /// Check if the browser supports PWA installation and the event was captured
  static bool get isInstallPromptAvailable {
    if (!kIsWeb) return false;
    try {
      return _isInstallPromptAvailableJs().toDart;
    } catch (e) {
      debugPrint("Error checking PWA prompt availability: $e");
      return false;
    }
  }

  /// Trigger the browser's install prompt
  static bool promptInstall() {
    if (!kIsWeb) return false;
    try {
      return _promptInstallJs().toDart;
    } catch (e) {
      debugPrint("Error triggering PWA install: $e");
      return false;
    }
  }

  /// Check if the user has previously dismissed our custom install dialog
  static Future<bool> hasUserDismissedPrompt() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_pwaDismissedKey) ?? false;
  }

  /// Mark the custom install dialog as dismissed
  static Future<void> markPromptDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_pwaDismissedKey, true);
  }
}
