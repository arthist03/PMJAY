import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../utils/share_utils.dart';

import '../providers/ocr_provider.dart';
import '../utils/ocr_theme.dart';
import '../utils/ocr_animations.dart';
import '../widgets/scanned_page_card.dart';
import 'ocr_page_detail_screen.dart';

class OcrResultScreen extends StatefulWidget {
  const OcrResultScreen({super.key});

  @override
  State<OcrResultScreen> createState() => _OcrResultScreenState();
}

class _OcrResultScreenState extends State<OcrResultScreen> {
  bool _isCopied = false;

  void _handleCopyAll(BuildContext context, OcrProvider provider) {
    if (provider.allText.isEmpty) return;

    ShareUtils.copyToClipboard(context, provider.allText, snackMessage: 'OCR text copied to clipboard');
    HapticFeedback.lightImpact();

    setState(() => _isCopied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _isCopied = false);
    });
  }

  void _handleShareAll(OcrProvider provider) {
    if (provider.allText.isEmpty) return;
    ShareUtils.shareText(provider.allText, subject: 'OCR Scanned Document');
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<OcrProvider>(
      builder: (context, provider, child) {
        return Scaffold(
          backgroundColor: OcrTheme.bgPrimary(context),
          appBar: AppBar(
            backgroundColor: OcrTheme.bgPrimary(context),
            elevation: 0,
            iconTheme: IconThemeData(color: OcrTheme.textPrimary(context)),
            centerTitle: true,
            title: Text('Scan Results', style: OcrTheme.headline(context).copyWith(fontSize: 18)),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
            ),
            actions: [
              IconButton(
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                  child: Icon(
                    _isCopied ? Icons.check : Icons.copy_outlined,
                    key: ValueKey(_isCopied),
                  ),
                ),
                onPressed: () => _handleCopyAll(context, provider),
              ),
              IconButton(
                icon: const Icon(Icons.share_outlined),
                onPressed: () => _handleShareAll(provider),
              ),
            ],
          ),
          body: Column(
            children: [
              _buildStatsBanner(context, provider),
              if (provider.successCount == 0 && provider.results.isNotEmpty)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, size: 64, color: OcrTheme.textSecondary(context)),
                        const SizedBox(height: 16),
                        Text('No pages could be scanned', style: OcrTheme.headline(context)),
                        const SizedBox(height: 8),
                        Text('All captured pages failed to process.', style: OcrTheme.body(context)),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          style: OcrTheme.primaryButtonStyle(context),
                          onPressed: () {
                            provider.reset();
                            Navigator.popUntil(context, (route) => route.isFirst);
                          },
                          child: const Text('GO BACK'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: provider.results.length,
                    itemBuilder: (context, index) {
                      final result = provider.results[index];
                      return StaggeredFadeSlide(
                        index: index + 1,
                        slideOffset: const Offset(0.1, 0),
                        child: ScannedPageCard(
                          result: result,
                          onTap: () {
                            Navigator.push(
                              context,
                              PageRouteBuilder(
                                pageBuilder: (context, animation, secondaryAnimation) => OcrPageDetailScreen(result: result, provider: provider),
                                transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                  return FadeTransition(opacity: animation, child: child);
                                },
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatsBanner(BuildContext context, OcrProvider provider) {
    // Count extracted medical fields across all pages
    int medicalPages = provider.results.where((r) => r.hasExtractedData).length;

    return StaggeredFadeSlide(
      index: 0,
      slideOffset: const Offset(0, -0.1),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        decoration: BoxDecoration(
          color: OcrTheme.bgSecondary(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: OcrTheme.border(context), width: 0.5),
        ),
        child: Row(
          children: [
            _buildStatItem(context, 'PAGES', provider.results.length, Icons.description_outlined),
            Container(width: 0.5, height: 40, color: OcrTheme.border(context)),
            _buildStatItem(context, 'SUCCESS', provider.successCount, Icons.check_circle_outline),
            Container(width: 0.5, height: 40, color: OcrTheme.border(context)),
            _buildStatItem(context, 'MEDICAL', medicalPages, Icons.local_hospital_outlined),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(BuildContext context, String label, int value, IconData icon) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Icon(icon, size: 20, color: OcrTheme.textSecondary(context)),
            const SizedBox(height: 8),
            AnimatedCounter(
              value: value,
              style: OcrTheme.headline(context).copyWith(fontSize: 20),
            ),
            const SizedBox(height: 4),
            Text(label, style: OcrTheme.tag(context).copyWith(fontSize: 10)),
          ],
        ),
      ),
    );
  }
}
