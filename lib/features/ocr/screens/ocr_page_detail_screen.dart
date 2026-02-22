import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/ocr_result.dart';
import '../providers/ocr_provider.dart';
import '../utils/ocr_theme.dart';
import '../utils/ocr_animations.dart';

class OcrPageDetailScreen extends StatelessWidget {
  final OcrPageResult result;
  final OcrProvider provider;

  const OcrPageDetailScreen({
    Key? key,
    required this.result,
    required this.provider,
  }) : super(key: key);

  void _handleCopyAll() {
    Clipboard.setData(ClipboardData(text: result.structuredText));
    HapticFeedback.lightImpact();
  }

  void _handleShareAll() {
    Share.share(result.structuredText, subject: 'OCR Scanned Page ${result.pageIndex}');
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: OcrTheme.bgPrimary(context),
        appBar: AppBar(
          backgroundColor: OcrTheme.bgPrimary(context),
          elevation: 0,
          centerTitle: true,
          iconTheme: IconThemeData(color: OcrTheme.textPrimary(context)),
          title: Text(
            'Page ${result.pageIndex}',
            style: OcrTheme.headline(context).copyWith(fontSize: 18),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.copy_outlined),
              onPressed: _handleCopyAll,
            ),
            IconButton(
              icon: const Icon(Icons.share_outlined),
              onPressed: _handleShareAll,
            ),
          ],
          bottom: TabBar(
            indicatorColor: OcrTheme.accent(context),
            indicatorWeight: 2,
            labelStyle: OcrTheme.tag(context),
            unselectedLabelStyle: OcrTheme.tag(context).copyWith(color: OcrTheme.textTertiary(context)),
            labelColor: OcrTheme.textPrimary(context),
            unselectedLabelColor: OcrTheme.textTertiary(context),
            tabs: const [
              Tab(text: 'ORIGINAL'),
              Tab(text: 'TEXT'),
              Tab(text: 'STRUCTURED'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _OriginalTab(imagePath: result.imagePath, pageIndex: result.pageIndex),
            _TextTab(text: result.fullText),
            _StructuredTab(blocks: result.blocks),
          ],
        ),
      ),
    );
  }
}

class _OriginalTab extends StatelessWidget {
  final String imagePath;
  final int pageIndex;

  const _OriginalTab({Key? key, required this.imagePath, required this.pageIndex}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      minScale: 0.5,
      maxScale: 5.0,
      child: Center(
        child: Hero(
          tag: 'page_$pageIndex',
          child: Image.file(
            File(imagePath),
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.image_not_supported_outlined, size: 64, color: OcrTheme.textTertiary(context)),
                  const SizedBox(height: 16),
                  Text('Image no longer available', style: OcrTheme.body(context)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TextTab extends StatelessWidget {
  final String text;

  const _TextTab({Key? key, required this.text}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) {
      return _buildEmptyState(context, 'No text detected', Icons.text_snippet_outlined);
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: SelectableText(
        text,
        style: OcrTheme.mono(context),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: OcrTheme.border(context)),
          const SizedBox(height: 16),
          Text(message, style: OcrTheme.body(context)),
        ],
      ),
    );
  }
}

class _StructuredTab extends StatelessWidget {
  final List<OcrBlock> blocks;

  const _StructuredTab({Key? key, required this.blocks}) : super(key: key);

  IconData _getIconForType(OcrBlockType type) {
    switch (type) {
      case OcrBlockType.heading: return Icons.title;
      case OcrBlockType.paragraph: return Icons.subject;
      case OcrBlockType.table: return Icons.grid_on_outlined;
      case OcrBlockType.figure: return Icons.image_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (blocks.isEmpty) {
      return const _TextTab(text: ''); // Reuses empty state logic
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: blocks.length,
      itemBuilder: (context, index) {
        final block = blocks[index];
        return StaggeredFadeSlide(
          index: index,
          child: _buildBlockCard(context, block, index + 1),
        );
      },
    );
  }

  Widget _buildBlockCard(BuildContext context, OcrBlock block, int position) {
    void handleCopy() {
      Clipboard.setData(ClipboardData(text: block.text));
      HapticFeedback.lightImpact();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: OcrTheme.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: OcrTheme.bgSecondary(context),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(bottom: BorderSide(color: OcrTheme.border(context), width: 0.5)),
            ),
            child: Row(
              children: [
                Icon(_getIconForType(block.type), size: 16, color: OcrTheme.textSecondary(context)),
                const SizedBox(width: 8),
                Text('${block.typeLabel} #$position', style: OcrTheme.tag(context)),
                const Spacer(),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.copy_outlined, size: 16),
                  color: OcrTheme.textSecondary(context),
                  onPressed: handleCopy,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: _buildBlockContent(context, block),
          ),
        ],
      ),
    );
  }

  Widget _buildBlockContent(BuildContext context, OcrBlock block) {
    switch (block.type) {
      case OcrBlockType.heading:
        return SelectableText(
          block.text,
          style: OcrTheme.headline(context).copyWith(fontSize: 18),
        );
      case OcrBlockType.table:
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: _buildTableDetailed(context, block.tableRows),
        );
      case OcrBlockType.paragraph:
      case OcrBlockType.figure:
      default:
        return SelectableText(
          block.text,
          style: OcrTheme.body(context),
        );
    }
  }

  Widget _buildTableDetailed(BuildContext context, List<List<String>>? rows) {
    if (rows == null || rows.isEmpty) return const SizedBox();

    return Table(
      border: TableBorder.all(color: OcrTheme.border(context), width: 0.5),
      defaultColumnWidth: const IntrinsicColumnWidth(),
      children: rows.asMap().entries.map((entry) {
        final int rowIndex = entry.key;
        final List<String> rowContent = entry.value;
        final bool isHeader = rowIndex == 0;

        return TableRow(
          decoration: isHeader ? BoxDecoration(color: OcrTheme.bgSecondary(context)) : null,
          children: rowContent.map((cellText) {
            return Padding(
              padding: const EdgeInsets.all(12),
              child: SelectableText(
                cellText,
                style: OcrTheme.mono(context).copyWith(
                  fontSize: 12,
                  fontWeight: isHeader ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            );
          }).toList(),
        );
      }).toList(),
    );
  }
}
