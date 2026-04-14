import 'package:http/http.dart' as http;

// Conditional import: uses web stub on web, native on everything else
import 'dev_http_client_native.dart'
    if (dart.library.html) 'dev_http_client_web.dart';

/// Custom HTTP client for development with ngrok.
/// On web: returns a standard http.Client (no dart:io dependency).
/// On native: returns an IOClient with ngrok SSL bypass.
class DevHttpClient {
  static http.Client createClient() => createPlatformClient();
}
