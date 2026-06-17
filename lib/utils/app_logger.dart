import 'package:flutter/foundation.dart';

class AppLogger {
  static const bool _enabled = kDebugMode;

  static void log(String message) {
    if (_enabled) {
      debugPrint(message);
    }
  }

  // Optional: add more methods like error, warn if needed in the future
  static void error(String message, [dynamic error, StackTrace? stackTrace]) {
    if (_enabled) {
      debugPrint('🛑 ERROR: $message');
      if (error != null) debugPrint('Error details: $error');
      if (stackTrace != null) debugPrint('StackTrace: $stackTrace');
    }
  }
}
