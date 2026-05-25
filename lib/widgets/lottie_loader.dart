import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A premium, custom native Flutter AI Brain/Radar loading animation.
/// Replaces generic network-dependent animations with a high-end, 60fps
/// offline-ready loader featuring pulsing cores, dashed rotating orbit rings,
/// and smooth radial glow effects.
class LottieLoader extends StatefulWidget {
  final double size;
  final Color? backgroundColor;

  const LottieLoader({
    super.key,
    this.size = 120,
    this.backgroundColor,
  });

  @override
  State<LottieLoader> createState() => _LottieLoaderState();
}

class _LottieLoaderState extends State<LottieLoader>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotationController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    // High-tech AI neon color scheme: Clinical Amber & Electric Indigo & Cyan
    final primaryGlow = const Color(0xFFF59E0B);   // Premium Amber/Gold
    final secondaryGlow = const Color(0xFF6366F1); // Indigo
    final tertiaryGlow = const Color(0xFF06B6D4);  // Cyan

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: Listenable.merge([_pulseController, _rotationController]),
        builder: (context, child) {
          final pulseVal = _pulseController.value;
          final rotVal = _rotationController.value;

          return Stack(
            alignment: Alignment.center,
            children: [
              // 1. Radar wave glow rings expanding outwards
              ...List.generate(3, (index) {
                final delay = index * 0.33;
                double waveProgress = (pulseVal + delay) % 1.0;
                double waveSize = widget.size * (0.3 + 0.7 * waveProgress);
                double waveOpacity = (1.0 - waveProgress).clamp(0.0, 1.0);

                return Container(
                  width: waveSize,
                  height: waveSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: secondaryGlow.withValues(alpha: waveOpacity * 0.15),
                      width: 1.5,
                    ),
                  ),
                );
              }),

              // 2. Outer Dashed Ring rotating clockwise (Electric Indigo)
              Transform.rotate(
                angle: rotVal * 2 * math.pi,
                child: SizedBox(
                  width: widget.size * 0.9,
                  height: widget.size * 0.9,
                  child: CustomPaint(
                    painter: _DashedCirclePainter(
                      color: secondaryGlow.withValues(alpha: 0.4),
                      dashCount: 20,
                      strokeWidth: 2,
                    ),
                  ),
                ),
              ),

              // 3. Middle Dashed Ring rotating counter-clockwise (Cyan)
              Transform.rotate(
                angle: -rotVal * 3 * math.pi,
                child: SizedBox(
                  width: widget.size * 0.72,
                  height: widget.size * 0.72,
                  child: CustomPaint(
                    painter: _DashedCirclePainter(
                      color: tertiaryGlow.withValues(alpha: 0.5),
                      dashCount: 12,
                      strokeWidth: 1.5,
                    ),
                  ),
                ),
              ),

              // Orbiting particle 1 (Cyan) on Middle Ring
              Transform.rotate(
                angle: -rotVal * 3 * math.pi,
                child: SizedBox(
                  width: widget.size * 0.72,
                  height: widget.size * 0.72,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tertiaryGlow,
                        boxShadow: [
                          BoxShadow(
                            color: tertiaryGlow,
                            blurRadius: 5,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // 4. Inner Orbiting Ring rotating clockwise (Golden Amber)
              Transform.rotate(
                angle: rotVal * 5 * math.pi,
                child: SizedBox(
                  width: widget.size * 0.55,
                  height: widget.size * 0.55,
                  child: CustomPaint(
                    painter: _DashedCirclePainter(
                      color: primaryGlow.withValues(alpha: 0.6),
                      dashCount: 8,
                      strokeWidth: 1.5,
                    ),
                  ),
                ),
              ),

              // Orbiting particle 2 (Amber) on Inner Ring
              Transform.rotate(
                angle: rotVal * 5 * math.pi,
                child: SizedBox(
                  width: widget.size * 0.55,
                  height: widget.size * 0.55,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: primaryGlow,
                        boxShadow: [
                          BoxShadow(
                            color: primaryGlow,
                            blurRadius: 4,
                            spreadRadius: 0.5,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // 5. Central Glowing Holographic Paper Document Scanner (AI Thinking effect)
              SizedBox(
                width: widget.size * 0.44,
                height: widget.size * 0.44,
                child: CustomPaint(
                  painter: _HolographicScannerPainter(
                    pulseValue: pulseVal,
                    primaryColor: primaryGlow,
                    secondaryColor: tertiaryGlow,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  final Color color;
  final int dashCount;
  final double strokeWidth;

  _DashedCirclePainter({
    required this.color,
    required this.dashCount,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final radius = size.width / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final totalAngle = 2 * math.pi;
    final dashAngle = totalAngle / (dashCount * 2);

    for (int i = 0; i < dashCount; i++) {
      final startAngle = i * 2 * dashAngle;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        dashAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.dashCount != dashCount ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class _HolographicScannerPainter extends CustomPainter {
  final double pulseValue;
  final Color primaryColor;
  final Color secondaryColor;

  _HolographicScannerPainter({
    required this.pulseValue,
    required this.primaryColor,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final center = Offset(width / 2, height / 2);
    final radius = width * 0.44;

    // 1. Draw glowing circular background
    final bgPaint = Paint()
      ..color = secondaryColor.withValues(alpha: 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawCircle(center, radius, bgPaint);

    // Draw glassmorphic base circle
    final glassPaint = Paint()
      ..color = const Color(0xFF070B19).withValues(alpha: 0.88)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, glassPaint);

    // Draw glowing neon circular border
    final borderPaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(center, radius, borderPaint);

    // 2. Draw highly stylized glowing vector document symbol in the center
    final docWidth = radius * 0.9;
    final docHeight = radius * 1.1;
    final docRect = Rect.fromCenter(center: center, width: docWidth, height: docHeight);
    
    // Draw vector document outline with rounded corners
    final docPath = Path();
    const r = 5.0;
    // Draw page with a folded top-right corner
    final docLeft = docRect.left;
    final docRight = docRect.right;
    final docTop = docRect.top;
    final docBottom = docRect.bottom;
    
    // We fold the top-right corner
    const foldSize = 7.0;
    docPath.moveTo(docLeft + r, docTop);
    docPath.lineTo(docRight - foldSize, docTop);
    docPath.lineTo(docRight, docTop + foldSize);
    docPath.lineTo(docRight, docBottom - r);
    docPath.quadraticBezierTo(docRight, docBottom, docRight - r, docBottom);
    docPath.lineTo(docLeft + r, docBottom);
    docPath.quadraticBezierTo(docLeft, docBottom, docLeft, docBottom - r);
    docPath.lineTo(docLeft, docTop + r);
    docPath.quadraticBezierTo(docLeft, docTop, docLeft + r, docTop);
    
    final docOutlinePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(docPath, docOutlinePaint);

    // Draw the folded corner flap
    final flapPath = Path()
      ..moveTo(docRight - foldSize, docTop)
      ..lineTo(docRight - foldSize, docTop + foldSize)
      ..lineTo(docRight, docTop + foldSize);
    canvas.drawPath(flapPath, docOutlinePaint);

    // 3. Draw text lines inside document
    final linePaint = Paint()..style = PaintingStyle.fill;
    // Laser sweep Y position
    final laserY = center.dy - docHeight/2 + docHeight * (0.15 + 0.7 * (0.5 + 0.5 * math.sin(pulseValue * 2 * math.pi)));

    final List<double> lineYPositions = [
      center.dy - docHeight * 0.23,
      center.dy - docHeight * 0.03,
      center.dy + docHeight * 0.17,
      center.dy + docHeight * 0.35,
    ];

    final List<double> lineWidths = [
      docWidth * 0.6,
      docWidth * 0.75,
      docWidth * 0.68,
      docWidth * 0.45,
    ];

    for (int i = 0; i < lineYPositions.length; i++) {
      final yPos = lineYPositions[i];
      final lineW = lineWidths[i];
      const lineH = 2.0;
      final lineRect = Rect.fromCenter(center: Offset(center.dx, yPos), width: lineW, height: lineH);

      // Check proximity to laser for glowing effect
      final dist = (yPos - laserY).abs();
      if (dist < 6.0) {
        linePaint.color = primaryColor;
      } else {
        linePaint.color = Colors.white.withValues(alpha: 0.2);
      }
      canvas.drawRRect(RRect.fromRectAndRadius(lineRect, const Radius.circular(1)), linePaint);
    }

    // 4. Draw Sweeping Laser Line inside the document
    final laserPaint = Paint()
      ..color = primaryColor
      ..strokeWidth = 1.5;

    final laserGlowPaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    canvas.drawRect(
      Rect.fromLTRB(docLeft + 2, laserY - 2, docRight - 2, laserY + 2),
      laserGlowPaint,
    );
    canvas.drawLine(
      Offset(docLeft + 2, laserY),
      Offset(docRight - 2, laserY),
      laserPaint,
    );

    // 5. Draw Orbiting Synapses ("Thinking" nodes) inside the glass circle
    const numSynapses = 3;
    final synapsePaint = Paint()..style = PaintingStyle.fill;
    final lineConnectorPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    for (int i = 0; i < numSynapses; i++) {
      final angle = (pulseValue * 2 * math.pi) + (i * 2 * math.pi / numSynapses);
      final dist = radius * 0.75;
      final synX = center.dx + math.cos(angle) * dist;
      final synY = center.dy + math.sin(angle) * dist;
      final synOffset = Offset(synX, synY);

      // Draw faint connection line to document center
      lineConnectorPaint.color = primaryColor.withValues(
        alpha: 0.15 + 0.1 * math.sin(pulseValue * 2 * math.pi + i),
      );
      canvas.drawLine(center, synOffset, lineConnectorPaint);

      // Draw synapse node
      synapsePaint.color = i % 2 == 0 ? primaryColor : secondaryColor;
      canvas.drawCircle(
        synOffset,
        3.0 + 1.0 * math.sin(pulseValue * 2 * math.pi * 2 + i),
        synapsePaint,
      );

      // Draw synapse glow outer ring
      final synapseGlow = Paint()
        ..color = synapsePaint.color.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
      canvas.drawCircle(synOffset, 5.0, synapseGlow);
    }
  }

  @override
  bool shouldRepaint(covariant _HolographicScannerPainter oldDelegate) {
    return oldDelegate.pulseValue != pulseValue ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor;
  }
}
