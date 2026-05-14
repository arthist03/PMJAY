import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import '../utils/app_logger.dart';

/// Lightweight, fire-and-forget analytics service.
/// Writes to Firestore `app_events` collection for admin funnel analysis.
class FunnelAnalyticsService with WidgetsBindingObserver {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static CollectionReference get _events => _firestore.collection('app_events');

  // Singleton pattern for lifecycle observer
  static final FunnelAnalyticsService _instance = FunnelAnalyticsService._internal();
  DateTime? _sessionStartTime;

  FunnelAnalyticsService._internal() {
    WidgetsBinding.instance.addObserver(this);
  }

  /// Initialize the observer (call once on app start)
  static void initialize() {
    _instance;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // App came to foreground
      _sessionStartTime = DateTime.now();
      _track('session_start', 'app_lifecycle');
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      // App went to background or is closing
      if (_sessionStartTime != null) {
        final duration = DateTime.now().difference(_sessionStartTime!).inSeconds;
        _track('session_end', 'app_lifecycle', {'duration_seconds': duration});
        _sessionStartTime = null;
      }
    }
  }

  // ──────────────────────────────────────────────
  //  Core write – fire-and-forget
  // ──────────────────────────────────────────────

  static void _track(String event, String screen, [Map<String, dynamic>? metadata]) {
    final user = _auth.currentUser;
    if (user == null) return;

    final doc = <String, dynamic>{
      'userId': user.uid,
      'event': event,
      'screen': screen,
      'timestamp': FieldValue.serverTimestamp(),
      if (metadata != null && metadata.isNotEmpty) 'metadata': metadata,
    };

    _events.add(doc).catchError((e) {
      AppLogger.log('⚡ Funnel event write failed: $e');
    });
  }

  // ──────────────────────────────────────────────
  //  Screen views
  // ──────────────────────────────────────────────

  static void trackScreenView(String screen) {
    _track('screen_view', screen);
  }

  // ──────────────────────────────────────────────
  //  Search
  // ──────────────────────────────────────────────

  static void trackSearch(String query, {String mode = 'normal'}) {
    _track('search', 'home', {
      'query': query,
      'searchMode': mode,
    });
  }

  // ──────────────────────────────────────────────
  //  Package views
  // ──────────────────────────────────────────────

  static void trackPackageView(String code, String name) {
    _track('package_view', 'detail', {
      'packageCode': code,
      'packageName': name,
    });
  }

  // ──────────────────────────────────────────────
  //  Smart search flow
  // ──────────────────────────────────────────────

  static void trackSmartSearchStart(String query) {
    _track('smart_search_start', 'interactive_search', {
      'query': query,
    });
  }

  static void trackSmartSearchStep({
    required int stepNumber,
    required String stepName,
    required String action, // 'select' | 'skip' | 'manual'
    String? optionId,
    String? optionLabel,
  }) {
    _track('smart_search_step', 'interactive_search', {
      'stepNumber': stepNumber,
      'stepName': stepName,
      'action': action,
      if (optionId != null) 'optionId': optionId,
      if (optionLabel != null) 'optionLabel': optionLabel,
    });
  }

  static void trackSmartSearchComplete(String query) {
    _track('smart_search_complete', 'interactive_search', {
      'query': query,
    });
  }

  static void trackSmartSearchAbandon(String query, {int? lastStep, String? lastStepName}) {
    _track('smart_search_abandon', 'interactive_search', {
      'query': query,
      if (lastStep != null) 'lastStep': lastStep,
      if (lastStepName != null) 'lastStepName': lastStepName,
    });
  }

  static void trackUseSelection(int packageCount) {
    _track('use_selection', 'interactive_search', {
      'packageCount': packageCount,
    });
  }

  // ──────────────────────────────────────────────
  //  Cart
  // ──────────────────────────────────────────────

  static void trackCartAdd(String packageCode) {
    _track('cart_add', 'cart', {'packageCode': packageCode});
  }

  static void trackCartRemove(String packageCode) {
    _track('cart_remove', 'cart', {'packageCode': packageCode});
  }

  static void trackCartClear() {
    _track('cart_clear', 'cart');
  }

  // ──────────────────────────────────────────────
  //  OCR
  // ──────────────────────────────────────────────

  static void trackOcrScan() {
    _track('ocr_scan', 'ocr');
  }

  static void trackOcrResult({int matchCount = 0}) {
    _track('ocr_result', 'ocr', {'matchCount': matchCount});
  }

  // ──────────────────────────────────────────────
  //  Auth
  // ──────────────────────────────────────────────

  static void trackLogin() {
    _track('login', 'auth');
  }

  static void trackSignup() {
    _track('signup', 'auth');
  }

  // ──────────────────────────────────────────────
  //  Feedback
  // ──────────────────────────────────────────────

  static void trackFeedbackSubmit() {
    _track('feedback_submit', 'feedback');
  }
}
