import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../utils/app_logger.dart';

/// Subscription status data class — immutable snapshot of user's plan.
class SubscriptionStatus {
  final String plan;       // "free", "pro", "trial"
  final String status;     // "none", "active", "trialing", "expired", "cancelled"
  final DateTime? endDate;
  final DateTime? trialEndDate;
  final String? grantedBy; // "payment", "admin", "trial"

  const SubscriptionStatus({
    this.plan = 'free',
    this.status = 'none',
    this.endDate,
    this.trialEndDate,
    this.grantedBy,
  });

  /// User has Pro or Trial plan
  bool get isPro => plan == 'pro' || (plan == 'trial' && !isTrialExpired);

  /// User is currently in trial period
  bool get isTrialing => status == 'trialing' && !isTrialExpired;

  /// Trial has expired
  bool get isTrialExpired {
    if (plan != 'trial' || trialEndDate == null) return false;
    return DateTime.now().isAfter(trialEndDate!);
  }

  /// Subscription is expired
  bool get isExpired => status == 'expired' || (endDate != null && DateTime.now().isAfter(endDate!));

  /// Daily token limit based on plan
  int get dailyTokenLimit => isPro ? 50000 : 10000;

  /// Can use OCR Scanner (Pro-only)
  bool get canUseOcr => isPro;

  /// Can earn streak bonus tokens (Pro-only)
  bool get canEarnStreakBonus => isPro;

  /// Can export cart as PDF (Pro-only)
  bool get canExportPdf => isPro;

  /// Human-readable plan name
  String get planDisplayName {
    if (plan == 'pro') return 'Pro';
    if (plan == 'trial') return isTrialExpired ? 'Free' : 'Trial';
    return 'Free';
  }

  static const SubscriptionStatus free = SubscriptionStatus();
}

/// Service to read and watch subscription status from Firestore.
///
/// This service is READ-ONLY from the app side.
/// All purchases happen on medipackages.app — the Razorpay webhook
/// writes subscription data to Firestore, and this service reads it
/// in real-time via Firestore snapshot listeners.
class SubscriptionService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Real-time Firestore listener — app UI reacts instantly when plan changes.
  /// This is the primary mechanism for unlocking Pro features.
  static Stream<SubscriptionStatus> watchSubscription() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      return Stream.value(SubscriptionStatus.free);
    }

    return _firestore
        .collection('users')
        .doc(currentUser.uid)
        .snapshots(includeMetadataChanges: false)
        .map((doc) {
          final data = doc.data();
          if (data == null) return SubscriptionStatus.free;
          return _parseSubscription(data);
        })
        .handleError((error) {
          AppLogger.log('❌ SubscriptionService.watchSubscription error: $error');
        });
  }

  /// One-shot check — for gate checks before launching features.
  static Future<SubscriptionStatus> getSubscriptionStatus() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return SubscriptionStatus.free;

    try {
      final doc = await _firestore.collection('users').doc(currentUser.uid).get();
      final data = doc.data();
      if (data == null) return SubscriptionStatus.free;
      return _parseSubscription(data);
    } catch (e) {
      AppLogger.log('❌ SubscriptionService.getSubscriptionStatus error: $e');
      return SubscriptionStatus.free;
    }
  }

  /// Check if 2-day trial is available (user has never had a subscription before).
  static Future<bool> isTrialAvailable() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return false;

    try {
      final doc = await _firestore.collection('users').doc(currentUser.uid).get();
      final data = doc.data();
      if (data == null) return true; // New user — trial available

      final sub = data['subscription'];
      if (sub == null) return true; // No subscription history — trial available

      if (sub is Map<String, dynamic>) {
        // If they've ever had any plan, trial is NOT available
        final plan = sub['plan'] ?? 'free';
        final grantedBy = sub['grantedBy'];
        return plan == 'free' && grantedBy == null;
      }

      return true;
    } catch (e) {
      AppLogger.log('❌ SubscriptionService.isTrialAvailable error: $e');
      return false;
    }
  }

  /// Start 2-day free trial.
  /// Sets plan to "trial" with a 48-hour expiry.
  static Future<bool> startTrial() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return false;

    // Double-check trial eligibility
    final available = await isTrialAvailable();
    if (!available) return false;

    try {
      final now = DateTime.now();
      final trialEnd = now.add(const Duration(days: 2));

      await _firestore.collection('users').doc(currentUser.uid).update({
        'subscription.plan': 'trial',
        'subscription.status': 'trialing',
        'subscription.startDate': FieldValue.serverTimestamp(),
        'subscription.trialEndDate': Timestamp.fromDate(trialEnd),
        'subscription.endDate': Timestamp.fromDate(trialEnd),
        'subscription.grantedBy': 'trial',
        // Update derived fields for backward compatibility
        'aiLimit': 50000,
      });

      AppLogger.log('✅ 2-day trial started. Expires: $trialEnd');
      return true;
    } catch (e) {
      AppLogger.log('❌ SubscriptionService.startTrial error: $e');
      return false;
    }
  }

  /// Parse subscription data from user document.
  static SubscriptionStatus _parseSubscription(Map<String, dynamic> data) {
    final sub = data['subscription'];

    // No subscription field at all — free user
    if (sub == null || sub is! Map<String, dynamic>) {
      return SubscriptionStatus.free;
    }

    final plan = (sub['plan'] ?? 'free').toString();
    final status = (sub['status'] ?? 'none').toString();
    final grantedBy = sub['grantedBy']?.toString();

    // Parse dates
    DateTime? endDate;
    DateTime? trialEndDate;

    final rawEnd = sub['endDate'];
    if (rawEnd is Timestamp) {
      endDate = rawEnd.toDate();
    }

    final rawTrialEnd = sub['trialEndDate'];
    if (rawTrialEnd is Timestamp) {
      trialEndDate = rawTrialEnd.toDate();
    }

    // Auto-expire: if endDate has passed and status is still "active"
    if (endDate != null && DateTime.now().isAfter(endDate)) {
      if (status == 'active' || status == 'trialing') {
        // The webhook should handle this, but as a safety net:
        return const SubscriptionStatus(
          plan: 'free',
          status: 'expired',
        );
      }
    }

    return SubscriptionStatus(
      plan: plan,
      status: status,
      endDate: endDate,
      trialEndDate: trialEndDate,
      grantedBy: grantedBy,
    );
  }
}
