import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/ocr_result.dart';

class OcrService {
  // Use 10.0.2.2 for Android Emulator, or localhost for iOS simulator, or specific IP for physical device
  static const String _serverUrl = 'https://recruiting-primary-circles-weather.trycloudflare.com/extract';


  Future<OcrPageResult> processImage(File imageFile, int pageIndex) async {
    try {
      if (!imageFile.existsSync()) {
        throw Exception("Image file not found on device.");
      }

      var request = http.MultipartRequest('POST', Uri.parse(_serverUrl));
      request.files.add(await http.MultipartFile.fromPath('image', imageFile.path));
      
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded['success'] == true) {
          final data = decoded['data'];
          
          final List<OcrBlock> extractedBlocks = [];
          
          if (data is Map<String, dynamic>) {
            data.forEach((key, value) {
              String textVal = value.toString();
              extractedBlocks.add(OcrBlock(
                type: OcrBlockType.paragraph,
                text: "$key: $textVal",
                lines: ["$key: $textVal"],
              ));
            });
          } else {
            extractedBlocks.add(OcrBlock(
              type: OcrBlockType.paragraph,
              text: data.toString(),
              lines: [data.toString()],
            ));
          }
          
          return OcrPageResult(
            pageIndex: pageIndex,
            imagePath: imageFile.path,
            fullText: "Raw JSON Output:\n" + const JsonEncoder.withIndent('  ').convert(data),
            blocks: extractedBlocks.isEmpty 
                ? [OcrBlock(type: OcrBlockType.paragraph, text: "No data extracted", lines: ["No data"])]
                : extractedBlocks,
          );
        } else {
          return OcrPageResult.error(pageIndex, imageFile.path, decoded['error'] ?? "Unknown server error");
        }
      } else {
         return OcrPageResult.error(pageIndex, imageFile.path, "Server returned status code: ${response.statusCode}");
      }

    } catch (e) {
      return OcrPageResult.error(pageIndex, imageFile.path, 'Network or processing error: $e');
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

  // Define dispose to satisfy OcrProvider if it calls it
  void dispose() {
    // No explicit cleanup needed for http requests
  }
}
