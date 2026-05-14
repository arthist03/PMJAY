import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../models/ocr_result.dart';
import '../../../services/ai_usage_tracker_service.dart';
import '../../../config/app_config.dart';
import '../../../utils/app_logger.dart';

class OcrService {
  // Use 10.0.2.2 for Android Emulator → your PC
  static final String _baseUrl = AppConfig.baseUrl;
  static final String _extractUrl = '$_baseUrl/extract';
  static final String _feedbackUrl = '$_baseUrl/feedback';
  static final String _retryUrl = '$_baseUrl/retry';
  static const String _apiKey = 'maa_yojana_secret_token_123'; // Replace with env variable in production

  /// Phase A: OCR → AI Doctor → pending_review
  Future<OcrPageResult> processImage(File imageFile, int pageIndex, {Function(String)? onStepProgress}) async {
    try {
      final limitStatus = await AiUsageTrackerService.getLimitStatus();
      if (!limitStatus.allowed) {
        return OcrPageResult.error(pageIndex, imageFile.path, 'Today\'s AI limit reached (${limitStatus.usedToday}/${limitStatus.limit}). Contact Super Admin.');
      }

      if (!imageFile.existsSync()) {
        throw Exception("Image file not found on device.");
      }

      final request = http.MultipartRequest('POST', Uri.parse(_extractUrl));
      request.headers['X-API-Key'] = _apiKey;

      request.files.add(await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        filename: 'page_${DateTime.now().millisecondsSinceEpoch}.jpg',
      ));

      request.fields['hospital_id'] = 'test_clinic';

      final streamedResponse = await request.send();
      
      if (streamedResponse.statusCode != 200) {
        final resp = await http.Response.fromStream(streamedResponse);
        AppLogger.log("Server error: ${resp.body}");
        return OcrPageResult.error(pageIndex, imageFile.path, "Server returned status code: ${resp.statusCode}");
      }
      
      String? finalResultJson;
      String? errorMessage;

      // Process SSE Stream
      await streamedResponse.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
        if (line.startsWith('data: ')) {
          final dataStr = line.substring(6).trim();
          if (dataStr.isEmpty) return;
          
          try {
            final data = jsonDecode(dataStr);
            if (data['status'] == 'progress') {
              onStepProgress?.call(data['message'] ?? 'Processing...');
            } else if (data['status'] == 'pending_review') {
              finalResultJson = jsonEncode(data);
            } else if (data['status'] == 'complete') {
              finalResultJson = jsonEncode(data);
            } else if (data['status'] == 'error') {
              errorMessage = data['error'];
            }
          } catch(e) {
            // ignore partial or malformed chunks
          }
        }
      }).asFuture();

      if (errorMessage != null) {
        return OcrPageResult.error(pageIndex, imageFile.path, errorMessage!);
      }

      if (finalResultJson == null) {
        return OcrPageResult.error(pageIndex, imageFile.path, "Did not receive complete result from stream");
      }

      final result = jsonDecode(finalResultJson!);

      if (result['success'] == true) {
        // For pending_review: extracted data is in result['preview']
        // For complete: extracted data is in result['result']['data']
        dynamic extracted = {};
        String? sessionId = result['session_id'];
        String status = result['status'] ?? 'complete';

        if (status == 'pending_review') {
          extracted = result['preview'] ?? {};
        } else if (result['result'] != null && result['result']['data'] != null) {
          extracted = result['result']['data'];
        } else {
          extracted = result['result'] ?? result['preview'] ?? result['data'] ?? {};
        }

        AppLogger.log("🎉 OCR Result! Phase: $status, Session: $sessionId");

        final usage = _extractUsageFromResponse(result);
        final fileSizeBytes = imageFile.existsSync() ? imageFile.lengthSync() : 0;
        final estimatedPrompt = usage['promptTokens'] ?? _estimateVisionPromptTokens(fileSizeBytes);
        final estimatedCompletion = usage['completionTokens'] ?? _estimateTokensFromText(jsonEncode(extracted));
        await AiUsageTrackerService.recordOcr(
          promptTokens: estimatedPrompt,
          completionTokens: estimatedCompletion,
        );

        final List<OcrBlock> blocks = _buildBlocksFromData(extracted);

        return OcrPageResult(
          pageIndex: pageIndex,
          imagePath: imageFile.path,
          fullText: const JsonEncoder.withIndent('  ').convert(extracted),
          blocks: blocks,
          extractedData: extracted is Map<String, dynamic> ? extracted : {'raw': extracted},
          sessionId: sessionId,
          isPendingReview: status == 'pending_review',
        );
      } else {
        return OcrPageResult.error(pageIndex, imageFile.path, result['error'] ?? "Unknown server error");
      }
    } catch (e) {
      AppLogger.log("Network/Connection error: $e");
      AppLogger.log("Make sure server is running and use 10.0.2.2 for emulator");
      return OcrPageResult.error(pageIndex, imageFile.path, 'Network or processing error: $e');
    }
  }

  /// Phase B: User approves → server runs package matching → returns final result
  Future<Map<String, dynamic>> submitFeedback({
    required String sessionId,
    required String decision,
    String reason = '',
    Map<String, dynamic>? corrections,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(_feedbackUrl),
        headers: {
          'Content-Type': 'application/json',
          'X-API-Key': _apiKey,
        },
        body: jsonEncode({
          'session_id': sessionId,
          'decision': decision,
          'reason': reason,
          'corrections': corrections,
        }),
      ).timeout(const Duration(seconds: 120));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false, 'error': 'Server returned ${response.statusCode}: ${response.body}'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  /// Retry extraction with same image (after rejection)
  Future<OcrPageResult> retryExtraction({
    required String sessionId,
    required int pageIndex,
    required String imagePath,
    String reason = '',
    Function(String)? onStepProgress,
  }) async {
    try {
      final limitStatus = await AiUsageTrackerService.getLimitStatus();
      if (!limitStatus.allowed) {
        return OcrPageResult.error(pageIndex, imagePath, 'Today\'s AI limit reached (${limitStatus.usedToday}/${limitStatus.limit}). Contact Super Admin.');
      }

      final request = http.Request('POST', Uri.parse(_retryUrl));
      request.headers['Content-Type'] = 'application/json';
      request.headers['X-API-Key'] = _apiKey;
      request.body = jsonEncode({
        'session_id': sessionId,
        'decision': 'rejected',
        'reason': reason,
      });

      final streamedResponse = await http.Client().send(request);
      
      if (streamedResponse.statusCode != 200) {
        final resp = await http.Response.fromStream(streamedResponse);
        return OcrPageResult.error(pageIndex, imagePath, "Retry failed: ${resp.statusCode}");
      }

      String? finalResultJson;
      String? errorMessage;

      await streamedResponse.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
        if (line.startsWith('data: ')) {
          final dataStr = line.substring(6).trim();
          if (dataStr.isEmpty) return;
          try {
            final data = jsonDecode(dataStr);
            if (data['status'] == 'progress') {
              onStepProgress?.call(data['message'] ?? 'Retrying...');
            } else if (data['status'] == 'pending_review') {
              finalResultJson = jsonEncode(data);
            } else if (data['status'] == 'error') {
              errorMessage = data['error'];
            }
          } catch (e) {
            // ignore
          }
        }
      }).asFuture();

      if (errorMessage != null) {
        return OcrPageResult.error(pageIndex, imagePath, errorMessage!);
      }
      if (finalResultJson == null) {
        return OcrPageResult.error(pageIndex, imagePath, "No result from retry");
      }

      final result = jsonDecode(finalResultJson!);
      if (result['success'] == true) {
        final extracted = result['preview'] ?? {};

        final usage = _extractUsageFromResponse(result);
        final estimatedPrompt = usage['promptTokens'] ?? _estimateTokensFromText(reason.isNotEmpty ? reason : 'ocr retry');
        final estimatedCompletion = usage['completionTokens'] ?? _estimateTokensFromText(jsonEncode(extracted));
        await AiUsageTrackerService.recordOcr(
          promptTokens: estimatedPrompt,
          completionTokens: estimatedCompletion,
        );

        return OcrPageResult(
          pageIndex: pageIndex,
          imagePath: imagePath,
          fullText: const JsonEncoder.withIndent('  ').convert(extracted),
          blocks: _buildBlocksFromData(extracted),
          extractedData: extracted is Map<String, dynamic> ? extracted : {'raw': extracted},
          sessionId: result['session_id'],
          isPendingReview: true,
        );
      }
      return OcrPageResult.error(pageIndex, imagePath, result['error'] ?? "Retry failed");
    } catch (e) {
      return OcrPageResult.error(pageIndex, imagePath, 'Retry error: $e');
    }
  }

  List<OcrBlock> _buildBlocksFromData(dynamic data) {
    final List<OcrBlock> blocks = [];

    if (data is Map<String, dynamic>) {
      data.forEach((key, value) {
        if (value == null || (value is String && value.isEmpty)) return;
        if (value is List && value.isEmpty) return;
        if (value is bool) return; // skip boolean flags
        if (key.startsWith('_')) return; // skip internal fields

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

  int _estimateTokensFromText(String text) {
    final normalized = text.trim();
    if (normalized.isEmpty) return 0;
    return (normalized.length / 4).ceil();
  }

  int _estimateVisionPromptTokens(int imageBytes) {
    if (imageBytes <= 0) return 120;
    final kb = imageBytes / 1024;
    final estimate = (kb * 1.5).round();
    return estimate.clamp(120, 5000).toInt();
  }

  Map<String, int?> _extractUsageFromResponse(dynamic data) {
    if (data is! Map<String, dynamic>) {
      return {'promptTokens': null, 'completionTokens': null};
    }

    dynamic usage = data['usage'] ?? data['token_usage'];
    if (usage == null && data['result'] is Map<String, dynamic>) {
      final resultMap = data['result'] as Map<String, dynamic>;
      usage = resultMap['usage'] ?? resultMap['token_usage'];
    }

    if (usage is! Map<String, dynamic>) {
      return {'promptTokens': null, 'completionTokens': null};
    }

    int? asInt(dynamic value) {
      final parsed = int.tryParse(value?.toString() ?? '');
      if (parsed == null || parsed < 0) return null;
      return parsed;
    }

    return {
      'promptTokens': asInt(usage['prompt_tokens'] ?? usage['promptTokens'] ?? usage['input_tokens'] ?? usage['inputTokens']),
      'completionTokens': asInt(usage['completion_tokens'] ?? usage['completionTokens'] ?? usage['output_tokens'] ?? usage['outputTokens']),
    };
  }

  Future<List<OcrPageResult>> processMultiple(
    List<File> images,
    Function(int current, int total) onProgress, {
    Function(String)? onStepProgress,
  }) async {
    final List<OcrPageResult> results = [];
    for (int i = 0; i < images.length; i++) {
      if (await images[i].exists()) {
        try {
          final result = await processImage(images[i], i + 1, onStepProgress: onStepProgress);
          results.add(result);
        } catch (e) {
          results.add(OcrPageResult.error(i + 1, images[i].path, 'Failed to scan this page: $e'));
        }
      } else {
        AppLogger.log("Skipping page ${i + 1} - file not found");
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
