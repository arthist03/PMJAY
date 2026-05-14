import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'auth_service.dart';
import '../screens/feedback_screen.dart';
import '../utils/app_logger.dart';

class FeedbackService {
  static const String _dateKey = 'feedback_last_date';
  static const String _countKey = 'feedback_daily_count';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> checkAndShowFeedback(BuildContext context) async {
    final authService = Provider.of<AuthService>(context, listen: false);
    // Only for logged in users
    if (authService.currentUser == null) return;

    final prefs = await SharedPreferences.getInstance();
    final String today = DateTime.now().toIso8601String().substring(0, 10); // YYYY-MM-DD
    final String lastDate = prefs.getString(_dateKey) ?? '';
    
    int dailyCount = 0;

    if (lastDate != today) {
      // New day, reset count
      dailyCount = 1;
      await prefs.setString(_dateKey, today);
    } else {
      // Same day, increment
      dailyCount = (prefs.getInt(_countKey) ?? 0) + 1;
    }

    await prefs.setInt(_countKey, dailyCount);

    // Show on exactly the 3rd open of the day
    if (dailyCount == 3) {
      // Small delay to let home screen render
      Future.delayed(const Duration(seconds: 2), () {
        if (context.mounted) {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FeedbackScreen()),
            );
        }
      });
    }
  }

  Future<void> submitFeedback({
    required BuildContext context,
    required double easeOfUseRating,
    required double dataAccuracyRating,
    required double appSpeedRating,
    required String improvement,
    required String? other,
  }) async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    try {
      final packageInfo = await PackageInfo.fromPlatform();
      await _firestore.collection('feedback').add({
        'uid': user.uid,
        'fullName': authService.userName ?? 'Unknown',
        'email': user.email ?? 'Unknown',
        'department': authService.userDepartment ?? 'Unknown',
        'position': authService.userPosition ?? 'Unknown',
        'easeOfUseRating': easeOfUseRating,
        'dataAccuracyRating': dataAccuracyRating,
        'appSpeedRating': appSpeedRating,
        'rating': (easeOfUseRating + dataAccuracyRating + appSpeedRating) / 3,
        'improvementText': improvement,
        'additionalFeedback': other ?? '',
        'timestamp': FieldValue.serverTimestamp(),
        'appVersion': packageInfo.version,
      });
    } catch (e) {
      AppLogger.log('Error submitting feedback: $e');
      rethrow;
    }
  }
}
