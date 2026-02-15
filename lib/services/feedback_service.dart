import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'auth_service.dart';
import '../screens/feedback_screen.dart';

class FeedbackService {
  static const String _prefKey = 'last_feedback_login_count';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> checkAndShowFeedback(BuildContext context) async {
    final authService = Provider.of<AuthService>(context, listen: false);
    
    if (authService.loginCount == 0) return;

    final int currentLoginCount = authService.loginCount;

    if (currentLoginCount > 0) {
      final prefs = await SharedPreferences.getInstance();
      final lastShownCount = prefs.getInt(_prefKey) ?? 0;

      // Mandatory feedback logic:
      // Show if it has been 3 or more logins since last feedback was SUBMITTED.
      // We only update '_prefKey' on submission.
      // So if user force closes, 'lastShownCount' stays old, and (current - last) keeps increasing.
      if (currentLoginCount - lastShownCount >= 3) {
        Future.delayed(const Duration(seconds: 2), () {
          if (context.mounted) {
             Navigator.of(context).push(
               MaterialPageRoute(builder: (_) => const FeedbackScreen()),
             );
          }
        });
      }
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
      await _firestore.collection('feedback').add({
        'uid': user.uid,
        'fullName': authService.userName ?? 'Unknown',
        'email': user.email ?? 'Unknown',
        'department': authService.userDepartment ?? 'Unknown',
        'position': authService.userPosition ?? 'Unknown',
        'easeOfUseRating': easeOfUseRating,
        'dataAccuracyRating': dataAccuracyRating,
        'appSpeedRating': appSpeedRating,
        'rating': (easeOfUseRating + dataAccuracyRating + appSpeedRating) / 3, // Avg for backward compat
        'improvementText': improvement,
        'additionalFeedback': other ?? '',
        'timestamp': FieldValue.serverTimestamp(),
        'appVersion': '1.0.0', 
      });
      // Mark as shown for this cycle
      _markAsShown(authService.loginCount);
    } catch (e) {
      debugPrint('Error submitting feedback: $e');
      rethrow;
    }
  }

  Future<void> _markAsShown(int count) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefKey, count);
  }
}
