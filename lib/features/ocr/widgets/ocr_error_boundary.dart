import 'package:flutter/material.dart';
import '../utils/ocr_theme.dart';
import 'package:provider/provider.dart';
import '../providers/ocr_provider.dart';
import '../../../utils/app_logger.dart';

class OcrErrorBoundary extends StatefulWidget {
  final Widget child;

  const OcrErrorBoundary({Key? key, required this.child}) : super(key: key);

  @override
  State<OcrErrorBoundary> createState() => _OcrErrorBoundaryState();
}

class _OcrErrorBoundaryState extends State<OcrErrorBoundary> {
  Object? _error;
  StackTrace? _stackTrace;

  @override
  void initState() {
    super.initState();
    // Catch errors during build or layout
    FlutterError.onError = (FlutterErrorDetails details) {
      AppLogger.log('OCR Caught FlutterError: ${details.exception}\n${details.stack}');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _error = details.exception;
            _stackTrace = details.stack;
          });
        }
      });
    };
  }

  void _resetError() {
    setState(() {
      _error = null;
      _stackTrace = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        backgroundColor: OcrTheme.bgPrimary(context),
        appBar: AppBar(
          backgroundColor: OcrTheme.bgPrimary(context),
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.close, color: OcrTheme.textPrimary(context)),
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
          ),
          title: Text('OCRScanner Error', style: OcrTheme.headline(context).copyWith(fontSize: 18)),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.warning_amber_rounded, size: 64, color: OcrTheme.textSecondary(context)),
                const SizedBox(height: 24),
                Text('Something went wrong', style: OcrTheme.headline(context)),
                const SizedBox(height: 12),
                Text(
                  'The scanner encountered an unexpected error. Your app is safe.',
                  textAlign: TextAlign.center,
                  style: OcrTheme.body(context),
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  style: OcrTheme.primaryButtonStyle(context),
                  onPressed: () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    }
                  },
                  child: const Text('GO BACK TO APP'),
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  style: OcrTheme.ghostButtonStyle(context),
                  onPressed: _resetError,
                  child: const Text('TRY AGAIN'),
                ),
                const SizedBox(height: 48),
                ExpansionTile(
                  title: Text('Error Details', style: OcrTheme.tag(context)),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: OcrTheme.bgSecondary(context),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$_error\n\n$_stackTrace',
                        style: OcrTheme.mono(context).copyWith(fontSize: 10),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Builder catches errors from descendants
    return Builder(
      builder: (BuildContext childContext) {
        try {
          return widget.child;
        } catch (e, stack) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _error == null) {
              setState(() {
                _error = e;
                _stackTrace = stack;
              });
            }
          });
          return Material(
            child: Container(
              color: OcrTheme.bgPrimary(childContext),
              child: Center(
                child: Icon(Icons.error_outline, color: OcrTheme.textSecondary(childContext), size: 48),
              ),
            ),
          );
        }
      },
    );
  }
}
