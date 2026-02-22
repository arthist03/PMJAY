import 'dart:io';
import 'package:flutter/material.dart';
import '../models/ocr_result.dart';
import '../services/ocr_service.dart';
import '../services/pdf_service.dart';

enum OcrState { idle, converting, scanning, complete, error }

class OcrProvider extends ChangeNotifier {
  final List<File> _images = [];
  final List<OcrPageResult> _results = [];
  OcrState _state = OcrState.idle;
  int _currentPage = 0;
  int _totalPages = 0;
  String? _error;

  final OcrService _ocrService = OcrService();

  List<File> get images => List.unmodifiable(_images);
  List<OcrPageResult> get results => List.unmodifiable(_results);
  OcrState get state => _state;
  int get currentPage => _currentPage;
  int get totalPages => _totalPages;
  String? get error => _error;

  double get progress => _totalPages == 0 ? 0.0 : _currentPage / _totalPages;
  bool get hasImages => _images.isNotEmpty;
  int get successCount => _results.where((r) => r.isSuccess).length;
  
  int get tableCount {
    return _results.fold(0, (sum, result) => sum + result.tables.length);
  }

  String get allText {
    final buffer = StringBuffer();
    for (int i = 0; i < _results.length; i++) {
      buffer.writeln('--- Page ${i + 1} ---');
      buffer.writeln(_results[i].structuredText);
      buffer.writeln();
    }
    return buffer.toString().trimRight();
  }

  void addImages(List<File> newImages) {
    try {
      for (final file in newImages) {
        if (file.existsSync()) {
          _images.add(file);
        }
      }
    } catch (e) {
      debugPrint('OCR addImages error: $e');
    } finally {
      notifyListeners();
    }
  }

  void removeImage(int index) {
    if (index >= 0 && index < _images.length) {
      _images.removeAt(index);
      notifyListeners();
    }
  }

  void reorderImages(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) newIndex -= 1;
    final File item = _images.removeAt(oldIndex);
    _images.insert(newIndex, item);
    notifyListeners();
  }

  void clearImages() {
    _images.clear();
    _results.clear();
    _state = OcrState.idle;
    notifyListeners();
  }

  Future<void> addPdf(File pdfFile) async {
    try {
      if (!pdfFile.existsSync()) {
        throw Exception("PDF file does not exist");
      }
      _state = OcrState.converting;
      _error = null;
      notifyListeners();

      final images = await PdfService.pdfToImages(
        pdfFile,
        (current, total) {
          _currentPage = current;
          _totalPages = total;
          notifyListeners();
        },
      );
      _images.addAll(images);
      _state = OcrState.idle;
    } catch (e, stackTrace) {
      debugPrint('OCR addPdf Error: $e\n$stackTrace');
      _state = OcrState.error;
      _error = e.toString();
    } finally {
      notifyListeners();
    }
  }

  Future<void> processAll() async {
    if (_images.isEmpty) return;
    
    try {
      _state = OcrState.scanning;
      _error = null;
      _currentPage = 0;
      _totalPages = _images.length;
      _results.clear();
      notifyListeners();

      final results = await _ocrService.processMultiple(
        _images,
        (current, total) {
          _currentPage = current;
          _totalPages = total;
          notifyListeners();
        },
      );
      _results.addAll(results);
      _state = OcrState.complete;
    } catch (e, stackTrace) {
      debugPrint('OCR processAll Error: $e\n$stackTrace');
      _state = OcrState.error;
      _error = e.toString();
    } finally {
      notifyListeners();
    }
  }

  void reset() {
    _images.clear();
    _results.clear();
    _state = OcrState.idle;
    _currentPage = 0;
    _totalPages = 0;
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    try {
      _ocrService.dispose();
    } catch (e) {
      debugPrint('OCR dispose error (safe to ignore): $e');
    }
    super.dispose();
  }
}
