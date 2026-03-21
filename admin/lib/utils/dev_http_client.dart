import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// Custom HTTP client for development with ngrok
/// Bypasses SSL verification for ngrok domains
class DevHttpClient {
  static http.Client createClient() {
    // Create HTTP client that accepts ngrok certificates
    final ioClient = HttpClient()
      ..badCertificateCallback = (X509Certificate cert, String host, int port) {
        // Accept certificates for ngrok domains during development
        // WARNING: Only use for development/testing!
        return host.contains('ngrok') || host.contains('loca.lt');
      };

    return IOClient(ioClient);
  }
}
