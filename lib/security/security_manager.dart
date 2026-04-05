import 'package:flutter/foundation.dart';
import 'package:freerasp/freerasp.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class SecurityManager {
  static String? threatCause;

  /// Initializes all security layers.
  /// Per-user bypass is handled at the UI level via `isSecurityExempt`
  /// on each user's Firestore document — NOT here.
  static Future<void> initialize() async {
    // 1. Firebase App Check — always activate
    try {
      await FirebaseAppCheck.instance.activate(
        androidProvider: kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
        appleProvider: kDebugMode ? AppleProvider.debug : AppleProvider.appAttest,
      );
      debugPrint('AppCheck activated.');
    } catch (e) {
      debugPrint('AppCheck initialization failed: $e');
    }

    // 2. FreeRASP — all secrets loaded from .env (never hardcoded)
    final uploadHash = dotenv.env['TALSEC_UPLOAD_HASH'] ?? '';
    final playHash = dotenv.env['TALSEC_PLAY_HASH'] ?? '';
    final watcherEmail = dotenv.env['TALSEC_WATCHER_EMAIL'] ?? '';
    final appleTeamId = dotenv.env['APPLE_TEAM_ID'] ?? '';

    final signingHashes = <String>[
      if (uploadHash.isNotEmpty) uploadHash,
      if (playHash.isNotEmpty) playHash,
    ];

    if (signingHashes.isEmpty || watcherEmail.isEmpty) {
      debugPrint('⚠️ Talsec keys missing in .env — skipping Talsec init.');
      return;
    }

    final config = TalsecConfig(
      androidConfig: AndroidConfig(
        packageName: 'in.medi.packages',
        signingCertHashes: signingHashes,
      ),
      iosConfig: IOSConfig(
        bundleIds: ['in.medi.packages'],
        teamId: appleTeamId,
      ),
      watcherMail: watcherEmail,
      isProd: !kDebugMode,
    );

    final callback = ThreatCallback(
      onAppIntegrity: () => _handleThreat('App Integrity Compromised'),
      onObfuscationIssues: () => _handleThreat('Obfuscation Failed'),
      onDebug: () => _handleThreat('Debugging / Developer Mode Detected'),
      onDeviceBinding: () => _handleThreat('Device Binding Failed'),
      onDeviceID: () => _handleThreat('Device ID Tampering Detected'),
      onHooks: () => _handleThreat('Hooking Framework Detected'),
      onPrivilegedAccess: () => _handleThreat('Root / Jailbreak Detected'),
      onSecureHardwareNotAvailable: () => _handleThreat('Secure Hardware Not Available'),
      onSimulator: () => _handleThreat('Emulator / Simulator Detected'),
      onUnofficialStore: () => _handleThreat('Unofficial Installation / Sideloading Detected'),
    );

    Talsec.instance.attachListener(callback);
    try {
      await Talsec.instance.start(config);
      debugPrint('Talsec initialized.');
    } catch (e) {
      debugPrint('Talsec initialization error: $e');
    }
  }

  static void _handleThreat(String issue) {
    debugPrint('🚨 SECURITY THREAT DETECTED: $issue');
    if (threatCause == null) {
      threatCause = issue;
    }
  }
}
