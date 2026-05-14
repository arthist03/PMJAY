import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'streak_service.dart';
import '../utils/app_logger.dart';

class AiLimitStatus {
  final bool allowed;
  final bool aiEnabled;     // ← new: explicit AI access gate
  final int usedToday;
  final int baseLimit;
  final int bonusLimit;
  final int limit;
  final int remaining;
  final int resetCount;
  final String role;
  final String dayKey;

  const AiLimitStatus({
    required this.allowed,
    this.aiEnabled = true,   // default true (existing code safe)
    required this.usedToday,
    required this.baseLimit,
    required this.bonusLimit,
    required this.limit,
    required this.remaining,
    required this.resetCount,
    required this.role,
    this.dayKey = '',
  });

  String get message => 'AI token limit reached today ($usedToday/$limit) for $role account.';
}

class AiUsageTrackerService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static const int _defaultDailyLimit = 10000;
  static const int _proDailyLimit = 50000;
  static const Duration _istOffset = Duration(hours: 5, minutes: 30);

  static DateTime _toIst(DateTime value) {
    if (value.isUtc) return value.add(_istOffset);
    return value.toUtc().add(_istOffset);
  }

  static String getUsageDayKey([DateTime? now]) {
    final ist = _toIst(now ?? DateTime.now());
    final y = ist.year.toString().padLeft(4, '0');
    final m = ist.month.toString().padLeft(2, '0');
    final d = ist.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String getUsageHourKey([DateTime? now]) {
    final ist = _toIst(now ?? DateTime.now());
    return ist.hour.toString().padLeft(2, '0');
  }

  static Future<AiLimitStatus> getLimitStatus() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      return const AiLimitStatus(
        allowed: false,
        aiEnabled: false,
        usedToday: 0,
        baseLimit: _defaultDailyLimit,
        bonusLimit: 0,
        limit: _defaultDailyLimit,
        remaining: 0,
        resetCount: 0,
        role: 'user',
      );
    }

    try {
      final doc = await _firestore.collection('users').doc(currentUser.uid).get();
      final data = doc.data() ?? const <String, dynamic>{};
      return _statusFromUserData(data);
    } catch (e) {
      AppLogger.log('Failed to read AI limit status: $e');
      return const AiLimitStatus(
        allowed: false,
        aiEnabled: false,
        usedToday: 0,
        baseLimit: _defaultDailyLimit,
        bonusLimit: 0,
        limit: _defaultDailyLimit,
        remaining: 0,
        resetCount: 0,
        role: 'user',
      );
    }
  }

  static Stream<AiLimitStatus> watchLimitStatus() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      return Stream.value(
        const AiLimitStatus(
          allowed: false,
          aiEnabled: false,
          usedToday: 0,
          baseLimit: _defaultDailyLimit,
          bonusLimit: 0,
          limit: _defaultDailyLimit,
          remaining: 0,
          resetCount: 0,
          role: 'user',
        ),
      );
    }

    return _firestore
        .collection('users')
        .doc(currentUser.uid)
        .snapshots(includeMetadataChanges: true)
        .map((doc) {
          final data = doc.data() ?? const <String, dynamic>{};
          return _statusFromUserData(data);
        })
        .handleError((error, stack) {
          AppLogger.log('Failed to watch AI limit status: $error');
        });
  }

  static AiLimitStatus _statusFromUserData(Map<String, dynamic> data) {
    final usage = (data['aiUsage'] is Map<String, dynamic>)
        ? data['aiUsage'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final role = (data['role'] ?? 'user').toString();

    // AI access gate — must be explicitly true.
    // New users start with aiEnabled=false; super_admin grants access from admin panel.
    final rawAiEnabled = data['aiEnabled'];
    final aiEnabled = rawAiEnabled == true;
    
    // 1. Determine base limit from subscription plan
    //    Admin override (aiLimit field) takes priority over plan defaults.
    final sub = (data['subscription'] is Map<String, dynamic>)
        ? data['subscription'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final plan = (sub['plan'] ?? 'free').toString();

    // Check if trial is expired — if so, treat user as free-tier
    bool isTrialActive = false;
    if (plan == 'trial') {
      final rawTrialEnd = sub['trialEndDate'];
      if (rawTrialEnd is Timestamp) {
        isTrialActive = DateTime.now().isBefore(rawTrialEnd.toDate());
      }
      final rawEnd = sub['endDate'];
      if (!isTrialActive && rawEnd is Timestamp) {
        isTrialActive = DateTime.now().isBefore(rawEnd.toDate());
      }
    }
    final effectivePlan = (plan == 'trial' && !isTrialActive) ? 'free' : plan;
    final planDefault = (effectivePlan == 'pro' || effectivePlan == 'trial') ? _proDailyLimit : _defaultDailyLimit;

    // If trial has expired, ignore the stale aiLimit=50000 that was written at trial start
    int? adminOverride = _asInt(data['aiLimit']) ?? _asInt(data['baseLimit']);
    if (plan == 'trial' && !isTrialActive && adminOverride == _proDailyLimit) {
      adminOverride = null; // Discard the stale trial limit
    }
    int baseLimit = adminOverride ?? planDefault;
    // Only use the plan default if the admin has not set a valid limit (i.e. field is null/absent). 
    // Do NOT override an explicitly set limit, even if it is low.
    if (baseLimit <= 0) baseLimit = planDefault;
    
    final resetCount = _asInt(usage['resetCount']) ?? _asInt(data['aiResetCount']) ?? 0;
    final dayKey = getUsageDayKey();

    final dailyMap = (usage['daily'] is Map<String, dynamic>)
        ? usage['daily'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final todayNode = (dailyMap[dayKey] is Map<String, dynamic>)
        ? dailyMap[dayKey] as Map<String, dynamic>
        : const <String, dynamic>{};

    int usedToday = _asInt(todayNode['tokens']) ?? 0;
    
    // 2. Bonus Limit from Streak (fallback to manual admin bonus if streak is missing)
    final streak = (data['streak'] is Map<String, dynamic>)
        ? data['streak'] as Map<String, dynamic>
        : const <String, dynamic>{};
    
    int bonusLimit = 0;
    final storedWeekStart = (streak['weekStart'] ?? '') as String;
    // Check if the bonus is still valid for this week
    if (storedWeekStart == StreakService.currentWeekStart()) {
      bonusLimit = _asInt(streak['bonusTokens']) ?? 0;
    }
    
    // Add legacy manual admin bonus if present
    bonusLimit += _asInt(todayNode['bonusRequests']) ?? 0;
    
    // 3. Total Limit = Base + Bonus
    final limit = baseLimit + bonusLimit;
    
    final remaining = (limit - usedToday).clamp(0, 1 << 30);

    // Access is allowed only when aiEnabled AND within quota
    final allowed = aiEnabled && (usedToday < limit);

    return AiLimitStatus(
      allowed: allowed,
      aiEnabled: aiEnabled,
      usedToday: usedToday,
      baseLimit: baseLimit,
      bonusLimit: bonusLimit,
      limit: limit,
      remaining: remaining,
      resetCount: resetCount,
      role: role,
      dayKey: dayKey,
    );
  }

  static int? _asInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;         // Firestore Number field → int directly
    if (value is double) return value.toInt();
    return int.tryParse(value.toString()); // Fallback for string values
  }

  /// Quick one-shot access check — use this before launching AI screens.
  /// Returns true only when the user's Firestore document has `aiEnabled == true`.
  /// New users default to false; super_admin must grant access from admin panel.
  static Future<bool> checkAiAccess() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return false;
    try {
      final doc = await _firestore.collection('users').doc(currentUser.uid).get();
      final data = doc.data();
      if (data == null) return false;
      final raw = data['aiEnabled'];
      // Must be explicitly true — absent or false means blocked
      return raw == true;
    } catch (e) {
      AppLogger.log('checkAiAccess error: $e');
      return false; // fail closed — network errors block AI access
    }
  }



  /// Writes an AI access request to Firestore so it shows in the admin panel.
  /// Uses the user's UID as the document ID to prevent duplicate requests.
  static Future<void> submitAiAccessRequest({
    required String userName,
    required String userEmail,
    required String hospital,
    required String position,
    String? department,
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    try {
      final docRef = _firestore.collection('aiAccessRequests').doc(currentUser.uid);
      await docRef.set({
        'uid': currentUser.uid,
        'userName': userName,
        'userEmail': userEmail,
        'hospital': hospital,
        'position': position,
        if (department != null && department.isNotEmpty) 'department': department,
        'status': 'pending',
        'requestedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      AppLogger.log('AI access request logged for ${currentUser.uid}');
    } catch (e) {
      AppLogger.log('Failed to log AI access request: $e');
    }
  }

  static Future<void> recordSmartSearch({
    required int promptTokens,
    required int completionTokens,
  }) async {
    await _recordUsage(
      promptTokens: promptTokens,
      completionTokens: completionTokens,
      smartSearchRequests: 1,
      ocrRequests: 0,
    );
  }

  static Future<void> recordOcr({
    required int promptTokens,
    required int completionTokens,
  }) async {
    await _recordUsage(
      promptTokens: promptTokens,
      completionTokens: completionTokens,
      smartSearchRequests: 0,
      ocrRequests: 1,
    );
  }

  static Future<void> _recordUsage({
    required int promptTokens,
    required int completionTokens,
    required int smartSearchRequests,
    required int ocrRequests,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        AppLogger.log('AI usage tracking skipped: no authenticated user');
        return;
      }

      final safePrompt = promptTokens < 0 ? 0 : promptTokens;
      final safeCompletion = completionTokens < 0 ? 0 : completionTokens;
      final totalTokens = safePrompt + safeCompletion;

      final dayKey = getUsageDayKey();
      final hourKey = getUsageHourKey();
      final userRef = _firestore.collection('users').doc(currentUser.uid);

      // Use dot-notation string keys for maximum Firestore SDK compatibility.
      final updatePayload = <String, dynamic>{
        // Daily bucket - used for daily limits
        'aiUsage.daily.$dayKey.requests': FieldValue.increment(1),
        'aiUsage.daily.$dayKey.tokens': FieldValue.increment(totalTokens),
        'aiUsage.daily.$dayKey.completionTokens': FieldValue.increment(safeCompletion),
        'aiUsage.daily.$dayKey.smartSearchRequests': FieldValue.increment(smartSearchRequests),
        'aiUsage.daily.$dayKey.ocrRequests': FieldValue.increment(ocrRequests),
        // Hourly bucket
        'aiUsage.hourly.$dayKey.$hourKey.requests': FieldValue.increment(1),
        'aiUsage.hourly.$dayKey.$hourKey.tokens': FieldValue.increment(totalTokens),
        // Totals
        'aiUsage.totalRequests': FieldValue.increment(1),
        'aiUsage.totalTokens': FieldValue.increment(totalTokens),
        'aiUsage.promptTokens': FieldValue.increment(safePrompt),
        'aiUsage.completionTokens': FieldValue.increment(safeCompletion),
        'aiUsage.smartSearchRequests': FieldValue.increment(smartSearchRequests),
        'aiUsage.ocrRequests': FieldValue.increment(ocrRequests),
        'aiUsage.lastUsedAt': FieldValue.serverTimestamp(),
      };

      try {
        await userRef.update(updatePayload);
        AppLogger.log('✅ AI usage recorded for $dayKey: $totalTokens tokens');
      } catch (e) {
        AppLogger.log('⚠️ AI usage update failed (retrying with set): $e');
        // If update fails, the field probably doesn't exist as a Map. Force create it.
        await userRef.set({
          'aiUsage': {
            'totalRequests': 0,
            'totalTokens': 0,
          }
        }, SetOptions(merge: true));
        await userRef.update(updatePayload);
        AppLogger.log('✅ AI usage recorded on retry for $dayKey');
      }
    } catch (e) {
      AppLogger.log('❌ AI usage tracking fatal error: $e');
    }
  }
}
