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
  static const String _pwaDismissedAtKey = 'pwa_install_dismissed_at';

  /// Cooldown period: set to 0 for now to ensure dialog shows up immediately for testing
  static const int _cooldownDays = 0;

  /// Check if the browser supports PWA installation and the event was captured
  static bool get isInstallPromptAvailable {
    if (!kIsWeb) return false;
    try {
      final result = _isInstallPromptAvailableJs().toDart;
      debugPrint('[PWA] isInstallPromptAvailable: $result');
      return result;
    } catch (e) {
      debugPrint('[PWA] Error checking PWA prompt availability: $e');
      return false;
    }
  }

  /// Trigger the browser's install prompt
  static bool promptInstall() {
    if (!kIsWeb) return false;
    try {
      return _promptInstallJs().toDart;
    } catch (e) {
      debugPrint('[PWA] Error triggering PWA install: $e');
      return false;
    }
  }

  /// Check if the user has recently dismissed the install dialog.
  /// Returns true only if dismissed within the cooldown period.
  /// After the cooldown expires, the prompt can show again.
  static Future<bool> hasUserDismissedPrompt() async {
    final prefs = await SharedPreferences.getInstance();
    final dismissed = prefs.getBool(_pwaDismissedKey) ?? false;
    if (!dismissed) {
      debugPrint('[PWA] hasUserDismissedPrompt: false (never dismissed)');
      return false;
    }

    // Check if cooldown has expired
    final dismissedAtMs = prefs.getInt(_pwaDismissedAtKey) ?? 0;
    if (dismissedAtMs == 0) {
      // Legacy flag without timestamp — clear it so prompt shows again
      debugPrint('[PWA] hasUserDismissedPrompt: false (legacy flag, clearing)');
      await prefs.remove(_pwaDismissedKey);
      return false;
    }

    final dismissedAt = DateTime.fromMillisecondsSinceEpoch(dismissedAtMs);
    final elapsed = DateTime.now().difference(dismissedAt);
    if (elapsed.inDays >= _cooldownDays) {
      // Cooldown expired — clear the flag so prompt shows again
      debugPrint('[PWA] hasUserDismissedPrompt: false (cooldown expired after ${elapsed.inDays} days)');
      await prefs.remove(_pwaDismissedKey);
      await prefs.remove(_pwaDismissedAtKey);
      return false;
    }

    debugPrint('[PWA] hasUserDismissedPrompt: true (dismissed ${elapsed.inDays} days ago, cooldown ${_cooldownDays} days)');
    return true;
  }

  /// Mark the custom install dialog as dismissed with a timestamp
  static Future<void> markPromptDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_pwaDismissedKey, true);
    await prefs.setInt(_pwaDismissedAtKey, DateTime.now().millisecondsSinceEpoch);
    debugPrint('[PWA] Prompt dismissed, will re-show after $_cooldownDays days');
  }

  /// Force-reset the dismissal flag (useful for testing / admin override)
  static Future<void> resetDismissal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pwaDismissedKey);
    await prefs.remove(_pwaDismissedAtKey);
    debugPrint('[PWA] Dismissal flag reset');
  }
}
