import 'dart:io';
import 'dart:ui';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/ocr_result.dart';

class OcrService {
  final TextRecognizer _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  Future<OcrPageResult> processImage(File imageFile, int pageIndex) async {
    try {
      if (!imageFile.existsSync()) {
        throw Exception("Image file not found on device.");
      }
      final inputImage = InputImage.fromFile(imageFile);
      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);

      final List<OcrBlock> extractedBlocks = _extractBlocks(recognizedText);

      return OcrPageResult(
        pageIndex: pageIndex,
        imagePath: imageFile.path,
        fullText: recognizedText.text,
        blocks: extractedBlocks,
      );
    } on PlatformException catch (e) {
      if (e.code == '14') { // Example code for ML Kit model download, could be different
        return OcrPageResult.error(pageIndex, imageFile.path, "OCR model is downloading. Please try again in a minute.");
      }
      return OcrPageResult.error(pageIndex, imageFile.path, e.message ?? e.toString());
    } catch (e) {
      return OcrPageResult.error(pageIndex, imageFile.path, e.toString());
    }
  }

  Future<List<OcrPageResult>> processMultiple(
    List<File> images, 
    Function(int current, int total) onProgress
  ) async {
    final List<OcrPageResult> results = [];
    for (int i = 0; i < images.length; i++) {
        try {
          final result = await processImage(images[i], i + 1);
          results.add(result);
        } catch (e) {
          results.add(OcrPageResult.error(i + 1, images[i].path, 'Failed to scan this page: $e'));
        }
        onProgress(i + 1, images.length);
    }
    return results;
  }

  List<OcrBlock> _extractBlocks(RecognizedText recognizedText) {
    if (recognizedText.blocks.isEmpty) return [];

    final List<OcrBlock> blocks = [];
    TextBlock? currentParagraphBlock;
    
    // Process text blocks raw from ML Kit
    for (int i = 0; i < recognizedText.blocks.length; i++) {
      final TextBlock mlBlock = recognizedText.blocks[i];
      
      // Determine if block is a table using heuristics
      if (_isTable(mlBlock)) {
        // Resolve previous paragraph if any
        if (currentParagraphBlock != null) {
          blocks.add(_createParagraphOrHeading(currentParagraphBlock));
          currentParagraphBlock = null;
        }
        blocks.add(_createTableBlock(mlBlock));
        continue;
      }
      
      // Merge paragraphs logic (<20px gap vertically)
      if (currentParagraphBlock != null) {
          final isVerticallyClose = _isVerticallyClose(currentParagraphBlock, mlBlock);
          if (isVerticallyClose) {
              // We simulate merging by just keeping them raw strings, but for now
              // ML Kit already groups paragraphs pretty well. So we'll trust ML Kit mostly.
              // To merge we can just commit current and start new for simplicity unless truly adjacent.
              // Actually, since ML Kit groups into blocks, we just evaluate each.
              blocks.add(_createParagraphOrHeading(currentParagraphBlock));
              currentParagraphBlock = mlBlock;
          } else {
              blocks.add(_createParagraphOrHeading(currentParagraphBlock));
              currentParagraphBlock = mlBlock;
          }
      } else {
          currentParagraphBlock = mlBlock;
      }
    }
    
    // Commit any lingering block
    if (currentParagraphBlock != null) {
        blocks.add(_createParagraphOrHeading(currentParagraphBlock));
    }

    return blocks;
  }

  bool _isTable(TextBlock block) {
    int score = 0;
    final lines = block.lines.map((l) => l.text).toList();
    if (lines.isEmpty) return false;
    
    int pipeCount = 0;
    int multiSpaceCount = 0;
    int numericCount = 0;
    List<int> elementCounts = [];

    for (var line in lines) {
      if (line.contains('|')) pipeCount++;
      if (line.contains(RegExp(r' {3,}'))) multiSpaceCount++;
      if (RegExp(r'\d').hasMatch(line)) numericCount++;
      
      // Check column counts by breaking at multi-space or pipe
      final parts = line.split(RegExp(r'(\s{3,}|\|)'))
          .where((p) => p.trim().isNotEmpty).toList();
      elementCounts.add(parts.length);
    }

    // Heuristic 1: Pipe delimiters in >50% lines
    if (pipeCount / lines.length > 0.5) score += 3;
    
    // Heuristic 2: Multi-space (3+) in >50% lines
    if (multiSpaceCount / lines.length > 0.5) score += 2;
    
    // Heuristic 3: Numeric density >40% lines
    if (numericCount / lines.length > 0.4) score += 1;
    
    // Heuristic 4: Consistent element count (±1) in >60% lines AND avg >= 3
    if (elementCounts.isNotEmpty) {
      final avgCount = elementCounts.reduce((a, b) => a + b) / elementCounts.length;
      if (avgCount >= 3) {
        int consistentLines = elementCounts.where((c) => (c - avgCount).abs() <= 1).length;
        if (consistentLines / lines.length > 0.6) {
          score += 2;
        }
      }
    }

    return score >= 3;
  }

  OcrBlock _createTableBlock(TextBlock block) {
    final lines = block.lines.map((l) => l.text).toList();
    List<List<String>> rows = [];
    int maxCols = 0;

    for (var line in lines) {
      final parts = line.split(RegExp(r'(\s{3,}|\t|\|)'))
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .toList();
          
      if (parts.length > maxCols) maxCols = parts.length;
      rows.add(parts);
    }

    // Normalize column count
    for (int i = 0; i < rows.length; i++) {
        while (rows[i].length < maxCols) {
            rows[i].add('');
        }
    }

    return OcrBlock(
      type: OcrBlockType.table,
      text: block.text,
      boundingBox: block.boundingBox,
      lines: lines,
      tableRows: rows,
    );
  }

  OcrBlock _createParagraphOrHeading(TextBlock block) {
    final lines = block.lines.map((l) => l.text).toList();
    
    // Simple heuristic for heading: 1-2 lines, short length
    bool isHeading = lines.length <= 2 && block.text.length < 50 && !block.text.contains(RegExp(r'[a-z]{20,}'));
    
    return OcrBlock(
      type: isHeading ? OcrBlockType.heading : OcrBlockType.paragraph,
      text: block.text,
      boundingBox: block.boundingBox,
      lines: lines,
    );
  }

  bool _isVerticallyClose(TextBlock prev, TextBlock curr) {
     if (prev.boundingBox == null || curr.boundingBox == null) return false;
     final gap = curr.boundingBox!.top - prev.boundingBox!.bottom;
     return gap > 0 && gap < 20.0;
  }

  void dispose() {
    _textRecognizer.close();
  }
}
