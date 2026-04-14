import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// Native implementation — uses dart:io for SSL bypass on ngrok
http.Client createPlatformClient() {
  final ioClient = HttpClient()
    ..badCertificateCallback = (X509Certificate cert, String host, int port) {
      return host.contains('ngrok') || host.contains('loca.lt');
    };
  return IOClient(ioClient);
}
