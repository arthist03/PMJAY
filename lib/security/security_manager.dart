import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:freerasp/freerasp.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../utils/app_logger.dart';

class SecurityManager {
  static final ValueNotifier<String?> threatCauseNotifier = ValueNotifier<String?>(null);
  
  static String? get threatCause => threatCauseNotifier.value;
  
  static bool _isPlayStoreInstall = true; // Default to safe (Play Store)
  static const platform = MethodChannel('in.medi.packages/security');

  /// Known legitimate installer package names (Google Play, Samsung, etc.)
  static const _trustedInstallers = {
    'com.android.vending',           // Google Play Store
    'com.google.android.gms',        // Google Play Services
    'com.android.packageinstaller',   // System installer (OTA updates)
    'com.google.android.packageinstaller', // Google system installer
    'com.samsung.android.vending',    // Samsung Galaxy Store
  };

  /// Checks if the app is installed from a trusted store (not sideloaded)
  static Future<bool> _isInstalledFromPlayStore() async {
    try {
      final installerPackage = await platform.invokeMethod<String>('getInstallerPackage');
      AppLogger.log('📦 Installer Package: $installerPackage');

      if (installerPackage == null || installerPackage == 'unknown') {
        // Can't determine installer — default to SAFE to prevent
        // false positives on devices where the API doesn't work
        AppLogger.log('⚠️ Could not determine installer — defaulting to safe');
        return true;
      }

      return _trustedInstallers.contains(installerPackage);
    } catch (e) {
      AppLogger.log('⚠️ Could not verify installer: $e');
      return true; // Default to safe if can't verify
    }
  }

  /// Initializes all security layers.
  /// Per-user bypass is handled at the UI level via `isSecurityExempt`
  /// on each user's Firestore document — NOT here.
  static Future<void> initialize() async {
    // Web: skip all native security — freeRASP, MethodChannel, Play Integrity don't exist
    if (kIsWeb) {
      AppLogger.log('🌐 Web platform — skipping native security initialization.');
      return;
    }

    // 1. Check if app is from Play Store (Android only)
    if (!kDebugMode) {
      _isPlayStoreInstall = await _isInstalledFromPlayStore();
      AppLogger.log('🏪 Play Store install: $_isPlayStoreInstall');
      // Block if Android and not installed from trusted store
      if (defaultTargetPlatform == TargetPlatform.android && !_isPlayStoreInstall) {
        _handleThreat('Unofficial store / Sideloaded APK');
      }
    }

    // 2. Firebase App Check — always activate
    try {
      await FirebaseAppCheck.instance.activate(
        androidProvider: kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
        appleProvider: kDebugMode ? AppleProvider.debug : AppleProvider.appAttest,
      );
      AppLogger.log('✅ AppCheck activated.');
    } catch (e) {
      AppLogger.log('AppCheck initialization failed: $e');
    }

    // 3. FreeRASP — all secrets loaded from .env (never hardcoded)
    final uploadHash = dotenv.env['TALSEC_UPLOAD_HASH'] ?? '';
    final playHash = dotenv.env['TALSEC_PLAY_HASH'] ?? '';
    final watcherEmail = dotenv.env['TALSEC_WATCHER_EMAIL'] ?? '';
    final appleTeamId = dotenv.env['APPLE_TEAM_ID'] ?? '';

    final signingHashes = <String>[
      if (uploadHash.isNotEmpty) uploadHash,
      if (playHash.isNotEmpty) playHash,
    ];

    if (signingHashes.isEmpty || watcherEmail.isEmpty) {
      AppLogger.log('⚠️ Talsec keys missing in .env — skipping Talsec init.');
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
      onAppIntegrity: () => _logThreat('App Integrity flag (logged only)'),
      onUnofficialStore: () {
        if (defaultTargetPlatform == TargetPlatform.android) {
          _handleThreat('Unofficial store detected (Sideloaded APK)');
        } else {
          _logThreat('Unofficial store detected (logged only)');
        }
      },
      onHooks: () => _logThreat('Hooking Framework Detected (logged only)'),
      onDebug: () => _logThreat('Debug mode detected (logged only)'),
      onSimulator: () {
        if (defaultTargetPlatform == TargetPlatform.android) {
          _handleThreat('Emulator / Simulator detected');
        } else {
          _logThreat('Emulator detected (logged only)');
        }
      },
      onObfuscationIssues: () => _logThreat('Obfuscation issues detected (logged only)'),
      onSecureHardwareNotAvailable: () => _logThreat('Secure hardware not available (logged only)'),
      onDeviceBinding: () => _logThreat('Device binding changed (logged only)'),
      onDeviceID: () => _logThreat('Device ID mismatch (logged only)'),
      onPrivilegedAccess: () {
        if (defaultTargetPlatform == TargetPlatform.android) {
          _handleThreat('Root / Custom ROM / Jailbreak detected');
        } else {
          _logThreat('Root / Custom ROM detected (logged only)');
        }
      },
    );

    Talsec.instance.attachListener(callback);
    try {
      await Talsec.instance.start(config);
      AppLogger.log('✅ Talsec initialized.');
    } catch (e) {
      AppLogger.log('Talsec initialization error: $e');
    }
  }

  /// Blocks the user — sets threatCause which triggers the red security screen.
  static void _handleThreat(String issue) {
    AppLogger.log('🚨 SECURITY THREAT DETECTED (BLOCKING): $issue');
    if (threatCauseNotifier.value == null) {
      threatCauseNotifier.value = issue;
    }
  }

  /// Logs the threat for telemetry but does NOT block the user.
  static void _logThreat(String issue) {
    AppLogger.log('⚠️ SECURITY WARNING (non-blocking): $issue');
  }
}
