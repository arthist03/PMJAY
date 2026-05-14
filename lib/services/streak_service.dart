import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../utils/app_logger.dart';

/// Manages the daily streak gamification system.
///
/// Streak Logic:
/// - Week starts Sunday 12:00 AM IST
/// - User must open app in foreground on 3 consecutive days to earn 5,000 bonus tokens
/// - Max 2 claims per week (max 10,000 bonus tokens)
/// - Bonus tokens expire every Sunday (weekly reset)
/// - Bonus tokens are consumed ONLY after base tokens are exhausted
class StreakService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  
  static const int _bonusPerStreak = 5000;
  static const int _streakRequired = 3;
  static const int _maxClaimsPerWeek = 2;
  static const Duration _istOffset = Duration(hours: 5, minutes: 30);

  /// Convert a DateTime to IST.
  static DateTime toIst(DateTime value) {
    if (value.isUtc) return value.add(_istOffset);
    return value.toUtc().add(_istOffset);
  }

  /// Get today's date key in IST (yyyy-MM-dd).
  static String todayKey([DateTime? now]) {
    final ist = toIst(now ?? DateTime.now());
    return '${ist.year.toString().padLeft(4, '0')}-${ist.month.toString().padLeft(2, '0')}-${ist.day.toString().padLeft(2, '0')}';
  }

  /// Get the most recent Sunday at 00:00 IST as a date key.
  static String currentWeekStart([DateTime? now]) {
    final ist = toIst(now ?? DateTime.now());
    // DateTime.sunday == 7 in Dart
    final daysSinceSunday = ist.weekday % 7; // Sunday=0, Mon=1, ..., Sat=6
    final sunday = DateTime(ist.year, ist.month, ist.day).subtract(Duration(days: daysSinceSunday));
    return '${sunday.year.toString().padLeft(4, '0')}-${sunday.month.toString().padLeft(2, '0')}-${sunday.day.toString().padLeft(2, '0')}';
  }

  /// Called when app comes to foreground. Marks today as active.
  /// Does NOT count if app is in background.
  static Future<void> trackActiveDay() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    try {
      final todayStr = todayKey();
      final weekStart = currentWeekStart();
      final userRef = _firestore.collection('users').doc(currentUser.uid);
      final doc = await userRef.get();
      final data = doc.data() ?? <String, dynamic>{};
      final streak = _safeMap(data['streak']);

      // Check if weekly reset is needed
      final storedWeekStart = (streak['weekStart'] ?? '') as String;
      final needsWeeklyReset = storedWeekStart != weekStart;

      // Check if already tracked today
      final dailyActive = _safeMap(streak['dailyActiveMinutes']);
      final alreadyTrackedToday = dailyActive.containsKey(todayStr);

      if (alreadyTrackedToday && !needsWeeklyReset) {
        AppLogger.log('🔥 Streak: Already tracked today ($todayStr)');
        return;
      }

      final updates = <String, dynamic>{};

      if (needsWeeklyReset) {
        // New week — reset bonus and claims
        updates['streak.weekStart'] = weekStart;
        updates['streak.claimsThisWeek'] = 0;
        updates['streak.bonusTokens'] = 0;
        updates['streak.dailyActiveMinutes'] = {todayStr: 1};
        // Keep streak count if consecutive, otherwise reset
        final lastActive = (streak['lastActiveDate'] ?? '') as String;
        if (_isYesterday(lastActive, todayStr)) {
          updates['streak.currentStreak'] = ((streak['currentStreak'] ?? 0) as num).toInt() + 1;
        } else if (lastActive != todayStr) {
          updates['streak.currentStreak'] = 1;
        }
        updates['streak.lastActiveDate'] = todayStr;
        AppLogger.log('🔥 Streak: Weekly reset. New week: $weekStart');
      } else if (!alreadyTrackedToday) {
        // Same week, new day
        updates['streak.dailyActiveMinutes.$todayStr'] = 1;
        final lastActive = (streak['lastActiveDate'] ?? '') as String;
        if (_isYesterday(lastActive, todayStr)) {
          updates['streak.currentStreak'] = ((streak['currentStreak'] ?? 0) as num).toInt() + 1;
        } else if (lastActive != todayStr) {
          updates['streak.currentStreak'] = 1;
        }
        updates['streak.lastActiveDate'] = todayStr;
      }

      if (updates.isNotEmpty) {
        // Also update the root-level lastActiveAt for admin dashboard "Active Today"
        updates['lastActiveAt'] = FieldValue.serverTimestamp();
        
        // Use update for dot-notation paths
        await userRef.update(updates);
        AppLogger.log('🔥 Streak: Tracked active day $todayStr');
      }

      // Check if streak reward should be claimed
      await _checkAndClaimStreak(currentUser.uid);
    } catch (e) {
      AppLogger.log('❌ Streak tracking error: $e');
    }
  }

  /// Check if a streak of 3 has been reached and auto-claim bonus.
  /// Only Pro/Trial users earn bonus tokens — free users see streak
  /// progress but do not receive token rewards.
  static Future<void> _checkAndClaimStreak(String uid) async {
    try {
      final userRef = _firestore.collection('users').doc(uid);
      final doc = await userRef.get();
      final data = doc.data() ?? <String, dynamic>{};
      final streak = _safeMap(data['streak']);

      final currentStreak = ((streak['currentStreak'] ?? 0) as num).toInt();
      final claimsThisWeek = ((streak['claimsThisWeek'] ?? 0) as num).toInt();
      final bonusTokens = ((streak['bonusTokens'] ?? 0) as num).toInt();

      // Check subscription plan — only Pro/Trial (active) users earn bonus tokens
      final sub = _safeMap(data['subscription']);
      final plan = (sub['plan'] ?? 'free').toString();
      
      // Check if trial is actually still active
      bool isTrialActive = false;
      if (plan == 'trial') {
        final rawTrialEnd = sub['trialEndDate'];
        if (rawTrialEnd is Timestamp) {
          isTrialActive = DateTime.now().isBefore(rawTrialEnd.toDate());
        }
      }
      final isPro = plan == 'pro' || (plan == 'trial' && isTrialActive);

      if (currentStreak >= _streakRequired && claimsThisWeek < _maxClaimsPerWeek) {
        if (isPro) {
          // Pro user — award bonus tokens
          await userRef.update({
            'streak.bonusTokens': bonusTokens + _bonusPerStreak,
            'streak.claimsThisWeek': claimsThisWeek + 1,
            'streak.currentStreak': 0, // Reset streak after claim
            'streak.lastClaimDate': todayKey(),
          });
          AppLogger.log('🎉 Streak reward claimed! +$_bonusPerStreak bonus tokens (claim ${claimsThisWeek + 1}/$_maxClaimsPerWeek)');
        } else {
          // Free user — reset streak but do NOT award tokens
          await userRef.update({
            'streak.currentStreak': 0,
            'streak.lastClaimDate': todayKey(),
          });
          AppLogger.log('🔒 Streak reached but user is on Free plan — no bonus tokens awarded');
        }
      }
    } catch (e) {
      AppLogger.log('❌ Streak claim check error: $e');
    }
  }

  /// Get the current streak status for UI display.
  static Future<StreakStatus> getStreakStatus() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      return const StreakStatus(
        currentStreak: 0,
        claimsThisWeek: 0,
        bonusTokens: 0,
        maxClaimsPerWeek: _maxClaimsPerWeek,
        streakRequired: _streakRequired,
        bonusPerStreak: _bonusPerStreak,
        activeDaysThisWeek: [],
        weekExpired: false,
      );
    }

    try {
      final doc = await _firestore.collection('users').doc(currentUser.uid).get();
      final data = doc.data() ?? <String, dynamic>{};
      final streak = _safeMap(data['streak']);

      final weekStart = currentWeekStart();
      final storedWeekStart = (streak['weekStart'] ?? '') as String;
      final weekExpired = storedWeekStart != weekStart;

      final dailyActive = _safeMap(streak['dailyActiveMinutes']);
      final activeDays = dailyActive.keys.toList()..sort();

      return StreakStatus(
        currentStreak: weekExpired ? 0 : ((streak['currentStreak'] ?? 0) as num).toInt(),
        claimsThisWeek: weekExpired ? 0 : ((streak['claimsThisWeek'] ?? 0) as num).toInt(),
        bonusTokens: weekExpired ? 0 : ((streak['bonusTokens'] ?? 0) as num).toInt(),
        maxClaimsPerWeek: _maxClaimsPerWeek,
        streakRequired: _streakRequired,
        bonusPerStreak: _bonusPerStreak,
        activeDaysThisWeek: weekExpired ? [] : activeDays,
        weekExpired: weekExpired,
      );
    } catch (e) {
      AppLogger.log('❌ getStreakStatus error: $e');
      return const StreakStatus(
        currentStreak: 0,
        claimsThisWeek: 0,
        bonusTokens: 0,
        maxClaimsPerWeek: _maxClaimsPerWeek,
        streakRequired: _streakRequired,
        bonusPerStreak: _bonusPerStreak,
        activeDaysThisWeek: [],
        weekExpired: false,
      );
    }
  }

  /// Stream the streak status for real-time UI updates.
  static Stream<StreakStatus> watchStreakStatus() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      return Stream.value(const StreakStatus(
        currentStreak: 0, claimsThisWeek: 0, bonusTokens: 0,
        maxClaimsPerWeek: _maxClaimsPerWeek, streakRequired: _streakRequired,
        bonusPerStreak: _bonusPerStreak, activeDaysThisWeek: [], weekExpired: false,
      ));
    }

    return _firestore
        .collection('users')
        .doc(currentUser.uid)
        .snapshots()
        .map((doc) {
          final data = doc.data() ?? <String, dynamic>{};
          final streak = _safeMap(data['streak']);
          final weekStart = currentWeekStart();
          final storedWeekStart = (streak['weekStart'] ?? '') as String;
          final weekExpired = storedWeekStart != weekStart;
          final dailyActive = _safeMap(streak['dailyActiveMinutes']);
          final activeDays = dailyActive.keys.toList()..sort();

          return StreakStatus(
            currentStreak: weekExpired ? 0 : ((streak['currentStreak'] ?? 0) as num).toInt(),
            claimsThisWeek: weekExpired ? 0 : ((streak['claimsThisWeek'] ?? 0) as num).toInt(),
            bonusTokens: weekExpired ? 0 : ((streak['bonusTokens'] ?? 0) as num).toInt(),
            maxClaimsPerWeek: _maxClaimsPerWeek,
            streakRequired: _streakRequired,
            bonusPerStreak: _bonusPerStreak,
            activeDaysThisWeek: weekExpired ? [] : activeDays,
            weekExpired: weekExpired,
          );
        })
        .handleError((error) {
          AppLogger.log('❌ watchStreakStatus error: $error');
        });
  }

  /// Check if dateA is the day before dateB (both yyyy-MM-dd strings).
  static bool _isYesterday(String dateA, String dateB) {
    if (dateA.isEmpty || dateB.isEmpty) return false;
    try {
      final a = DateTime.parse(dateA);
      final b = DateTime.parse(dateB);
      final diff = b.difference(a).inDays;
      return diff == 1;
    } catch (_) {
      return false;
    }
  }

  /// Safely convert a dynamic to Map<String, dynamic>.
  static Map<String, dynamic> _safeMap(dynamic raw) {
    if (raw == null) return {};
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return raw.map((k, v) => MapEntry(k.toString(), v));
    return {};
  }
}

/// Immutable data class representing streak status for UI.
class StreakStatus {
  final int currentStreak;
  final int claimsThisWeek;
  final int bonusTokens;
  final int maxClaimsPerWeek;
  final int streakRequired;
  final int bonusPerStreak;
  final List<String> activeDaysThisWeek;
  final bool weekExpired;

  const StreakStatus({
    required this.currentStreak,
    required this.claimsThisWeek,
    required this.bonusTokens,
    required this.maxClaimsPerWeek,
    required this.streakRequired,
    required this.bonusPerStreak,
    required this.activeDaysThisWeek,
    required this.weekExpired,
  });

  int get maxWeeklyBonus => maxClaimsPerWeek * bonusPerStreak;
  bool get canClaimMore => claimsThisWeek < maxClaimsPerWeek;
  double get streakProgress => currentStreak / streakRequired;
  int get daysUntilReward => (streakRequired - currentStreak).clamp(0, streakRequired);
}
