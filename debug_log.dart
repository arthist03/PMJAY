import 'dart:io';

void main() {
  final file = File('run_log.txt');
  if (!file.existsSync()) {
    print('run_log.txt not found');
    return;
  }
  
  try {
    final lines = file.readAsLinesSync();
    print('Total lines: ${lines.length}');
    
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.contains('Error:') || line.contains('Exception:') || line.contains('Failed')) {
        print('Line ${i + 1}: $line');
        // Print context
        for (var j = 1; j <= 5; j++) {
           if (i + j < lines.length) print('  ${lines[i+j]}');
        }
        print('---');
      }
    }
  } catch (e) {
    print('Error reading file: $e');
  }
}
