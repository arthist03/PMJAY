import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../models/ocr_result.dart';

class OcrService {
  // Use 10.0.2.2 for Android Emulator → your PC
  static const String _serverUrl = 'http://10.0.2.2:8000/extract';

  Future<OcrPageResult> processImage(File imageFile, int pageIndex) async {
    try {
      if (!imageFile.existsSync()) {
        throw Exception("Image file not found on device.");
      }

      final request = http.MultipartRequest('POST', Uri.parse(_serverUrl));

      request.files.add(await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        filename: 'page_${DateTime.now().millisecondsSinceEpoch}.jpg',
      ));

      request.fields['hospital_id'] = 'test_clinic';

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      debugPrint("Status: ${response.statusCode}");
      debugPrint("Body: ${response.body}");

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);

        if (result['success'] == true) {
          final extracted = result['data'];

          debugPrint("🎉 OCR SUCCESS! Patient: ${extracted['patient_name']}");
          debugPrint("Diagnosis: ${extracted['diagnosis']}");
          debugPrint("Medications: ${extracted['medications']}");

          // Build display blocks from the extracted data
          final List<OcrBlock> blocks = _buildBlocksFromData(extracted);

          return OcrPageResult(
            pageIndex: pageIndex,
            imagePath: imageFile.path,
            fullText: const JsonEncoder.withIndent('  ').convert(extracted),
            blocks: blocks,
            extractedData: extracted is Map<String, dynamic> ? extracted : {'raw': extracted},
          );
        } else {
          debugPrint("OCR failed: ${result['error']}");
          return OcrPageResult.error(pageIndex, imageFile.path, result['error'] ?? "Unknown server error");
        }
      } else {
        debugPrint("Server error: ${response.body}");
        return OcrPageResult.error(pageIndex, imageFile.path, "Server returned status code: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("Network/Connection error: $e");
      debugPrint("Make sure server is running and use 10.0.2.2 for emulator");
      return OcrPageResult.error(pageIndex, imageFile.path, 'Network or processing error: $e');
    }
  }

  List<OcrBlock> _buildBlocksFromData(dynamic data) {
    final List<OcrBlock> blocks = [];

    if (data is Map<String, dynamic>) {
      data.forEach((key, value) {
        if (value == null || (value is String && value.isEmpty)) return;
        if (value is List && value.isEmpty) return;

        String textVal = value.toString();
        blocks.add(OcrBlock(
          type: OcrBlockType.paragraph,
          text: "$key: $textVal",
          lines: ["$key: $textVal"],
        ));
      });
    } else {
      blocks.add(OcrBlock(
        type: OcrBlockType.paragraph,
        text: data.toString(),
        lines: [data.toString()],
      ));
    }

    if (blocks.isEmpty) {
      blocks.add(OcrBlock(type: OcrBlockType.paragraph, text: "No data extracted", lines: ["No data"]));
    }

    return blocks;
  }

  Future<List<OcrPageResult>> processMultiple(
    List<File> images,
    Function(int current, int total) onProgress,
  ) async {
    final List<OcrPageResult> results = [];
    for (int i = 0; i < images.length; i++) {
      // Safety check before processing
      if (await images[i].exists()) {
        try {
          final result = await processImage(images[i], i + 1);
          results.add(result);
        } catch (e) {
          results.add(OcrPageResult.error(i + 1, images[i].path, 'Failed to scan this page: $e'));
        }
      } else {
        debugPrint("Skipping page ${i + 1} - file not found");
        results.add(OcrPageResult.error(i + 1, images[i].path, 'File not found'));
      }
      onProgress(i + 1, images.length);
    }
    return results;
  }

  void dispose() {
    // No explicit cleanup needed for http requests
  }
}
