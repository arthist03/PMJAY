import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

class AiLimitStatus {
  final bool allowed;
  final int usedToday;
  final int baseLimit;
  final int bonusLimit;
  final int limit;
  final int remaining;
  final int resetCount;
  final String role;

  const AiLimitStatus({
    required this.allowed,
    required this.usedToday,
    required this.baseLimit,
    required this.bonusLimit,
    required this.limit,
    required this.remaining,
    required this.resetCount,
    required this.role,
  });

  String get message => 'AI usage limit reached today ($usedToday/$limit) for $role account.';
}

class AiUsageTrackerService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static const int _defaultDailyLimit = 100;
  static const Duration _istOffset = Duration(hours: 5, minutes: 30);

  static DateTime _toIst(DateTime value) {
    if (value.isUtc) return value.add(_istOffset);
    return value.toUtc().add(_istOffset);
  }

  static String getUsageDayKey([DateTime? now]) {
    return DateFormat('yyyy-MM-dd').format(_toIst(now ?? DateTime.now()));
  }

  static String getUsageHourKey([DateTime? now]) {
    return DateFormat('HH').format(_toIst(now ?? DateTime.now()));
  }

  static Future<AiLimitStatus> getLimitStatus() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      return const AiLimitStatus(
        allowed: false,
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
      final usage = (data['aiUsage'] is Map<String, dynamic>) ? data['aiUsage'] as Map<String, dynamic> : const <String, dynamic>{};

      final role = (data['role'] ?? 'user').toString();
      final baseLimit = _defaultDailyLimit;
      final resetCount = _asInt(usage['resetCount']) ?? _asInt(data['aiResetCount']) ?? 0;

      final dayKey = getUsageDayKey();
      final dailyMap = (usage['daily'] is Map<String, dynamic>) ? usage['daily'] as Map<String, dynamic> : const <String, dynamic>{};
      final todayNode = (dailyMap[dayKey] is Map<String, dynamic>) ? dailyMap[dayKey] as Map<String, dynamic> : const <String, dynamic>{};
      int usedToday = _asInt(todayNode['requests']) ?? 0;
      final bonusLimit = _asInt(todayNode['bonusRequests']) ?? 0;

      // Backward-compatible fallback for users who have total counters but no daily buckets yet.
      if (usedToday == 0) {
        final totalRequests =
            _asInt(usage['totalRequests']) ??
            _asInt(data['aiRequestCount']) ??
            _asInt(data['smartSearchCount']) ??
            _asInt(data['aiSmartSearchCount']) ??
            _asInt(data['aiOcrCount']) ??
            0;
        final lastUsedAt = _asDate(usage['lastUsedAt']) ?? _asDate(data['aiLastUsedAt']);
        if (totalRequests > 0 && lastUsedAt != null && getUsageDayKey(lastUsedAt) == dayKey) {
          usedToday = totalRequests;
        }
      }
      final limit = baseLimit + bonusLimit;
      final remaining = (limit - usedToday).clamp(0, 1 << 30);

      return AiLimitStatus(
        allowed: usedToday < limit,
        usedToday: usedToday,
        baseLimit: baseLimit,
        bonusLimit: bonusLimit,
        limit: limit,
        remaining: remaining,
        resetCount: resetCount,
        role: role,
      );
    } catch (e) {
      debugPrint('Failed to read AI limit status: $e');
      return const AiLimitStatus(
        allowed: true,
        usedToday: 0,
        baseLimit: _defaultDailyLimit,
        bonusLimit: 0,
        limit: _defaultDailyLimit,
        remaining: _defaultDailyLimit,
        resetCount: 0,
        role: 'user',
      );
    }
  }

  static int? _asInt(dynamic value) {
    final parsed = int.tryParse((value ?? '').toString());
    return parsed;
  }

  static DateTime? _asDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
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
      if (currentUser == null) return;

      final safePrompt = promptTokens < 0 ? 0 : promptTokens;
      final safeCompletion = completionTokens < 0 ? 0 : completionTokens;
      final totalTokens = safePrompt + safeCompletion;

      final updatePayload = <String, dynamic>{
        'aiUsage.totalRequests': FieldValue.increment(1),
        'aiUsage.totalTokens': FieldValue.increment(totalTokens),
        'aiUsage.promptTokens': FieldValue.increment(safePrompt),
        'aiUsage.completionTokens': FieldValue.increment(safeCompletion),
        'aiUsage.smartSearchRequests': FieldValue.increment(smartSearchRequests),
        'aiUsage.ocrRequests': FieldValue.increment(ocrRequests),
        'aiUsage.lastUsedAt': FieldValue.serverTimestamp(),
        // Flat mirrors for backward compatibility with admin dashboards.
        'aiRequestCount': FieldValue.increment(1),
        'aiTokensTotal': FieldValue.increment(totalTokens),
        'aiPromptTokens': FieldValue.increment(safePrompt),
        'aiCompletionTokens': FieldValue.increment(safeCompletion),
        'aiSmartSearchCount': FieldValue.increment(smartSearchRequests),
        'aiOcrCount': FieldValue.increment(ocrRequests),
        'aiLastUsedAt': FieldValue.serverTimestamp(),
      };

      final dayKey = getUsageDayKey();
      final hourKey = getUsageHourKey();
      updatePayload['aiUsage.daily.$dayKey.requests'] = FieldValue.increment(1);
      updatePayload['aiUsage.daily.$dayKey.tokens'] = FieldValue.increment(totalTokens);
      updatePayload['aiUsage.daily.$dayKey.completionTokens'] = FieldValue.increment(safeCompletion);
      updatePayload['aiUsage.daily.$dayKey.smartSearchRequests'] = FieldValue.increment(smartSearchRequests);
      updatePayload['aiUsage.daily.$dayKey.ocrRequests'] = FieldValue.increment(ocrRequests);
      updatePayload['aiUsage.hourly.$dayKey.$hourKey.requests'] = FieldValue.increment(1);
      updatePayload['aiUsage.hourly.$dayKey.$hourKey.tokens'] = FieldValue.increment(totalTokens);

      await _firestore.collection('users').doc(currentUser.uid).set(updatePayload, SetOptions(merge: true));
    } catch (e) {
      debugPrint('AI usage tracking failed: $e');
    }
  }
}
