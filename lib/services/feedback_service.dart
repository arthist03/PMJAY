import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'auth_service.dart';
import '../widgets/feedback_bottom_sheet.dart';

class FeedbackService {
  static const String _prefKey = 'last_feedback_login_count';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> checkAndShowFeedback(BuildContext context) async {
    final authService = Provider.of<AuthService>(context, listen: false);
    
    // Wait for profile to load if needed
    if (authService.loginCount == 0) {
      // Logic relies on loginCount being loaded. 
      // It might be 0 if just initialized. 
      // But typically notifyAppLaunch would have run.
      // We can rely on the caller to call this after some delay or when ready.
      return; 
    }

    final int currentLoginCount = authService.loginCount;

    // Check if eligible based on rule: > 0 AND % 3 == 0
    if (currentLoginCount > 0 && currentLoginCount % 3 == 0) {
      
      final prefs = await SharedPreferences.getInstance();
      final lastShownCount = prefs.getInt(_prefKey) ?? 0;

      // Prevent showing multiple times for the same milestone
      if (currentLoginCount > lastShownCount) {
        
        // Show after 2 second delay
        Future.delayed(const Duration(seconds: 2), () {
          if (context.mounted) {
             _showFeedbackSheet(context, currentLoginCount);
          }
        });
      }
    }
  }

  void _showFeedbackSheet(BuildContext context, int triggerLoginCount) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FeedbackBottomSheet(
        onSubmitted: (rating, improvement, otherFeedback) async {
          await _submitFeedback(context, rating, improvement, otherFeedback);
          _markAsShown(triggerLoginCount);
        },
        onDismissed: () {
          // "Maybe Later" - nothing to update, will prompt again next qualifying time (e.g. next login if count still qualifies? 
          // Re-reading request: "dismiss, don't ask again until next qualifying login."
          // "Next qualifying login" means count % 3 == 0 again? 
          // If I am at count 3, and I dismiss. Next login is 4. Not qualifying.
          // Next qualifying is 6. 
          // So if I dismiss now at 3, I shouldn't see it again at 3.
          // So I MUST update the pref even on dismiss?
          // Request says: "Update shared_preferences... On Submit".
          // "On 'Maybe Later': just dismiss".
          // If I dismiss at 3. Next time I open app, count is 4. % 3 != 0. So it won't show.
          // If existing session acts weird? No, 'loginCount' in AuthService likely increments on fresh boot.
          // So typically it's fine.
          
          // WAIT. If I dismiss at 3. Next app launch, notifyAppLaunch makes it 4. 
          // So it won't show.
          // Logic holds.
        },
      ),
    );
  }

  Future<void> _submitFeedback(BuildContext context, int rating, String improvement, String? other) async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final user = auth.currentUser;

    if (user == null) return;

    try {
      await _firestore.collection('feedback').add({
        'uid': user.uid,
        'fullName': auth.userName ?? 'Unknown',
        'email': user.email ?? 'Unknown',
        'department': auth.userDepartment ?? 'Unknown',
        'position': auth.userPosition ?? 'Unknown',
        'rating': rating,
        'improvementText': improvement,
        'additionalFeedback': other ?? '',
        'timestamp': FieldValue.serverTimestamp(),
        'appVersion': '1.0.0', // Could get from package_info_plus if installed
      });
    } catch (e) {
      debugPrint('Error submitting feedback: $e');
    }
  }

  Future<void> _markAsShown(int count) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefKey, count);
  }
}
