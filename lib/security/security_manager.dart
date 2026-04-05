import 'package:flutter/foundation.dart';
import 'package:freerasp/freerasp.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'dart:io';

class SecurityManager {
  static String? threatCause;

  static Future<void> initialize() async {
    // 1. Firebase App Check
    try {
      await FirebaseAppCheck.instance.activate(
        androidProvider: kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
        appleProvider: kDebugMode ? AppleProvider.debug : AppleProvider.appAttest,
      );
      debugPrint('AppCheck activated.');
    } catch (e) {
      debugPrint('AppCheck initialization failed: $e');
    }

    // 3. FreeRASP Initialization
    // Note: To configure properly for Release, replace signingCertHashes and teamId.
    final config = TalsecConfig(
      androidConfig: AndroidConfig(
        packageName: 'in.medi.packages',
        signingCertHashes: ['AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA='],
      ),
      iosConfig: IOSConfig(
        bundleIds: ['in.medi.packages'],
        teamId: 'TEAM_ID_PLACEHOLDER',
      ),
      watcherMail: 'security@medipackages.in',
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
