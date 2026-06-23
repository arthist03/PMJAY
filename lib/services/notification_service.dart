import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../utils/app_logger.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  // Lazy-init to prevent FlutterLocalNotificationsPlugin from crashing on web
  FlutterLocalNotificationsPlugin? _localNotificationsInstance;
  FlutterLocalNotificationsPlugin get _localNotifications {
    _localNotificationsInstance ??= FlutterLocalNotificationsPlugin();
    return _localNotificationsInstance!;
  }
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  // ═══════════════════════════════════════════════════════════════════
  // DYNAMIC HOLIDAY SYSTEM — works for any year automatically
  // Fixed-date national holidays are always recognized.
  // Lunar/variable holidays need manual updates per year.
  // ═══════════════════════════════════════════════════════════════════

  /// Fixed-date Central Govt holidays that occur on the same date every year
  static const List<List<int>> _fixedHolidays = [
    [1, 26],   // Republic Day
    [8, 15],   // Independence Day
    [10, 2],   // Mahatma Gandhi Jayanti
    [12, 25],  // Christmas Day
    [5, 1],    // May Day / Labour Day
  ];

  /// Variable-date holidays that change each year (lunar calendar based).
  /// Add new years as needed. Falls back to fixed holidays only.
  static final Map<int, List<List<int>>> _variableHolidaysByYear = {
    2025: [
      [3, 14],  // Holi
      [3, 31],  // Id-ul-Fitr
      [4, 10],  // Mahavir Jayanti
      [4, 18],  // Good Friday
      [5, 12],  // Buddha Purnima
      [6, 7],   // Id-uz-Zuha
      [7, 6],   // Muharram
      [10, 2],  // Dussehra
      [10, 20], // Diwali
      [11, 5],  // Guru Nanak Birthday
    ],
    2026: [
      [3, 3],   // Holi
      [3, 20],  // Id-ul-Fitr
      [4, 1],   // Mahavir Jayanti
      [4, 3],   // Good Friday
      [5, 1],   // Buddha Purnima
      [5, 27],  // Id-uz-Zuha
      [6, 25],  // Muharram
      [10, 18], // Dussehra
      [11, 8],  // Diwali
      [11, 24], // Guru Nanak Birthday
    ],
    2027: [
      [3, 22],  // Holi
      [3, 10],  // Id-ul-Fitr
      [4, 20],  // Mahavir Jayanti
      [3, 26],  // Good Friday
      [5, 20],  // Buddha Purnima
      [5, 17],  // Id-uz-Zuha
      [6, 15],  // Muharram
      [10, 7],  // Dussehra
      [10, 28], // Diwali
      [11, 14], // Guru Nanak Birthday
    ],
  };

  bool _isHoliday(DateTime date) {
    // Check fixed-date holidays (same every year)
    for (final h in _fixedHolidays) {
      if (date.month == h[0] && date.day == h[1]) return true;
    }
    // Check variable-date holidays for this year
    final yearHolidays = _variableHolidaysByYear[date.year];
    if (yearHolidays != null) {
      for (final h in yearHolidays) {
        if (date.month == h[0] && date.day == h[1]) return true;
      }
    }
    return false;
  }

  // ═══════════════════════════════════════════════════════════════════
  // SMART NOTIFICATION MESSAGE POOLS
  // Each entry: { 'title': ..., 'body': ... }
  // Use {name} placeholder — replaced at schedule time with fullName
  // ═══════════════════════════════════════════════════════════════════

  static const List<Map<String, String>> _weekdayMessages = [
    // Professional / Package Reference
    {'title': 'Good Morning, {name}!', 'body': 'Start your day by checking the latest package codes and rates.'},
    {'title': 'Package Alert 📋', 'body': '{name}, verify today\'s pre-auth documents with the correct MAA Yojana codes.'},
    {'title': 'Stay Accurate ✅', 'body': 'Hi {name}, double-check package categories before submitting claims today.'},
    {'title': 'Smart Search Tip 🔍', 'body': '{name}, use AI-powered search to find the exact PMJAY package in seconds.'},
    {'title': 'Claim Readiness', 'body': 'Good morning {name}. Ensure all required documents are mapped to correct packages.'},
    {'title': 'Package Insight', 'body': '{name}, did you know? Add-on packages can only be combined with regular procedures.'},
    {'title': 'Rule Reminder', 'body': 'Hi {name}. Remember: Stand-alone packages cannot be booked with any other package.'},
    {'title': 'Pre-Auth Check', 'body': '{name}, review your pending pre-authorizations and verify package codes today.'},
    {'title': 'Accuracy Matters', 'body': 'Good morning {name}! Matching the right package code saves time during audits.'},
    {'title': 'Daily Reference', 'body': '{name}, use MediPackages as your go-to reference for PMJAY package details.'},
    // Motivational / Productivity
    {'title': 'You\'re Making a Difference 💙', 'body': '{name}, every accurate package selection helps a patient get the care they deserve.'},
    {'title': 'Efficiency Boost', 'body': 'Hi {name}. A well-prepared claim today means faster approvals tomorrow.'},
    {'title': 'Keep Going Strong 💪', 'body': '{name}, your dedication to accuracy ensures smooth hospital operations.'},
    {'title': 'One Step Ahead', 'body': 'Good morning {name}. Stay updated with the latest scheme changes and package revisions.'},
    {'title': 'Pro Tip 🎯', 'body': '{name}, bookmark your most-used packages for quick access anytime.'},
    // Feature Discovery
    {'title': 'Did You Know? 💡', 'body': '{name}, you can search packages by procedure name, disease, or even symptoms.'},
    {'title': 'Interactive Search', 'body': 'Hi {name}! Try the step-by-step interactive search for complex multi-package cases.'},
    {'title': 'Cart Feature 🛒', 'body': '{name}, add multiple packages to your cart and review combinations before submitting.'},
    {'title': 'Quick Lookup', 'body': 'Good morning {name}. Search by package code for instant results — try it today!'},
    {'title': 'AI Assistant Ready', 'body': '{name}, let MediPackages AI suggest the best package combinations for any case.'},
    // Clinical Context
    {'title': 'Clinical Tip', 'body': '{name}, surgical packages (rate > ₹0) and medical management (rate = ₹0) cannot be combined.'},
    {'title': 'Implant Packages', 'body': 'Hi {name}. Implant packages auto-appear with procedures that require them — Rule 4.'},
    {'title': 'Extended LOS', 'body': '{name}, Extended Length of Stay add-ons can only be booked alongside a surgery package.'},
    {'title': 'Specialty Match', 'body': 'Good morning {name}. Always verify the package specialty matches the treating department.'},
    {'title': 'Combination Check', 'body': '{name}, use the AI validator to check if your package combination follows MAA Yojana rules.'},
  ];

  static const List<Map<String, String>> _weekendMessages = [
    {'title': 'Weekend Mode 🌤️', 'body': 'Hi {name}! Take it easy but stay sharp — your reference catalog is always available.'},
    {'title': 'Quick Catch-Up', 'body': '{name}, a quick weekend review of package updates can save time on Monday.'},
    {'title': 'Ready When You Are', 'body': 'Good morning {name}. MediPackages is here whenever you need a quick reference.'},
    {'title': 'Recharge & Review', 'body': 'Hi {name}! Use today to familiarize yourself with any new package categories.'},
    {'title': 'Weekend Prep ☕', 'body': '{name}, organize your frequently used packages for a smoother workflow next week.'},
    {'title': 'Stay Connected', 'body': 'Good morning {name}. Even on weekends, accurate package data is just a tap away.'},
    {'title': 'Weekend Insight', 'body': '{name}, explore robotic surgery packages and their unique codes this weekend.'},
    {'title': 'Knowledge Boost', 'body': 'Hi {name}! Brush up on package stratification rules — it pays off during claims.'},
    {'title': 'Ahead of the Curve', 'body': '{name}, hospitals that double-check codes on weekends have fewer audit flags.'},
    {'title': 'Relax & Learn', 'body': 'Good morning {name}. Review add-on package rules while you enjoy your weekend.'},
  ];

  static const List<Map<String, String>> _holidayMessages = [
    {'title': 'Happy Holiday, {name}! 🎉', 'body': 'Enjoy the day! Your package reference is ready whenever you need it.'},
    {'title': 'Festival Greetings! 🪔', 'body': 'Wishing you a wonderful holiday, {name}. Take a break — MediPackages will be here.'},
    {'title': 'Holiday Vibes 🎊', 'body': 'Hi {name}! Celebrate today and come back refreshed for better claim accuracy.'},
    {'title': 'Warm Wishes, {name}! 🌟', 'body': 'Enjoy this holiday. A quick package review later can keep you ahead.'},
    {'title': 'Celebrate & Rest 🎆', 'body': '{name}, take the day off! Your saved packages and carts are safe and sound.'},
    {'title': 'Happy Holidays! 🎁', 'body': 'Hi {name}! Wishing you joy today. MediPackages is always ready when you return.'},
    {'title': 'Festive Break 🌺', 'body': '{name}, enjoy the celebration! Accurate package selections await you tomorrow.'},
    {'title': 'Holiday Tip ✨', 'body': 'Happy holiday, {name}! Did you know the app works offline for basic references?'},
  ];

  static const List<Map<String, String>> _subscriptionPromoMessages = [
    {'title': 'Unlock MediPackages Pro 🚀', 'body': '{name}, get unlimited smart searches, OCR invoice scanner, and PDF exports. Upgrade today!'},
    {'title': 'Level Up Your PMJAY Billing 💼', 'body': '{name}, upgrade to Pro for real-time scheme validation and advanced case combination tools.'},
    {'title': 'Need Offline Support or PDF Export? 🩺', 'body': 'MediPackages Pro unlocks direct PDF sharing and priority AI case configuration. Upgrade now, {name}!'},
    {'title': 'Go Pro for Advanced Cases ⚡', 'body': 'Pro users get real-time validation and PDF sharing. Tap to upgrade, {name}.'},
    {'title': 'Verify Claims Instantly ✅', 'body': '{name}, use the AI-guided interactive flow with full Pro benefits. Try it now!'},
  ];

  /// Deterministic message selector — ensures different message per user per day
  Map<String, String> _selectMessage(String fullName, DateTime date, {bool isPro = false, int indexOffset = 0}) {
    // Day of year (1-366) ensures daily rotation
    final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays + 1;
    // Combine with user's name hash for per-user variation
    final seed = (dayOfYear + fullName.hashCode).abs();

    List<Map<String, String>> pool;
    // Inject subscription promotions for non-Pro users on specific days (e.g. indexOffset == 2 or 5)
    if (!isPro && (indexOffset == 2 || indexOffset == 5)) {
      pool = _subscriptionPromoMessages;
    } else if (_isHoliday(date)) {
      pool = _holidayMessages;
    } else if (date.weekday == DateTime.saturday) {
      pool = _weekendMessages;
    } else {
      pool = _weekdayMessages;
    }

    final index = seed % pool.length;
    final template = pool[index];

    return {
      'title': template['title']!.replaceAll('{name}', fullName),
      'body': template['body']!.replaceAll('{name}', fullName),
    };
  }

  Future<void> initialize() async {
    if (kIsWeb) {
      // Web: Use FCM for push notifications + browser Notification API
      await _initializeWeb();
      return;
    }
    tz.initializeTimeZones();

    // Initialize local notifications
    const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('not_icon');
    final DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      notificationCategories: [
        DarwinNotificationCategory(
          'daily_motivation_category',
          actions: [
            DarwinNotificationAction.plain('search_action', 'Search Code', options: {DarwinNotificationActionOption.foreground}),
            DarwinNotificationAction.plain('dismiss_action', 'Dismiss'),
          ],
        ),
      ],
    );
    final InitializationSettings initSettings = InitializationSettings(android: androidSettings, iOS: iosSettings);
    
    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        AppLogger.log("Notification action tapped: id=${response.id}, actionId=${response.actionId}, payload=${response.payload}");
      },
    );

    // Request permissions
    await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (defaultTargetPlatform == TargetPlatform.android) {
      await _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _localNotifications.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    // Configure foreground FCM message handler
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle notification taps when app was in background
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Handle notification tap that launched a terminated app
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(initialMessage);
    }

    // Log FCM token on startup for testing
    final token = await getFcmToken();
    AppLogger.log('🔔 FCM Token: $token');
  }

  /// Web-specific initialization for FCM and browser notifications
  Future<void> _initializeWeb() async {
    try {
      // Request permission for Web push notifications explicitly
      NotificationSettings settings = await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      
      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        AppLogger.log('Web notification permission granted.');
      } else {
        AppLogger.log('Web notification permission denied.');
      }

      // Listen for foreground FCM messages on web
      FirebaseMessaging.onMessage.listen(_handleWebForegroundMessage);

      // Handle notification taps when web app was in background tab
      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

      // Handle notification tap that launched the web app
      final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
      if (initialMessage != null) {
        _handleNotificationTap(initialMessage);
      }

      // Log FCM token on startup for testing
      final token = await getFcmToken();
      if (token != null) {
        AppLogger.log('🔔 Web FCM Token: $token');
      }
    } catch (e) {
      AppLogger.log('Web notification init error: $e');
    }
  }

  /// Handle foreground FCM messages on web.
  /// Note: FCM SDK on web automatically displays browser notifications 
  /// for messages with a notification payload. This handler is for
  /// any additional custom logic (e.g. updating UI badges).
  void _handleWebForegroundMessage(RemoteMessage message) {
    if (!kIsWeb) return;
    final notification = message.notification;
    if (notification == null) return;
    AppLogger.log('Web foreground notification: ${notification.title}');
    // FCM handles the browser notification display automatically.
    // Add any in-app UI updates here if needed.
  }

  /// Handle foreground FCM messages on native (Android + iOS).
  /// Shows a local notification so the user sees it while the app is open.
  void _handleForegroundMessage(RemoteMessage message) {
    if (message.notification != null) {
      _showLocalNotification(
        id: message.messageId.hashCode,
        title: message.notification!.title ?? '',
        body: message.notification!.body ?? '',
      );
    }
  }

  /// Handle user tapping a notification that arrived while app was in background/terminated.
  void _handleNotificationTap(RemoteMessage message) {
    AppLogger.log('🔔 Notification tapped: ${message.notification?.title ?? message.data.toString()}');
    // Navigate or perform action based on message.data here if needed.
    // e.g. if (message.data['screen'] == 'settings') { ... }
  }

  Future<void> _showLocalNotification({required int id, required String title, required String body}) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'admin_push_channel',
      'Admin Notifications',
      importance: Importance.max,
      priority: Priority.high,
      icon: 'not_icon',
      largeIcon: DrawableResourceAndroidBitmap('app_icon'),
      color: Color(0xFF0052D4),
    );
    const NotificationDetails details = NotificationDetails(android: androidDetails, iOS: DarwinNotificationDetails());
    await _localNotifications.show(id: id, title: title, body: body, notificationDetails: details);
  }

  Future<void> scheduleDailyMotivation(String fullName, {bool isPro = false}) async {
    // Schedule notifications for the next 7 days in advance
    final location = tz.getLocation('Asia/Kolkata');
    final now = tz.TZDateTime.now(location);

    final int daysOffset = (now.hour >= 10) ? 1 : 0;

    for (int i = 0; i < 7; i++) {
        final scheduleTime = tz.TZDateTime(location, now.year, now.month, now.day, 10, 0).add(Duration(days: i + daysOffset));
        
        // Skip Sundays
        if (scheduleTime.weekday == DateTime.sunday) continue;

        // Smart message selection — different per user, per day
        final message = _selectMessage(fullName, scheduleTime, isPro: isPro, indexOffset: i);

        await _localNotifications.zonedSchedule(
            id: scheduleTime.weekday + (i * 10), // Unique ID per scheduled day
            title: message['title']!,
            body: message['body']!,
            scheduledDate: scheduleTime,
            notificationDetails: const NotificationDetails(
                android: AndroidNotificationDetails(
                    'daily_motivation',
                    'Daily Motivation',
                    importance: Importance.max,
                    priority: Priority.high,
                    icon: 'not_icon',
                    largeIcon: DrawableResourceAndroidBitmap('app_icon'),
                    color: Color(0xFF0052D4),
                    actions: <AndroidNotificationAction>[
                      AndroidNotificationAction('search_action', 'Search Code', showsUserInterface: true),
                      AndroidNotificationAction('dismiss_action', 'Dismiss'),
                    ],
                ),
                iOS: DarwinNotificationDetails(
                    presentAlert: true,
                    presentBadge: true,
                    presentSound: true,
                    categoryIdentifier: 'daily_motivation_category',
                ),
            ),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
    }
  }

  Future<String?> getFcmToken() async {
    try {
      if (kIsWeb) {
        // Web requires VAPID key for FCM token
        // Replace with your actual VAPID key from Firebase Console
        return await _firebaseMessaging.getToken(
          vapidKey: 'BE1XA6F3l6XExOgiG5TUC58vdhlks5ChcDL926tWix-2PxPmhzjh58GXiV4hDJ1daZvgOiZKuPeJG3r8aoFxriU',
        );
      }
      return await _firebaseMessaging.getToken();
    } catch (e) {
      AppLogger.log('Error getting FCM token: $e');
      return null;
    }
  }
}
