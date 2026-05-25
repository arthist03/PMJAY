import 'package:flutter/material.dart';

class MPAnimatedIcon extends StatefulWidget {
  final Color color;
  final double size;

  const MPAnimatedIcon({
    super.key,
    required this.color,
    this.size = 24.0,
  });

  @override
  State<MPAnimatedIcon> createState() => _MPAnimatedIconState();
}

class _MPAnimatedIconState extends State<MPAnimatedIcon> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutBack,
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) _controller.reverse();
        });
      } else if (status == AnimationStatus.dismissed) {
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) _controller.forward();
        });
      }
    });

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: _MPPainter(
            progress: _animation.value,
            color: widget.color,
          ),
        );
      },
    );
  }
}

class _MPPainter extends CustomPainter {
  final double progress;
  final Color color;

  _MPPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
      
    final linePaint = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..strokeWidth = max(1.5, size.width * 0.05)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Define interpolation points for M (progress = 0) to P (progress = 1)
    
    // M points (x, y) coordinates normalized to 0..1 bounding box
    final mPoints = [
      const Offset(0.1, 0.9), // Left stem bottom
      const Offset(0.1, 0.5), // Left stem mid
      const Offset(0.1, 0.1), // Left stem top
      const Offset(0.3, 0.3), // Diagonal left down
      const Offset(0.5, 0.5), // Middle bottom
      const Offset(0.7, 0.3), // Diagonal right up
      const Offset(0.9, 0.1), // Right stem top
      const Offset(0.9, 0.5), // Right stem mid
      const Offset(0.9, 0.9), // Right stem bottom
    ];

    // P points
    final pPoints = [
      const Offset(0.2, 0.9), // Stem bottom
      const Offset(0.2, 0.5), // Stem mid
      const Offset(0.2, 0.1), // Stem top
      const Offset(0.5, 0.1), // Top curve start
      const Offset(0.8, 0.2), // Top curve mid
      const Offset(0.8, 0.4), // Curve rightmost
      const Offset(0.5, 0.5), // Bottom curve end
      const Offset(0.2, 0.5), // Back to stem mid
      const Offset(0.2, 0.7), // Down the stem
    ];

    // Calculate current interpolated points
    List<Offset> currentPoints = [];
    for (int i = 0; i < mPoints.length; i++) {
      final m = mPoints[i];
      final p = pPoints[i];
      
      final currentX = m.dx + (p.dx - m.dx) * progress;
      final currentY = m.dy + (p.dy - m.dy) * progress;
      
      currentPoints.add(Offset(currentX * size.width, currentY * size.height));
    }

    // Draw lines connecting the dots
    final path = Path();
    path.moveTo(currentPoints[0].dx, currentPoints[0].dy);
    for (int i = 1; i < currentPoints.length; i++) {
      path.lineTo(currentPoints[i].dx, currentPoints[i].dy);
    }
    canvas.drawPath(path, linePaint);

    // Draw the dots
    final dotRadius = max(2.0, size.width * 0.08);
    for (var point in currentPoints) {
      canvas.drawCircle(point, dotRadius, paint);
    }
  }
  
  // Helper for dart:math max without importing
  double max(double a, double b) => a > b ? a : b;

  @override
  bool shouldRepaint(covariant _MPPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
