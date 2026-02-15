import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file_plus/open_file_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class UpdateService {
  static final Dio _dio = Dio();

  /// Checks for update and returns details if available, else null.
  static Future<Map<String, dynamic>?> checkForUpdate() async {
    try {
      // 1. Get current app version
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;

      // 2. Fetch config from Firestore
      final doc = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('deploy_config')
          .get();

      if (!doc.exists) return null;

      final data = doc.data()!;
      final latestVersion = data['android_version'] as String;
      final forceUpdate = data['force_update'] as bool? ?? false;
      final apkUrl = data['apk_url'] as String;
      final releaseNotes = data['release_notes'] as String? ?? 'New version available';

      // 3. Compare versions
      if (_isNewerVersion(currentVersion, latestVersion)) {
        return {
          'latestVersion': latestVersion,
          'forceUpdate': forceUpdate,
          'apkUrl': apkUrl,
          'releaseNotes': releaseNotes,
        };
      }
    } catch (e) {
      debugPrint('Error checking for update: $e');
    }
    return null;
  }

  /// Returns true if [online] is greater than [current]
  static bool _isNewerVersion(String current, String online) {
    try {
      final cParts = current.split('.').map(int.parse).toList();
      final oParts = online.split('.').map(int.parse).toList();
      
      for (int i = 0; i < 3; i++) {
        final c = i < cParts.length ? cParts[i] : 0;
        final o = i < oParts.length ? oParts[i] : 0;
        if (o > c) return true;
        if (o < c) return false;
      }
    } catch (_) {
      // If version format doesn't match, string comparison fallback (risky but mostly works)
      return online.compareTo(current) > 0;
    }
    return false;
  }

  /// Downloads and installs the APK
  static Future<void> downloadAndInstall(
      BuildContext context, String url, String version) async {
    
    // Request storage permission on Android < 10 (Scoped storage doesn't need it for own app dir)
    if (Platform.isAndroid) {
       // Check for install packages permission
       if (!await Permission.requestInstallPackages.isGranted) {
         final status = await Permission.requestInstallPackages.request();
         if (!status.isGranted) {
           if (context.mounted) {
             ScaffoldMessenger.of(context).showSnackBar(
               const SnackBar(content: Text('Permission required to install updates')),
             );
           }
           return;
         }
       }
    }

    try {
      // Show download dialog
      if (!context.mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => _DownloadProgressDialog(url: url, version: version),
      );
    } catch (e) {
      debugPrint('Error initiating download: $e');
    }
  }
}

class _DownloadProgressDialog extends StatefulWidget {
  final String url;
  final String version;

  const _DownloadProgressDialog({required this.url, required this.version});

  @override
  State<_DownloadProgressDialog> createState() => _DownloadProgressDialogState();
}

class _DownloadProgressDialogState extends State<_DownloadProgressDialog> {
  double _progress = 0.0;
  String _status = 'Starting download...';
  bool _downloading = true;
  String? _filePath;

  @override
  void initState() {
    super.initState();
    _startDownload();
  }

  Future<void> _startDownload() async {
    try {
      final dir = await getExternalStorageDirectory(); 
      // Use external storage to ensure installer can read it
      // Alternatively: getApplicationDocumentsDirectory() but might need FileProvider
      
      final savePath = '${dir!.path}/app-release-${widget.version}.apk';
      _filePath = savePath;

      await UpdateService._dio.download(
        widget.url,
        savePath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            setState(() {
              _progress = received / total;
              _status = 'Downloading... ${(received / 1024 / 1024).toStringAsFixed(1)} MB / ${(total / 1024 / 1024).toStringAsFixed(1)} MB';
            });
          }
        },
      );

      setState(() {
        _downloading = false;
        _status = 'Download Complete!';
      });

      _installApk();

    } catch (e) {
      setState(() {
        _downloading = false;
        _status = 'Error: $e';
      });
    }
  }

  Future<void> _installApk() async {
    if (_filePath != null) {
      final result = await OpenFile.open(_filePath!);
      if (result.type != ResultType.done) {
         setState(() {
           _status = 'Install failed: ${result.message}';
         });
      } else {
        // Close dialog if install launched successfully
        if (mounted) Navigator.pop(context); 
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Downloading Update'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LinearProgressIndicator(value: _progress),
          const SizedBox(height: 16),
          Text(_status, textAlign: TextAlign.center),
          if (!_downloading && _status.startsWith('Error'))
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context), 
                child: const Text('Close'),
              ),
            ),
           if (!_downloading && _status.startsWith('Install failed'))
             Padding(
              padding: const EdgeInsets.only(top: 10),
              child: ElevatedButton(
                onPressed: _installApk, 
                child: const Text('Retry Install'),
              ),
            ),
        ],
      ),
    );
  }
}
