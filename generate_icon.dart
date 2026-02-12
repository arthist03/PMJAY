import 'dart:io';
import 'package:image/image.dart' as img;

void main() async {
  // Create a 1024x1024 image
  final image = img.Image(width: 1024, height: 1024);

  // Fill with Teal (#0D9488) - R=13, G=148, B=136
  img.fill(image, color: img.ColorRgb8(13, 148, 136));

  // Draw some text or shapes to make it look like an icon
  // Simple white square in center
  img.fillRect(
    image, 
    x1: 256, y1: 256, 
    x2: 768, y2: 768, 
    color: img.ColorRgb8(255, 255, 255)
  );
  
  // Text "MY"
  img.drawString(
    image, 
    'MY', 
    font: img.arial48, 
    x: 460, 
    y: 480,
    color: img.ColorRgb8(13, 148, 136)
  );

  // Encode to PNG
  final png = img.encodePng(image);

  // Save to file
  final File file = File('assets/icon/icon.png');
  if (!await file.parent.exists()) {
    await file.parent.create(recursive: true);
  }
  await file.writeAsBytes(png);
  print('Icon generated at ${file.path}');
}
