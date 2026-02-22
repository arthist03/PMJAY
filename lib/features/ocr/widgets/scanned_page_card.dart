import 'dart:io';
import 'package:flutter/material.dart';
import '../models/ocr_result.dart';
import '../utils/ocr_theme.dart';
import '../utils/ocr_animations.dart';

class ScannedPageCard extends StatefulWidget {
  final OcrPageResult result;
  final VoidCallback onTap;

  const ScannedPageCard({
    Key? key,
    required this.result,
    required this.onTap,
  }) : super(key: key);

  @override
  State<ScannedPageCard> createState() => _ScannedPageCardState();
}

class _ScannedPageCardState extends State<ScannedPageCard> {
  bool _isCopied = false;

  void _handleCopy() {
    setState(() => _isCopied = true);
    // In a real implementation we would copy to clipboard here
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _isCopied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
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
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(
                    widget.result.isSuccess ? Icons.check_circle_outline : Icons.error_outline,
                    color: widget.result.isSuccess ? OcrTheme.textSecondary(context) : Colors.red,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Page ${widget.result.pageIndex}',
                    style: OcrTheme.tag(context),
                  ),
                  if (widget.result.hasTables) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: OcrTheme.tagDecoration(context),
                      child: Text('TABLE', style: OcrTheme.tag(context).copyWith(fontSize: 10)),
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
            ),
            Divider(height: 1, thickness: 0.5, color: OcrTheme.border(context)),
            
            // Body
            if (!widget.result.isSuccess)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.broken_image_outlined, color: OcrTheme.textSecondary(context), size: 32),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        widget.result.errorMessage ?? 'Failed to scan this page.',
                        style: OcrTheme.body(context).copyWith(color: OcrTheme.textSecondary(context)),
                      ),
                    ),
                  ],
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Hero(
                      tag: 'page_${widget.result.pageIndex}',
                      child: Container(
                        width: 72,
                        height: 100,
                        decoration: BoxDecoration(
                          color: OcrTheme.bgTertiary(context),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: OcrTheme.border(context), width: 0.5),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.file(
                          File(widget.result.imagePath),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Center(
                            child: Icon(Icons.image_not_supported_outlined, color: OcrTheme.textTertiary(context)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: widget.result.blocks.take(3).map((b) => _buildTag(context, b.typeLabel)).toList(),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.result.fullText,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: OcrTheme.body(context).copyWith(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            
            // Table Preview (if exists)
            if (widget.result.isSuccess && widget.result.hasTables)
              _buildTablePreview(context, widget.result.tables.first),
              
            Divider(height: 1, thickness: 0.5, color: OcrTheme.border(context)),
            
            // Footer
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Tap to view details', style: OcrTheme.tag(context)),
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

  Widget _buildTag(BuildContext context, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: OcrTheme.tagDecoration(context),
      child: Text(label, style: OcrTheme.tag(context).copyWith(fontSize: 10)),
    );
  }

  Widget _buildTablePreview(BuildContext context, OcrBlock table) {
    if (table.tableRows == null || table.tableRows!.isEmpty) return const SizedBox();
    
    final previewRows = table.tableRows!.take(3).toList();
    final hiddenRows = table.tableRows!.length - previewRows.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: OcrTheme.bgTertiary(context),
        border: Border(top: BorderSide(color: OcrTheme.border(context), width: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...previewRows.map((row) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              row.join('  '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: OcrTheme.mono(context).copyWith(fontSize: 12),
            ),
          )),
          if (hiddenRows > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '+ $hiddenRows more rows',
                style: OcrTheme.tag(context).copyWith(color: OcrTheme.textTertiary(context), fontSize: 10),
              ),
            ),
        ],
      ),
    );
  }
}
