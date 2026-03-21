import 'dart:ui';

enum OcrBlockType { heading, paragraph, table, figure }

class OcrBlock {
  final OcrBlockType type;
  final String text;
  final Rect? boundingBox;
  final List<String> lines;
  final List<List<String>>? tableRows;

  OcrBlock({
    required this.type,
    required this.text,
    this.boundingBox,
    required this.lines,
    this.tableRows,
  });

  String get typeLabel => type.name.toUpperCase();
}

class OcrPageResult {
  final int pageIndex;
  final String imagePath;
  final String fullText;
  final List<OcrBlock> blocks;
  final bool isSuccess;
  final String? errorMessage;

  /// Structured medical data extracted from the OCR server
  final Map<String, dynamic>? extractedData;

  /// Session ID for feedback/retry (from server)
  final String? sessionId;

  /// Whether this result is pending user verification (Phase A complete)
  final bool isPendingReview;

  OcrPageResult({
    required this.pageIndex,
    required this.imagePath,
    required this.fullText,
    required this.blocks,
    this.isSuccess = true,
    this.errorMessage,
    this.extractedData,
    this.sessionId,
    this.isPendingReview = false,
  });

  // Factory for error state
  factory OcrPageResult.error(int pageIndex, String imagePath, String errorMessage) {
    return OcrPageResult(
      pageIndex: pageIndex,
      imagePath: imagePath,
      fullText: '',
      blocks: [],
      isSuccess: false,
      errorMessage: errorMessage,
    );
  }

  // Quick accessors for common medical fields
  String? get patientName => extractedData?['patient_name'];
  String? get doctorName => extractedData?['doctor_name'];
  String? get diagnosis => extractedData?['diagnosis'];
  String? get clinicName => extractedData?['clinic_name'];
  String? get date => extractedData?['date'];
  dynamic get patientAge => extractedData?['patient_age'];
  String? get patientGender => extractedData?['patient_gender'];
  List<dynamic>? get medications => extractedData?['medications'] is List ? extractedData!['medications'] : null;
  List<dynamic>? get labTests => extractedData?['lab_tests'] is List ? extractedData!['lab_tests'] : null;
  List<dynamic>? get chiefComplaints => extractedData?['chief_complaints'] is List ? extractedData!['chief_complaints'] : null;
  Map<String, dynamic>? get vitals => extractedData?['vitals'] is Map ? extractedData!['vitals'] : null;
  String? get followUpDate => extractedData?['follow_up_date'];
  String? get fullRawText => extractedData?['full_raw_text'];
  String? get department => extractedData?['department'];
  String? get history => extractedData?['history'];
  bool get surgeryRequired => extractedData?['surgery_required'] == true;
  String? get surgeryName => extractedData?['surgery_name'];
  bool get procedureRequired => extractedData?['procedure_required'] == true;
  String? get procedureName => extractedData?['procedure_name'];
  bool get labTestsOrdered => extractedData?['lab_tests_ordered'] == true;

  // Getters for specific block types
  List<OcrBlock> get tables => blocks.where((b) => b.type == OcrBlockType.table).toList();
  List<OcrBlock> get headings => blocks.where((b) => b.type == OcrBlockType.heading).toList();
  List<OcrBlock> get paragraphs => blocks.where((b) => b.type == OcrBlockType.paragraph).toList();

  bool get hasTables => tables.isNotEmpty;
  bool get hasExtractedData => extractedData != null && extractedData!.isNotEmpty;

  String get structuredText {
    if (!isSuccess) return 'Error: $errorMessage';

    // If we have structured medical data, format it nicely
    if (hasExtractedData) {
      final buffer = StringBuffer();
      if (patientName != null && patientName!.isNotEmpty) buffer.writeln('Patient: $patientName');
      if (doctorName != null && doctorName!.isNotEmpty) buffer.writeln('Doctor: $doctorName');
      if (diagnosis != null && diagnosis!.isNotEmpty) buffer.writeln('Diagnosis: $diagnosis');
      if (medications != null && medications!.isNotEmpty) {
        buffer.writeln('\nMedications:');
        for (var med in medications!) {
          if (med is Map) {
            buffer.writeln('  - ${med['drug_name'] ?? ''} ${med['dosage'] ?? ''} ${med['frequency'] ?? ''}');
          } else {
            buffer.writeln('  - $med');
          }
        }
      }
      if (fullRawText != null && fullRawText!.isNotEmpty) {
        buffer.writeln('\nRaw Text: $fullRawText');
      }
      return buffer.toString().trimRight();
    }

    final StringBuffer buffer = StringBuffer();
    for (var block in blocks) {
      if (block.type == OcrBlockType.heading) {
        buffer.writeln('=== ${block.text} ===\n');
      } else if (block.type == OcrBlockType.table && block.tableRows != null) {
        buffer.writeln('[TABLE]');
        for (var row in block.tableRows!) {
          buffer.writeln(row.join(' | '));
        }
        buffer.writeln('[/TABLE]\n');
      } else {
        buffer.writeln('${block.text}\n');
      }
    }
    return buffer.toString().trimRight();
  }
}
