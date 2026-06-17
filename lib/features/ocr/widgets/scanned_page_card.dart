import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../utils/share_utils.dart';
import '../models/ocr_result.dart';
import '../utils/ocr_theme.dart';
import '../utils/ocr_animations.dart';

class ScannedPageCard extends StatefulWidget {
  final OcrPageResult result;
  final VoidCallback onTap;

  const ScannedPageCard({
    super.key,
    required this.result,
    required this.onTap,
  });

  @override
  State<ScannedPageCard> createState() => _ScannedPageCardState();
}

class _ScannedPageCardState extends State<ScannedPageCard> {
  bool _isCopied = false;

  void _handleCopy() {
    Clipboard.setData(ClipboardData(text: ShareUtils.appendBranding(widget.result.structuredText)));
    HapticFeedback.lightImpact();
    setState(() => _isCopied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _isCopied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;

    return TapScale(
      scaleDown: 0.98,
      onTap: widget.onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: OcrTheme.cardDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            _buildHeader(context, result),
            Divider(height: 1, thickness: 0.5, color: OcrTheme.border(context)),

            // Body
            if (!result.isSuccess)
              _buildErrorBody(context, result)
            else if (result.hasExtractedData)
              _buildMedicalPreview(context, result)
            else
              _buildFallbackBody(context, result),

            Divider(height: 1, thickness: 0.5, color: OcrTheme.border(context)),

            // Footer
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Tap to view full details', style: OcrTheme.tag(context)),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_forward_ios, size: 12, color: OcrTheme.textPrimary(context)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, OcrPageResult result) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(
            result.isSuccess ? Icons.check_circle_outline : Icons.error_outline,
            color: result.isSuccess ? Colors.green : Colors.red,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text('Page ${result.pageIndex}', style: OcrTheme.tag(context)),
          if (result.hasExtractedData) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
              ),
              child: Text('MEDICAL', style: OcrTheme.tag(context).copyWith(fontSize: 9, color: Colors.green)),
            ),
          ],
          const Spacer(),
          GestureDetector(
            onTap: _handleCopy,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
              child: Icon(
                _isCopied ? Icons.check : Icons.copy_outlined,
                key: ValueKey(_isCopied),
                size: 20,
                color: OcrTheme.textSecondary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicalPreview(BuildContext context, OcrPageResult result) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Thumbnail
          Hero(
            tag: 'page_${result.pageIndex}',
            child: Container(
              width: 64,
              height: 88,
              decoration: BoxDecoration(
                color: OcrTheme.bgTertiary(context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: OcrTheme.border(context), width: 0.5),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.file(
                File(result.imagePath),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Center(
                  child: Icon(Icons.image_not_supported_outlined, color: OcrTheme.textTertiary(context)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Quick info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_hasValue(result.patientName))
                  _infoRow(context, Icons.person_outline, result.patientName!, isBold: true),
                if (_hasValue(result.doctorName))
                  _infoRow(context, Icons.medical_services_outlined, 'Dr. ${result.doctorName}'),
                if (_hasValue(result.diagnosis))
                  _infoRow(context, Icons.info_outline, result.diagnosis!),
                if (result.medications != null && result.medications!.isNotEmpty)
                  _infoRow(context, Icons.medication_outlined, '${result.medications!.length} medication(s)'),
                if (!_hasValue(result.patientName) && !_hasValue(result.doctorName) && !_hasValue(result.diagnosis))
                  Text('Data extracted — tap to view', style: OcrTheme.body(context).copyWith(fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackBody(BuildContext context, OcrPageResult result) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Hero(
            tag: 'page_${result.pageIndex}',
            child: Container(
              width: 64,
              height: 88,
              decoration: BoxDecoration(
                color: OcrTheme.bgTertiary(context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: OcrTheme.border(context), width: 0.5),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.file(
                File(result.imagePath),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Center(
                  child: Icon(Icons.image_not_supported_outlined, color: OcrTheme.textTertiary(context)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              result.fullText,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: OcrTheme.body(context).copyWith(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBody(BuildContext context, OcrPageResult result) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(Icons.broken_image_outlined, color: OcrTheme.textSecondary(context), size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              result.errorMessage ?? 'Failed to scan this page.',
              style: OcrTheme.body(context).copyWith(color: OcrTheme.textSecondary(context)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(BuildContext context, IconData icon, String text, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: OcrTheme.textSecondary(context)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: OcrTheme.body(context).copyWith(
                fontSize: 13,
                fontWeight: isBold ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _hasValue(String? val) => val != null && val.isNotEmpty;
}
