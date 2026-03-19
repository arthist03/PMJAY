import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/ocr_provider.dart';
import '../utils/ocr_theme.dart';
import '../utils/ocr_animations.dart';
import '../widgets/scanning_animation.dart';
import 'ocr_result_screen.dart';
import 'ocr_page_detail_screen.dart';

class OcrProcessingScreen extends StatefulWidget {
  const OcrProcessingScreen({Key? key}) : super(key: key);

  @override
  State<OcrProcessingScreen> createState() => _OcrProcessingScreenState();
}

class _OcrProcessingScreenState extends State<OcrProcessingScreen> {
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<OcrProvider>().processAll();
    });
  }

  void _handleCompletion() {
    if (!mounted || _isNavigating) return;
    final provider = context.read<OcrProvider>();
    _isNavigating = true;
    HapticFeedback.heavyImpact();

    // If there is a successful result, go directly to its summary instead of the list screen
    if (provider.results.isNotEmpty && provider.successCount > 0) {
      final firstSuccess = provider.results.firstWhere((r) => r.hasExtractedData || r.isPendingReview, orElse: () => provider.results.first);
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => ChangeNotifierProvider.value(
            value: provider,
            child: OcrPageDetailScreen(result: firstSuccess, provider: provider),
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => ChangeNotifierProvider.value(
            value: provider,
            child: const OcrResultScreen(),
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        final shouldCancel = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: OcrTheme.bgSecondary(context),
            title: Text('Cancel Scan?', style: OcrTheme.headline(context).copyWith(fontSize: 18)),
            content: Text('Are you sure you want to cancel the current scanning process?', style: OcrTheme.body(context)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text('NO', style: OcrTheme.tag(context)),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text('YES', style: OcrTheme.tag(context)),
              ),
            ],
          ),
        );
        if (shouldCancel == true && context.mounted) {
          context.read<OcrProvider>().reset();
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        }
      },
      child: Scaffold(
        backgroundColor: OcrTheme.bgPrimary(context),
        body: Consumer<OcrProvider>(
          builder: (context, provider, child) {
            // Watch for completion to trigger navigation
            if (provider.state == OcrState.complete) {
              WidgetsBinding.instance.addPostFrameCallback((_) => _handleCompletion());
            }

            if (provider.state == OcrState.error) {
              return _buildErrorState(context, provider);
            }

            return Center(
              child: ScanningAnimation(
                currentPage: provider.currentPage,
                totalPages: provider.totalPages,
                progress: provider.progress,
                pipelineStatus: provider.pipelineStatus,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, OcrProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: OcrTheme.textSecondary(context), width: 2),
                color: OcrTheme.bgSecondary(context),
              ),
              child: Icon(Icons.error_outline, color: OcrTheme.textPrimary(context), size: 40),
            ),
            const SizedBox(height: 24),
            Text('Scanning Failed', style: OcrTheme.headline(context)),
            const SizedBox(height: 8),
            Text(
              provider.error ?? 'An unknown error occurred',
              textAlign: TextAlign.center,
              style: OcrTheme.body(context),
            ),
            const SizedBox(height: 32),
            TapScale(
              onTap: () {
                provider.reset();
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  // Fallback if somehow stack is empty
                  Navigator.of(context).pushReplacementNamed('/');
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                decoration: BoxDecoration(
                  color: OcrTheme.accent(context),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  'GO BACK',
                  style: OcrTheme.tag(context).copyWith(
                    color: OcrTheme.accentReversed(context),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
