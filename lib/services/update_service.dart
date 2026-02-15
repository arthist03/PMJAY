import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class UpdateService {
  
  /// Checks for update and returns details if available, else null.
  static Future<Map<String, dynamic>?> checkForUpdate() async {
    try {
      // 1. Get current app version
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;

      // 2. Fetch config from Firestore
      final doc = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('deploy_config')
          .get();

      if (!doc.exists) return null;

      final data = doc.data()!;
      final latestVersion = data['android_version'] as String;
      final forceUpdate = data['force_update'] as bool? ?? false;
      final apkUrl = data['apk_url'] as String;
      final releaseNotes = data['release_notes'] as String? ?? 'New version available';

      debugPrint('Update Check: Current=$currentVersion, Online=$latestVersion');
      debugPrint('Firestore Data: $data');

      // 3. Compare versions
      if (_isNewerVersion(currentVersion, latestVersion)) {
        debugPrint('Update available!');
        return {
          'latestVersion': latestVersion,
          'forceUpdate': forceUpdate,
          'apkUrl': apkUrl,
          'releaseNotes': releaseNotes,
        };
      }
    } catch (e, stack) {
      debugPrint('Error checking for update: $e\n$stack');
      rethrow; // Allow UI to handle/show error
    }
    return null;
  }

  /// Returns true if [online] is greater than [current]
  static bool _isNewerVersion(String current, String online) {
    try {
      final cParts = current.split('.').map(int.parse).toList();
      final oParts = online.split('.').map(int.parse).toList();
      
      for (int i = 0; i < 3; i++) {
        final c = i < cParts.length ? cParts[i] : 0;
        final o = i < oParts.length ? oParts[i] : 0;
        if (o > c) return true;
        if (o < c) return false;
      }
    } catch (_) {
      // If version format doesn't match, string comparison fallback
      return online.compareTo(current) > 0;
    }
    return false;
  }

  /// Launches the update URL in an external browser
  static Future<void> launchUpdateUrl(String url) async {
    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        debugPrint('Could not launch $url');
        // Fallback or error handling if needed, but rarely fails for http/https
      }
    } catch (e) {
      debugPrint('Error launching URL: $e');
    }
  }
}
