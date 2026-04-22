import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  // 2026 Central Govt Holidays
  final List<DateTime> _holidays2026 = [
    DateTime(2026, 1, 26),  // Republic Day
    DateTime(2026, 3, 3),   // Holi
    DateTime(2026, 3, 20),  // Id-ul-Fitr
    DateTime(2026, 4, 1),   // Mahavir Jayanti
    DateTime(2026, 4, 3),   // Good Friday
    DateTime(2026, 5, 1),   // Buddha Purnima
    DateTime(2026, 5, 27),  // Id-uz-Zuha
    DateTime(2026, 6, 25),  // Muharram
    DateTime(2026, 8, 15),  // Independence Day
    DateTime(2026, 10, 2),  // Mahatma Gandhi Birthday
    DateTime(2026, 10, 18), // Dussehra
    DateTime(2026, 11, 8),  // Diwali
    DateTime(2026, 11, 24), // Guru Nanak Birthday
    DateTime(2026, 12, 25), // Christmas Day
  ];

  bool _isHoliday(DateTime date) {
    return _holidays2026.any((h) => h.year == date.year && h.month == date.month && h.day == date.day);
  }

  Future<void> initialize() async {
    // Web: skip local notification setup (FCM works differently on web)
    if (kIsWeb) return;
    tz.initializeTimeZones();

    // Initialize local notifications
    const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('not_icon');
    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const InitializationSettings initSettings = InitializationSettings(android: androidSettings, iOS: iosSettings);
    
    await _localNotifications.initialize(settings: initSettings);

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
  }

  void _handleForegroundMessage(RemoteMessage message) {
    if (message.notification != null && defaultTargetPlatform == TargetPlatform.android) {
      _showLocalNotification(
        id: message.messageId.hashCode,
        title: message.notification!.title ?? '',
        body: message.notification!.body ?? '',
      );
    }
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

  Future<void> scheduleDailyMotivation(String fullName) async {
    // We schedule notifications for the next 7 days in advance
    final location = tz.getLocation('Asia/Kolkata');
    final now = tz.TZDateTime.now(location);

    final int daysOffset = (now.hour >= 10) ? 1 : 0;

    for (int i = 0; i < 7; i++) {
        final scheduleTime = tz.TZDateTime(location, now.year, now.month, now.day, 10, 0).add(Duration(days: i + daysOffset));
        
        // Skip Sundays
        if (scheduleTime.weekday == DateTime.sunday) continue;

        String title = '';
        String body = '';

        switch (scheduleTime.weekday) {
            case DateTime.monday:
                title = 'Weekly Kickoff';
                body = 'Good morning $fullName. Start your week with clear and accurate package information.';
                break;
            case DateTime.tuesday:
                title = 'Stay Updated';
                body = 'Hello $fullName. Review the latest scheme packages and reference data today.';
                break;
            case DateTime.wednesday:
                title = 'Mid-week Check-in';
                body = 'Hi $fullName. Ensure your package searches are accurate and up to date.';
                break;
            case DateTime.thursday:
                title = 'Smart Search Ready';
                body = 'Good morning $fullName. Make the most of AI-powered package discovery today.';
                break;
            case DateTime.friday:
                title = 'Weekend Prep';
                body = 'Hello $fullName. Wrap up your package requirements smoothly before the weekend.';
                break;
            case DateTime.saturday:
                title = 'Quick Review';
                body = 'Hi $fullName. Access critical package info quickly, even on the weekend.';
                break;
            default:
                title = 'MediPackages';
                body = 'Good morning $fullName. MediPackages is ready for your reference lookups today.';
        }

        if (_isHoliday(scheduleTime)) {
            title = 'Happy Holidays, $fullName! 🎉';
            body = 'Take some time to review your package reference goals today while you relax.';
        }

        await _localNotifications.zonedSchedule(
            id: scheduleTime.weekday, // Use weekday as ID so it overwrites correctly
            title: title,
            body: body,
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
                ),
                iOS: DarwinNotificationDetails(
                    presentAlert: true,
                    presentBadge: true,
                    presentSound: true,
                ),
            ),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
    }
  }

  Future<String?> getFcmToken() async {
    try {
      return await _firebaseMessaging.getToken();
    } catch (e) {
      debugPrint('Error getting FCM token: $e');
      return null;
    }
  }
}
