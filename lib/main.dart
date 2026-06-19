  import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart';
import 'dart:ui';
import 'package:flutter/services.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'screens/settings_screen.dart';
import 'services/data_service.dart';
import 'services/auth_service.dart';
import 'services/feedback_service.dart';
import 'services/cart_service.dart';
import 'services/smart_search_service.dart';
import 'services/intelligence_cache.dart';

import 'providers/theme_provider.dart';

import 'services/notification_service.dart';
import 'security/security_manager.dart'; // [SECURITY] Import SecurityManager
import 'utils/responsive_utils.dart';
import 'services/funnel_analytics_service.dart';
import 'utils/app_logger.dart';
import 'widgets/error_boundary.dart';
import 'widgets/offline_banner.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Show a local notification with the full brand icon so ALL users see it,
  // regardless of whether the app is in foreground, background, or terminated.
  final title = message.data['title'] ?? message.notification?.title ?? '';
  final body  = message.data['body']  ?? message.notification?.body  ?? '';
  if (title.isEmpty && body.isEmpty) return;

  // IMPORTANT: If the message has a notification payload, Android and iOS will 
  // automatically display it when in the background. We return early to prevent 
  // flutter_local_notifications from creating a duplicate.
  if (message.notification != null) return;


  final plugin = FlutterLocalNotificationsPlugin();
  const androidInit = AndroidInitializationSettings('not_icon');
  const iosInit = DarwinInitializationSettings();
  await plugin.initialize(settings: const InitializationSettings(android: androidInit, iOS: iosInit));

  const details = NotificationDetails(
    android: AndroidNotificationDetails(
      'admin_push_channel',
      'Admin Notifications',
      importance: Importance.max,
      priority: Priority.high,
      icon: 'not_icon',
      largeIcon: DrawableResourceAndroidBitmap('app_icon'),
      color: Color(0xFF0052D4),
    ),
  );
  await plugin.show(
    id: message.messageId?.hashCode ?? 0,
    title: title,
    body: body,
    notificationDetails: details,
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Edge-to-edge: paint behind the status bar to eliminate white band.
  // Applied on ALL platforms so the app content extends seamlessly behind
  // the translucent status bar (PWA on iOS/Android and native).
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,   // dark icons on Android
    statusBarBrightness: Brightness.dark,         // light icons on iOS
    systemNavigationBarColor: Colors.transparent, // transparent nav bar
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarDividerColor: Colors.transparent,
  ));
  
  // On web, skip loading env file entirely to prevent browser 404s
  if (!kIsWeb) {
    try {
      await dotenv.load(fileName: "env.txt");
    } catch (e) {
      AppLogger.log('⚠️ env.txt file not found — using defaults: $e');
    }
  }

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  
  // [PRODUCTION] Route all fatal/non-fatal Flutter errors to Crashlytics (native only)
  FlutterError.onError = (FlutterErrorDetails details) {
    debugPrint('🚨 FLUTTER ERROR: ${details.exception}');
    debugPrint('Stack trace:\n${details.stack}');
    if (!kIsWeb) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    }
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('🚨 PLATFORM ERROR: $error');
    debugPrint('Stack trace:\n$stack');
    if (!kIsWeb) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    }
    return true;
  };
  
  // [SECURITY] and [NOTIFICATIONS] initialization
  // Run these tasks in parallel to speed up app startup
  final initTasks = <Future<void>>[];
  initTasks.add(SecurityManager.initialize());
  
  // Initialize analytics session tracking
  FunnelAnalyticsService.initialize();

  // Initialize offline intelligence cache
  initTasks.add(IntelligenceCache.initialize());

  // Background messaging — native only (web uses service worker)
  if (!kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  }

  // Initialize NotificationService on ALL platforms:
  // - Native: sets up local notifications + FCM foreground listener
  // - Web: sets up FCM permission + foreground message listener
  initTasks.add(NotificationService().initialize());

  await Future.wait(initTasks);

  if (!kIsWeb) {

    // iOS: Show notification banners natively even when app is in the foreground
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }


  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ErrorBoundary(
      child: MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DataService()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => CartService()..loadCarts()),
        ChangeNotifierProvider(create: (_) => SmartSearchService()),
        Provider(create: (_) => FeedbackService()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: 'MediPackages',
            debugShowCheckedModeBanner: false,
            // Enable drag scrolling with mouse on web
            scrollBehavior: kIsWeb ? WebScrollBehavior() : null,
            // LIGHT THEME
            theme: ThemeData(
              brightness: Brightness.light,
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF0080FF), // AIIMS Blue
                primary: const Color(0xFF0080FF),
                onPrimary: Colors.white,
                secondary: const Color(0xFF009C46), // Accent Green
                surface: Colors.white,
                background: const Color(0xFFF5F8FF), // Pale Blue Tint
                onBackground: const Color(0xFF1E293B), // Dark Slate Text
                onSurface: const Color(0xFF1E293B),
              ),
              useMaterial3: true,
              fontFamily: 'Roboto',
              scaffoldBackgroundColor: const Color(0xFFF5F8FF),
              cardTheme: CardThemeData(
                color: Colors.white,
                elevation: 0, // Flat premium look
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.grey.withValues(alpha: 0.1)),
                ),
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF0080FF), 
                foregroundColor: Colors.white,
                elevation: 0,
                centerTitle: false,
                iconTheme: IconThemeData(color: Colors.white),
              ),
              inputDecorationTheme: InputDecorationTheme(
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF0080FF), width: 1.5),
                ),
                hintStyle: const TextStyle(color: Colors.grey),
              ),
              iconTheme: const IconThemeData(color: Color(0xFF64748B)),
              dividerColor: Colors.grey.shade200,
            ),
            
            // DARK THEME
            darkTheme: ThemeData(
              brightness: Brightness.dark,
              colorScheme: const ColorScheme.dark(
                primary: Color(0xFF3B82F6), // Lighter Blue for Dark Mode
                onPrimary: Colors.white,
                secondary: Color(0xFF10B981), // Lighter Green
                surface: Color(0xFF1E293B), // Light Grey Text
                onSurface: Color(0xFFE2E8F0),
                error: Color(0xFFEF4444),
              ),
              useMaterial3: true,
              fontFamily: 'Roboto',
              scaffoldBackgroundColor: const Color(0xFF0F172A),
              cardTheme: CardThemeData(
                color: const Color(0xFF1E293B),
                elevation: 0,
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
                ),
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF0F172A), 
                foregroundColor: Colors.white,
                elevation: 0,
                centerTitle: false,
                iconTheme: IconThemeData(color: Colors.white),
              ),
              inputDecorationTheme: InputDecorationTheme(
                filled: true,
                fillColor: const Color(0xFF1E293B),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 1.5),
                ),
                hintStyle: TextStyle(color: Colors.grey.shade500),
              ),
              iconTheme: const IconThemeData(color: Color(0xFF94A3B8)),
              dividerColor: Colors.white.withValues(alpha: 0.1),
              textButtonTheme: TextButtonThemeData(
                style: TextButton.styleFrom(foregroundColor: const Color(0xFF3B82F6)),
              ),
            ),
            themeMode: themeProvider.themeMode,
            builder: (context, child) {
              return OfflineBanner(
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: const SplashScreen(),
            routes: {
              '/settings': (context) => const SettingsScreen(),
            },
          );
        },
      ),
    ),
    );
  }
}

