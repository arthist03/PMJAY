import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'notification_service.dart';
import 'subscription_service.dart';
import 'smart_search_service.dart';
import '../utils/app_logger.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // On Web, the public Google Client ID must be explicitly provided since we disabled .env on Web
  static const String _webGoogleClientId = '75260101878-96smc4vhrh1p8hhvbe5h1lk00r9bs1ji.apps.googleusercontent.com';

  late final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: kIsWeb ? _webGoogleClientId : null,
    serverClientId: kIsWeb ? null : (dotenv.env['GOOGLE_SERVER_CLIENT_ID'] ?? 'default_client_id_placeholder'),
  );

  User? get currentUser => _auth.currentUser;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  // App specific user fields
  bool _isOnboarded = false;
  bool get isOnboarded => _isOnboarded;

  bool _isAdmin = false;
  bool get isAdmin => _isAdmin;
  
  bool _isSecurityExempt = false;
  bool get isSecurityExempt => _isSecurityExempt;

  String? _userName;
  String? get userName => _userName;

  String? _userDepartment;
  String? get userDepartment => _userDepartment;
  
  String? _userPosition;
  String? get userPosition => _userPosition;

  int _loginCount = 0;
  int get loginCount => _loginCount;
  
  String? _userMedicalCollege;
  String? get userMedicalCollege => _userMedicalCollege;

  String? _userSpeciality;
  String? get userSpeciality => _userSpeciality;

  String? _userGender;
  String? get userGender => _userGender;

  String? _userState;
  String? get userState => _userState;

  String? _userCity;
  String? get userCity => _userCity;

  String? _userYearsOfExperience;
  String? get userYearsOfExperience => _userYearsOfExperience;

  // ── Subscription ──
  SubscriptionStatus _subscriptionStatus = SubscriptionStatus.free;
  SubscriptionStatus get subscriptionStatus => _subscriptionStatus;
  bool get isPro => _subscriptionStatus.isPro;
  String get planDisplayName => _subscriptionStatus.planDisplayName;

  // ── Single-Session Security ──
  /// Unique session ID for this app instance (generated on login/app launch)
  String _sessionId = '';
  String get sessionId => _sessionId;

  /// True when another device is using the same account
  bool _isSessionConflict = false;
  bool get isSessionConflict => _isSessionConflict;

  /// Real-time Firestore listener for session changes
  StreamSubscription<DocumentSnapshot>? _sessionListener;

  /// Timer that fires every 30 seconds to show a warning when session conflict is active
  Timer? _sessionWarningTimer;

  /// Callback for the 30-second warning popup (set by the UI)
  VoidCallback? onSessionWarningTick;

  // ── Callbacks for Notifications ──
  VoidCallback? onProUpgradeDetected;
  void Function(int daysLeft)? onSubscriptionExpiryWarning;
  VoidCallback? onSubscriptionExpired;
  VoidCallback? onAiEnabled;
  
  String? _previousPlan;
  bool _expiryWarningShown = false;
  bool? _previousAiEnabled;

  /// Generates a unique session ID using random hex
  static String _generateSessionId() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  bool get shouldShowFeedback => _loginCount > 0 && _loginCount % 3 == 0;

  AuthService() {
    _auth.authStateChanges().listen((User? user) {
      if (user != null) {
        loadUserProfile();
        // Start session tracking for the logged-in user
        _registerSession(user.uid);
      } else {
        _stopSessionTracking();
        _clearLocalState();
      }
      notifyListeners();
    });
  }

  void _setLoading(bool val) {
    _isLoading = val;
    if (val) _error = null; // Clear error on new op
    notifyListeners();
  }

  void _setError(String msg) {
    _error = msg;
    notifyListeners();
  }

  void _clearLocalState() {
    _isOnboarded = false;
    _isAdmin = false;
    _isActive = true;
    _userName = null;
    _userDepartment = null;
    _userPosition = null;
    _userMedicalCollege = null;
    _userSpeciality = null;
    _userYearsOfExperience = null;
    _userGender = null;
    _userState = null;
    _userCity = null;
    _loginCount = 0;
    _isSecurityExempt = false;
    _subscriptionStatus = SubscriptionStatus.free;
    _isSessionConflict = false;
    _sessionId = '';
    _previousPlan = null;
    _expiryWarningShown = false;
    _previousAiEnabled = null;
  }

  // ── Session Security Methods ──

  /// Registers this device as the active session in Firestore.
  /// Called on login and on app resume.
  Future<void> _registerSession(String uid) async {
    if (_sessionId.isEmpty) {
      _sessionId = _generateSessionId();
    }
    
    // Determine explicit platform string for admin dashboard
    String platformStr = 'unknown';
    if (kIsWeb) {
      platformStr = 'web';
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      platformStr = 'android';
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      platformStr = 'ios';
    } else {
      platformStr = defaultTargetPlatform.name.toLowerCase();
    }

    try {
      await _firestore.collection('users').doc(uid).update({
        'platform': platformStr, // Save explicit platform at root for easy admin access
        'activeSession': {
          'sessionId': _sessionId,
          'platform': platformStr,
          'startedAt': FieldValue.serverTimestamp(),
        },
      });
      AppLogger.log('🔐 Session registered: $_sessionId on $platformStr');
    } catch (e) {
      AppLogger.log('⚠️ Failed to register session: $e');
    }
    // Start listening for session changes in real-time
    _startSessionListener(uid);
  }

  /// Listens in real-time for changes to activeSession in Firestore.
  /// If another device writes a different sessionId, we flag a conflict.
  void _startSessionListener(String uid) {
    _sessionListener?.cancel();
    _sessionListener = _firestore
        .collection('users')
        .doc(uid)
        .snapshots(includeMetadataChanges: false)
        .listen((snapshot) {
      final data = snapshot.data();
      if (data == null) return;

      // ── Real-time Subscription Updates ──
      // When admin grants/revokes Pro from the admin panel, this fires immediately
      final sub = data['subscription'];
      if (sub is Map<String, dynamic>) {
        final plan = (sub['plan'] ?? 'free').toString();
        final status = (sub['status'] ?? 'none').toString();
        final grantedBy = sub['grantedBy']?.toString();
        DateTime? endDate;
        DateTime? trialEndDate;
        if (sub['endDate'] is Timestamp) {
          endDate = (sub['endDate'] as Timestamp).toDate();
        }
        if (sub['trialEndDate'] is Timestamp) {
          trialEndDate = (sub['trialEndDate'] as Timestamp).toDate();
        }
        
        // Auto-expire check
        bool isExpired = false;
        if (plan == 'trial' && trialEndDate != null && DateTime.now().isAfter(trialEndDate)) {
          isExpired = true;
        } else if (endDate != null && DateTime.now().isAfter(endDate) && (status == 'active' || status == 'trialing')) {
          isExpired = true;
        }

        _subscriptionStatus = isExpired
            ? const SubscriptionStatus(plan: 'free', status: 'expired')
            : SubscriptionStatus(
                plan: plan,
                status: status,
                endDate: endDate,
                trialEndDate: trialEndDate,
                grantedBy: grantedBy,
              );
              
        // -- Pro Upgrade Detection --
        if (_previousPlan != null) {
          if ((plan == 'pro' || plan == 'trial') && !isExpired && _previousPlan == 'free') {
            AppLogger.log('🎉 Pro upgrade detected from free to $plan');
            // Auto enable AI
            _firestore.collection('users').doc(uid).update({'aiEnabled': true}).catchError((e) => AppLogger.log('Error auto-enabling AI: $e'));
            onProUpgradeDetected?.call();
          }
          
          if (plan == 'free' && (_previousPlan == 'pro' || _previousPlan == 'trial') || (isExpired && _previousPlan != 'free')) {
            AppLogger.log('😢 Subscription expired or cancelled');
            onSubscriptionExpired?.call();
          }
        }
        
        // -- Expiry Warning Detection --
        if (!isExpired && (plan == 'pro' || plan == 'trial') && !_expiryWarningShown) {
          final targetEnd = plan == 'trial' ? trialEndDate : endDate;
          if (targetEnd != null) {
            final daysLeft = targetEnd.difference(DateTime.now()).inDays;
            if (daysLeft >= 0 && daysLeft <= 2) {
              _expiryWarningShown = true;
              onSubscriptionExpiryWarning?.call(daysLeft);
            }
          }
        }
        
        // Track previous plan logic considering expiration
        _previousPlan = isExpired ? 'free' : plan;
        
        AppLogger.log('📦 Subscription updated in real-time: plan=$plan, status=$status, isPro=${_subscriptionStatus.isPro}, isExpired=$isExpired');
      } else {
        if (_previousPlan != null && _previousPlan != 'free') {
           onSubscriptionExpired?.call();
        }
        _previousPlan = 'free';
        _subscriptionStatus = SubscriptionStatus.free;
        AppLogger.log('📦 Subscription updated in real-time: FREE (no subscription data)');
      }

      // ── Session Conflict Detection ──
      final activeSession = data['activeSession'];
      if (activeSession is Map<String, dynamic>) {
        final remoteSessionId = activeSession['sessionId'] ?? '';
        final wasConflict = _isSessionConflict;

        if (remoteSessionId.isNotEmpty && remoteSessionId != _sessionId) {
          // Another device took over
          _isSessionConflict = true;
          SmartSearchService.isSessionBlocked = true;
          if (!wasConflict) {
            AppLogger.log('🚨 Session conflict detected! Remote: $remoteSessionId, Local: $_sessionId');
            _startSessionWarningTimer();
          }
        } else {
          // We are the active session
          _isSessionConflict = false;
          SmartSearchService.isSessionBlocked = false;
          if (wasConflict) {
            AppLogger.log('✅ Session conflict resolved');
            _stopSessionWarningTimer();
          }
        }
      }
      notifyListeners();

      // ── Real-time aiEnabled Detection ──
      final rawAiEnabled = data['aiEnabled'];
      final currentAiEnabled = rawAiEnabled == true;
      if (_previousAiEnabled != null && currentAiEnabled && _previousAiEnabled == false) {
        AppLogger.log('🤖 AI just enabled for this user in real-time!');
        onAiEnabled?.call();
      }
      _previousAiEnabled = currentAiEnabled;
    }, onError: (e) {
      AppLogger.log('⚠️ Session listener error: $e');
    });
  }

  /// Starts a 30-second recurring timer that triggers the warning callback.
  void _startSessionWarningTimer() {
    _sessionWarningTimer?.cancel();
    _sessionWarningTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_isSessionConflict) {
        AppLogger.log('⏰ Session warning tick — another user is using this account');
        onSessionWarningTick?.call();
      }
    });
  }

  void _stopSessionWarningTimer() {
    _sessionWarningTimer?.cancel();
    _sessionWarningTimer = null;
  }

  /// Stops all session tracking listeners and timers.
  void _stopSessionTracking() {
    _sessionListener?.cancel();
    _sessionListener = null;
    _stopSessionWarningTimer();
  }

  // --- Auth Actions ---

  Future<bool> signUpWithEmail(String email, String password, String fullName) async {
    // Input validation
    final trimmedEmail = email.trim().toLowerCase();
    final trimmedName = fullName.trim();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      _setError('Please enter a valid email address.');
      return false;
    }
    if (password.length < 8) {
      _setError('Password must be at least 8 characters.');
      return false;
    }
    if (trimmedName.isEmpty || trimmedName.length < 2) {
      _setError('Please enter a valid name.');
      return false;
    }

    _setLoading(true);
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );
      
      if (credential.user != null) {
        await _firestore.collection('users').doc(credential.user!.uid).set({
          'email': trimmedEmail,
          'fullName': trimmedName,
          'uid': credential.user!.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'onboarded': false,
          'role': 'user',
          'aiEnabled': false, // New users start with AI disabled; super_admin grants access
          'loginCount': 0,
          'lastLogin': FieldValue.serverTimestamp(),
        });
        
        if (!credential.user!.emailVerified) {
          await credential.user!.sendEmailVerification();
        }
        return true;
      }
      return false;
    } on FirebaseException catch (e) {
      String msg = 'An unknown error occurred.';
      if (e.code == 'weak-password') msg = 'The password provided is too weak.';
      else if (e.code == 'email-already-in-use') msg = 'The account already exists for that email.';
      else if (e.code == 'invalid-email') msg = 'The email address is invalid.';
      
      _setError(msg);
      return false;
    } catch (e) {
      _setError('Sign up failed. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signInWithEmail(String email, String password) async {
    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      _setError('Please enter both email and password.');
      return false;
    }

    _setLoading(true);
    try {
      final cred = await _auth.signInWithEmailAndPassword(email: trimmedEmail, password: password);
      if (cred.user != null) {
        await _updateLoginStats(cred.user!.uid);
        await loadUserProfile();
        return true;
      }
    } on FirebaseException catch (e) {
      // Use generic message for invalid credentials to avoid user enumeration
      String msg = 'Invalid email or password.';
      if (e.code == 'invalid-email') msg = 'The email address is invalid.';
      else if (e.code == 'user-disabled') msg = 'This user account has been disabled.';
      else if (e.code == 'too-many-requests') msg = 'Too many attempts. Please try again later.';
      
      _setError(msg);
    } catch (e) {
      _setError('Sign in failed. Please try again.');
    } finally {
      _setLoading(false);
    }
    return false;
  }

  Future<bool> signInWithGoogle() async {
    _setLoading(true);
    try {
      UserCredential? cred;
      
      if (kIsWeb) {
        // Use Firebase Auth's native web popup to avoid google_sign_in deprecation issues and COOP blocks
        final googleProvider = GoogleAuthProvider();
        // optionally add scopes if needed here, but default is usually fine
        cred = await _auth.signInWithPopup(googleProvider);
      } else {
        final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
        if (googleUser == null) {
          _setLoading(false);
          return false; // User canceled
        }

        final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
        final AuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        cred = await _auth.signInWithCredential(credential);
      }

      final User? user = cred.user;

      if (user != null) {
        final docRef = _firestore.collection('users').doc(user.uid);
        final doc = await docRef.get();

        if (!doc.exists) {
          // New Google User
          await docRef.set({
            'uid': user.uid,
            'email': user.email,
            'fullName': user.displayName, // Grab name from Google
            'photoUrl': user.photoURL,
            'createdAt': FieldValue.serverTimestamp(),
            'onboarded': false,
            'role': 'user',
            'aiEnabled': false, // New users start with AI disabled; super_admin grants access
            'loginCount': 0, // Will inc below
            'lastLogin': FieldValue.serverTimestamp(),
          });
        }
        
        await _updateLoginStats(user.uid);
        await loadUserProfile();
        return true;
      }
    } on Exception catch (e) {
      if (e.toString().contains('popup_closed_by_user')) {
        _setError('Sign-in cancelled. Please complete the Google popup.');
      } else if (e.toString().contains('popup_blocked_by_browser') || e.toString().contains('cross-origin')) {
        _setError('Popup blocked! Please allow popups for this site.');
      } else if (e.toString().contains('idpiframe_initialization_failed') || e.toString().contains('a03')) {
        _setError('Browser security blocked login. Try disabling incognito or clearing cache.');
      } else if (e.toString().contains('unauthorized_domain')) {
        _setError('Domain not authorized. Please check your Firebase settings.');
      } else {
        _setError('Google Sign-In failed: Please try again.');
      }
    } catch (e) {
      _setError('Google Sign-In failed: Please try again.');
    } finally {
      _setLoading(false);
    }
    return false;
  }

  Future<void> forgotPassword(String email) async {
    _setLoading(true);
    try {
      await _auth.sendPasswordResetEmail(email: email);
      // Success is just completing without error
    } on FirebaseAuthException catch (e) {
      String msg = 'Error sending reset email.';
      if (e.code == 'user-not-found') msg = 'No user found with this email.';
      else if (e.code == 'invalid-email') msg = 'Invalid email address.';
      _setError(msg);
      rethrow; // Let UI handle nice message if successful vs error
    } catch (e) {
      _setError(e.toString());
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      _stopSessionTracking();
      await _googleSignIn.signOut();
      await _auth.signOut();
      _clearLocalState();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> changePassword(String currentPassword, String newPassword) async {
    if (_auth.currentUser == null) return false;
    _setLoading(true);

    try {
      final user = _auth.currentUser!;
      final cred = EmailAuthProvider.credential(email: user.email!, password: currentPassword);
      
      // Re-authenticate first
      await user.reauthenticateWithCredential(cred);
      
      // Update password
      await user.updatePassword(newPassword);
      
      return true;
    } on FirebaseAuthException catch (e) {
      String msg = 'An error occurred.';
      if (e.code == 'wrong-password') msg = 'The current password is incorrect.';
      else if (e.code == 'weak-password') msg = 'The new password is too weak.';
      else if (e.code == 'requires-recent-login') msg = 'Please log in again before changing your password.';
      
      _setError(msg);
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Check if email is verified
  Future<bool> isEmailVerified() async {
    User? user = _auth.currentUser;
    if (user == null) return false;

    await user.reload(); // Important: refresh from server
    return user.emailVerified;
  }

  // Resend verification email
  Future<void> resendVerificationEmail() async {
    User? user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      try {
        await user.sendEmailVerification();
      } catch (e) {
        _setError('Failed to send verification email: ${e.toString()}');
      }
    }
  }

  // --- Firestore & Profile Helpers ---

  Future<void> _updateLoginStats(String uid) async {
    try {
      final docRef = _firestore.collection('users').doc(uid);
      await docRef.update({
        'lastLogin': FieldValue.serverTimestamp(),
        'loginCount': FieldValue.increment(1),
        'isOnline': true, // also set online when logging in
        'lastActiveAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Non-critical, just log
      AppLogger.log('Error updating login stats');
    }
  }

  /// Sets the user's online presence in Firestore.
  Future<void> setOnlineStatus(bool isOnline) async {
    if (_auth.currentUser == null) return;
    try {
      await _firestore.collection('users').doc(_auth.currentUser!.uid).update({
        'isOnline': isOnline,
        'lastActiveAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      AppLogger.log('Error updating online status: $e');
    }
  }

  // Public method to be called on app launch (HomeScreen init).
  // Only increments loginCount for auto-login sessions (when user was already
  // signed in). For fresh sign-ins, _updateLoginStats is already called by
  // signInWithEmail/signInWithGoogle so we do NOT call it again here.
  Future<void> notifyAppLaunch() async {
    if (_auth.currentUser == null) return;
    // Only update stats if this is an auto-login (loginCount is 0 in memory
    // meaning we haven't incremented it yet this session via signIn).
    if (_loginCount == 0) {
      await _updateLoginStats(_auth.currentUser!.uid);
    }
    await loadUserProfile();
  }

  bool _isActive = true;
  bool get isActive => _isActive;

  Future<void> loadUserProfile() async {
    if (_auth.currentUser == null) return;
    
    try {
      final doc = await _firestore.collection('users').doc(_auth.currentUser!.uid).get();
      if (doc.exists) {
        final data = doc.data()!;
        _isOnboarded = data['onboarded'] ?? false;
        _isAdmin = data['role'] == 'admin' || data['role'] == 'super_admin';
        _isActive = data['isActive'] ?? true;
        _isSecurityExempt = data['isSecurityExempt'] ?? false;
        _userName = data['fullName'];
        _userDepartment = data['department'];
        _userPosition = data['position'];
        _userMedicalCollege = data['medicalCollege'];
        _userSpeciality = data['speciality'];
        _userGender = data['gender'];
      _userState = data['state'];
      _userCity = data['city'];
      _userYearsOfExperience = data['yearsOfExperience'];
      _loginCount = data['loginCount'] ?? 0;
      _isSecurityExempt = data['isSecurityExempt'] ?? false;

        // ── Load Subscription Status ──
        _subscriptionStatus = SubscriptionStatus.free;
        final sub = data['subscription'];
        if (sub is Map<String, dynamic>) {
          final plan = (sub['plan'] ?? 'free').toString();
          final status = (sub['status'] ?? 'none').toString();
          final grantedBy = sub['grantedBy']?.toString();
          DateTime? endDate;
          DateTime? trialEndDate;
          if (sub['endDate'] is Timestamp) {
            endDate = (sub['endDate'] as Timestamp).toDate();
          }
          if (sub['trialEndDate'] is Timestamp) {
            trialEndDate = (sub['trialEndDate'] as Timestamp).toDate();
          }
          _subscriptionStatus = SubscriptionStatus(
            plan: plan,
            status: status,
            endDate: endDate,
            trialEndDate: trialEndDate,
            grantedBy: grantedBy,
          );
        }
      }
      // Handle Notification Scheduling & FCM Token capture
      if (_userName != null) {
          // Fire and forget to not block login/profile loading
          Future(() async {
            try {
                if (kIsWeb) {
                  // Web: get FCM token directly (avoid NotificationService which uses flutter_local_notifications)
                  try {
                    // Browsers may block auto-prompting for notifications on load
                    final settings = await FirebaseMessaging.instance.requestPermission(
                      alert: true, badge: true, sound: true,
                    ).catchError((e) {
                      AppLogger.log('Web FCM request permission error (likely blocked by browser): $e');
                      return const NotificationSettings(
                        authorizationStatus: AuthorizationStatus.denied,
                        alert: AppleNotificationSetting.notSupported,
                        announcement: AppleNotificationSetting.notSupported,
                        badge: AppleNotificationSetting.notSupported,
                        carPlay: AppleNotificationSetting.notSupported,
                        criticalAlert: AppleNotificationSetting.notSupported,
                        lockScreen: AppleNotificationSetting.notSupported,
                        notificationCenter: AppleNotificationSetting.notSupported,
                        showPreviews: AppleShowPreviewSetting.notSupported,
                        sound: AppleNotificationSetting.notSupported,
                        timeSensitive: AppleNotificationSetting.notSupported,
                        providesAppNotificationSettings: AppleNotificationSetting.notSupported,
                      );
                    });

                    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
                        settings.authorizationStatus == AuthorizationStatus.provisional) {
                      final token = await FirebaseMessaging.instance.getToken(
                        vapidKey: 'BE1XA6F3l6XExOgiG5TUC58vdhlks5ChcDL926tWix-2PxPmhzjh58GXiV4hDJ1daZvgOiZKuPeJG3r8aoFxriU',
                      ).catchError((e) {
                         AppLogger.log('Web FCM getToken error: $e');
                         return null;
                      });
                      
                      if (token != null) {
                        await _firestore.collection('users').doc(_auth.currentUser!.uid).update({'fcmToken': token});
                        AppLogger.log('Web FCM token saved successfully.');
                      } else {
                        AppLogger.log('Web FCM token was null.');
                      }
                    } else {
                        AppLogger.log('Web Notification permission not granted. Status: ${settings.authorizationStatus}');
                    }
                  } catch (e) {
                    AppLogger.log('Web FCM setup error: $e');
                  }
                } else {
                  // Native: use NotificationService for local notifications + FCM
                  final token = await NotificationService().getFcmToken();
                  if (token != null) {
                    await _firestore.collection('users').doc(_auth.currentUser!.uid).update({'fcmToken': token});
                  }
                  await NotificationService().scheduleDailyMotivation(_userName!);
                }
            } catch(e) {
                AppLogger.log('Notification setup error: $e');
            }
          });
      }

      notifyListeners();
    } catch (e) {
      AppLogger.log('Error loading profile');
    }
  }

  Future<bool> deactivateAccount() async {
    if (_auth.currentUser == null) return false;
    _setLoading(true);
    try {
      // Mark as inactive in DB
      await _firestore.collection('users').doc(_auth.currentUser!.uid).update({
        'isActive': false,
        'deactivatedAt': FieldValue.serverTimestamp(),
      });
      
      // Sign out
      await signOut();
      
      return true;
    } catch (e) {
      _setError('Failed to deactivate account: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> reactivateAccount() async {
    if (_auth.currentUser == null) return false;
    _setLoading(true);
    try {
      await _firestore.collection('users').doc(_auth.currentUser!.uid).update({
        'isActive': true,
        'reactivatedAt': FieldValue.serverTimestamp(),
      });
      
      _isActive = true;
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to reactivate account: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Permanently delete user account — removes Firestore data AND Firebase Auth account.
  /// This is IRREVERSIBLE. The user cannot recover the account.
  Future<bool> deleteAccountPermanently() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    _setLoading(true);
    try {
      final uid = user.uid;

      // 1. Delete user document from Firestore
      await _firestore.collection('users').doc(uid).delete();

      // 2. Clear local state
      _clearLocalState();

      // 3. Sign out from Google if applicable
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}

      // 4. Delete the Firebase Auth account (this is permanent)
      await user.delete();

      return true;
    } on FirebaseException catch (e) {
      if (e.code == 'requires-recent-login') {
        _setError('Please sign out and sign in again, then retry.');
      } else {
        _setError('Failed to delete account: ${e.message}');
      }
      return false;
    } catch (e) {
      _setError('Failed to delete account: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> completeOnboarding() async {
    if (_auth.currentUser == null) return false;
    _setLoading(true);

    try {
      await _firestore.collection('users').doc(_auth.currentUser!.uid).update({
        'onboarded': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _isOnboarded = true;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> saveOnboardingData({
    required String fullName,
    required String department,
    required String position,
    required String yearsOfExperience,
    required String medicalCollege,
    required String speciality,
    required String gender,
    required String state,
    required String city,
  }) async {
    if (_auth.currentUser == null) return false;
    _setLoading(true);

    try {
      await _firestore.collection('users').doc(_auth.currentUser!.uid).set({
        'fullName': fullName,
        'department': department,
        'position': position,
        'yearsOfExperience': yearsOfExperience,
        'medicalCollege': medicalCollege,
        'speciality': speciality,
        'gender': gender,
        'state': state,
        'city': city,
        'onboarded': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      _isOnboarded = true;
      _userName = fullName;
      _userDepartment = department;
      _userPosition = position;
      _userYearsOfExperience = yearsOfExperience;
      _userMedicalCollege = medicalCollege;
      _userSpeciality = speciality;
      _userGender = gender;
      _userState = state;
      _userCity = city;

      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }
}
