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

  OcrPageResult({
    required this.pageIndex,
    required this.imagePath,
    required this.fullText,
    required this.blocks,
    this.isSuccess = true,
    this.errorMessage,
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

  // Getters for specific block types
  List<OcrBlock> get tables => blocks.where((b) => b.type == OcrBlockType.table).toList();
  List<OcrBlock> get headings => blocks.where((b) => b.type == OcrBlockType.heading).toList();
  List<OcrBlock> get paragraphs => blocks.where((b) => b.type == OcrBlockType.paragraph).toList();

  bool get hasTables => tables.isNotEmpty;

  String get structuredText {
    if (!isSuccess) return 'Error: $errorMessage';
    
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
