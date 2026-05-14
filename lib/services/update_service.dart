import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/app_logger.dart';

class UpdateService {
  
  /// Checks for update and returns details if available, else null.
  static Future<Map<String, dynamic>?> checkForUpdate() async {
    // Web doesn't need APK/IPA updates
    if (kIsWeb) return null;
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

      // 3. Check user targeting
      final targetMode = data['target_mode'] as String? ?? 'all';
      if (targetMode == 'selected') {
        final targetUserIds = List<String>.from(data['target_user_ids'] ?? []);
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser == null || !targetUserIds.contains(currentUser.uid)) {
          // This user is not targeted for this update
          return null;
        }
      }

      // 4. Detect platform and get the correct version/URL
      final bool isIOS = defaultTargetPlatform == TargetPlatform.iOS;
      
      String latestVersion;
      String updateUrl;
      String updateText; // fallback text when URL is not available
      bool forceUpdate;
      String releaseNotes;

      if (isIOS) {
        latestVersion = data['ios_version'] as String? ?? '';
        updateUrl = data['ios_url'] as String? ?? '';
        updateText = data['ios_text'] as String? ?? '';
        forceUpdate = data['ios_force_update'] as bool? ?? false;
        releaseNotes = data['ios_release_notes'] as String? ?? 'New version available';
      } else {
        // Android — with backward compat for old field names
        latestVersion = data['android_version'] as String? ?? '';
        updateUrl = data['android_url'] as String? ?? data['apk_url'] as String? ?? '';
        updateText = data['android_text'] as String? ?? '';
        forceUpdate = data['android_force_update'] as bool? ?? data['force_update'] as bool? ?? false;
        releaseNotes = data['android_release_notes'] as String? ?? data['release_notes'] as String? ?? 'New version available';
      }

      // Need either a URL or fallback text to show the update prompt
      if (latestVersion.isEmpty || (updateUrl.isEmpty && updateText.isEmpty)) return null;

      // 5. Compare versions
      if (_isNewerVersion(currentVersion, latestVersion)) {
        AppLogger.log('Update available: $currentVersion -> $latestVersion (${isIOS ? "iOS" : "Android"})');
        return {
          'latestVersion': latestVersion,
          'forceUpdate': forceUpdate,
          'apkUrl': updateUrl,
          'updateText': updateText,
          'releaseNotes': releaseNotes,
        };
      }
    } catch (e, stack) {
      AppLogger.log('Error checking for update: $e\n$stack');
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
        AppLogger.log('Could not launch $url');
      }
    } catch (e) {
      AppLogger.log('Error launching URL: $e');
    }
  }
}
