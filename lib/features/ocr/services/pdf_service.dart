import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import '../../../utils/app_logger.dart';

class PdfService {
  static Future<List<File>> pdfToImages(
      File pdfFile, Function(int current, int total) onProgress,
      {double scale = 2.0}) async {
    final List<File> outputImages = [];
    
    try {
      final document = await PdfDocument.openFile(pdfFile.path);
      final pageCount = document.pagesCount;
      final tempDir = await getTemporaryDirectory();

      for (int i = 1; i <= pageCount; i++) {
        try {
          final page = await document.getPage(i);
          
          final pageImage = await page.render(
            width: page.width * scale,
            height: page.height * scale,
            format: PdfPageImageFormat.png,
          );

          if (pageImage != null) {
            final File tempFile = File('${tempDir.path}/ocr_page_${DateTime.now().millisecondsSinceEpoch}_$i.png');
            await tempFile.writeAsBytes(pageImage.bytes);
            outputImages.add(tempFile);
          }

          await page.close();
        } catch (e) {
          // Skip the failed page but don't crash the whole PDF
          AppLogger.log('Warning: Failed to extract page $i from PDF: $e');
        } finally {
          onProgress(i, pageCount);
        }
      }
      
      await document.close();
    } catch (e) {
      throw Exception('Failed to convert PDF to images: $e');
    }

    return outputImages;
  }
}
