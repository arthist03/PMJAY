import 'package:flutter/material.dart';

class MedicalMagnifierIcon extends StatelessWidget {
  final double rockAngle;
  final double size;

  const MedicalMagnifierIcon({
    super.key,
    required this.rockAngle,
    this.size = 100,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MedicalMagnifierPainter(
          rockAngle: rockAngle,
        ),
      ),
    );
  }
}

class _MedicalMagnifierPainter extends CustomPainter {
  final double rockAngle;

  _MedicalMagnifierPainter({required this.rockAngle});

  @override
  void paint(Canvas canvas, Size size) {
    final double scale = size.width / 108.0;
    canvas.save();
    canvas.scale(scale, scale);

    final Paint whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
      
    final Paint bluePaint = Paint()
      ..color = const Color(0xFF0052D4)
      ..style = PaintingStyle.fill;

    // Medical Cross
    canvas.drawRect(const Rect.fromLTRB(44, 18, 64, 90), whitePaint);
    canvas.drawRect(const Rect.fromLTRB(18, 44, 90, 64), whitePaint);

    // Magnifying Glass
    canvas.save();
    canvas.translate(54, 54);
    canvas.rotate(rockAngle);
    canvas.translate(-54, -54);

    canvas.drawCircle(const Offset(54, 54), 16, whitePaint);
    canvas.drawCircle(const Offset(54, 54), 11, bluePaint);

    final Path handlePath = Path();
    // Handle starts from the edge of the circle (54,54) + (r*cos(45), r*sin(45))
    // Radius is 16. 16/sqrt(2) approx 11.3
    handlePath.moveTo(54 + 11.3, 54 + 11.3);
    handlePath.lineTo(54 + 25, 54 + 25);
    handlePath.arcToPoint(const Offset(54 + 19, 54 + 31), radius: const Radius.circular(4.2), clockwise: true);
    handlePath.lineTo(54 + 5.3, 54 + 17.3);
    handlePath.close();
    canvas.drawPath(handlePath, whitePaint);

    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MedicalMagnifierPainter oldDelegate) {
    return oldDelegate.rockAngle != rockAngle;
  }
}
