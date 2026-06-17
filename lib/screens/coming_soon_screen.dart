import '../utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;

class ComingSoonScreen extends StatefulWidget {
  const ComingSoonScreen({super.key});

  @override
  State<ComingSoonScreen> createState() => _ComingSoonScreenState();
}

class _ComingSoonScreenState extends State<ComingSoonScreen>
    with TickerProviderStateMixin {
  late AnimationController _glitchController;
  late AnimationController _pulseController;
  late AnimationController _shimmerController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _shimmerAnimation;

  final _random = math.Random();

  @override
  void initState() {
    super.initState();

    // Glitch effect - rapid, irregular
    _glitchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          Future.delayed(
            Duration(milliseconds: 800 + _random.nextInt(2000)),
            () {
              if (mounted) _glitchController.forward(from: 0);
            },
          );
        }
      });
    _glitchController.forward();

    // Pulse glow effect
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Shimmer sweep effect
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();
    _shimmerAnimation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _shimmerController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _glitchController.dispose();
    _pulseController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ResponsiveContent(
        child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0D0D0D),
              Color(0xFF1A1A2E),
              Color(0xFF16213E),
              Color(0xFF0D0D0D),
            ],
            stops: [0.0, 0.3, 0.7, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // Background grid pattern
            _buildGridPattern(),

            // Floating particles
            ..._buildParticles(),

            // Floating OCR text particles
            ..._buildOcrParticles(),

            // Main content
            SafeArea(
              child: Column(
                children: [
                  // Back button
                  Align(
  alignment: Alignment.topLeft,
  child: Padding(
    padding: const EdgeInsets.all(8),
    child: Transform.scale(
      scale: 1.5, // Scale factor (1.0 = normal, 1.5 = 50% larger)
      child: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white70),
        onPressed: () => Navigator.pop(context),
      ),
    ),
  ),
),

                  const Spacer(flex: 1),
                  // Holographic OCR Motion Graphic
                  const SizedBox(
                    width: 180,
                    height: 180,
                    child: _OcrHologramScannerWidget(),
                  ),
                  const Spacer(flex: 1),

                  // Glitch "COMING SOON" title
                  AnimatedBuilder(
                    animation: _glitchController,
                    builder: (context, child) {
                      final glitchActive = _glitchController.isAnimating &&
                          _glitchController.value > 0.2 &&
                          _glitchController.value < 0.8;
                      return Stack(
                        children: [
                          // Red shadow layer (glitch)
                          if (glitchActive)
                            Transform.translate(
                              offset: Offset(
                                _random.nextDouble() * 6 - 3,
                                _random.nextDouble() * 4 - 2,
                              ),
                              child: Text(
                                'COMING SOON',
                                style: TextStyle(
                                  fontSize: 42,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.red.withValues(alpha: 0.5),
                                  letterSpacing: 6,
                                ),
                              ),
                            ),
                          // Cyan shadow layer (glitch)
                          if (glitchActive)
                            Transform.translate(
                              offset: Offset(
                                _random.nextDouble() * -6 + 3,
                                _random.nextDouble() * -4 + 2,
                              ),
                              child: Text(
                                'COMING SOON',
                                style: TextStyle(
                                  fontSize: 42,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.cyan.withValues(alpha: 0.5),
                                  letterSpacing: 6,
                                ),
                              ),
                            ),
                          // Main text
                          AnimatedBuilder(
                            animation: _shimmerAnimation,
                            builder: (context, child) {
                              return ShaderMask(
                                shaderCallback: (bounds) {
                                  return LinearGradient(
                                    begin: Alignment(_shimmerAnimation.value - 1, 0),
                                    end: Alignment(_shimmerAnimation.value, 0),
                                    colors: const [
                                      Colors.white,
                                      Color(0xFFE0E0E0),
                                      Colors.white,
                                    ],
                                  ).createShader(bounds);
                                },
                                child: const Text(
                                  'COMING SOON',
                                  style: TextStyle(
                                    fontSize: 42,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    letterSpacing: 6,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // Animated divider line
                  AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) {
                      return Container(
                        width: 120,
                        height: 2,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              Colors.white.withValues(alpha: _pulseAnimation.value),
                              Colors.transparent,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(1),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 32),

                  // Description
                  AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) {
                      return Opacity(
                        opacity: 0.5 + (_pulseAnimation.value * 0.3),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 40),
                          child: Text(
                            'This update is coming soon!\nBe excited — something amazing is\non its way.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white70,
                              height: 1.6,
                              letterSpacing: 0.5,
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 48),

                  // Animated dots
                  _buildLoadingDots(),

                  const Spacer(flex: 3),

                  // Footer
                  Padding(
                    padding: const EdgeInsets.only(bottom: 32),
                    child: Text(
                      'MediPackages',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.2),
                        letterSpacing: 4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildGridPattern() {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return CustomPaint(
          size: MediaQuery.of(context).size,
          painter: _GridPainter(
            opacity: 0.03 + (_pulseAnimation.value * 0.02),
          ),
        );
      },
    );
  }

  List<Widget> _buildParticles() {
    return List.generate(8, (index) {
      final top = _random.nextDouble() * 600 + 50;
      final left = _random.nextDouble() * 350 + 20;
      final size = _random.nextDouble() * 3 + 1;
      return Positioned(
        top: top,
        left: left,
        child: AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            final double particleOpacity = (_pulseAnimation.value * 0.4).clamp(0.0, 1.0);
            return Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: particleOpacity),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.3 * particleOpacity),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
            );
          },
        ),
      );
    });
  }

  Widget _buildLoadingDots() {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final delay = index * 0.3;
            final value = ((_pulseController.value + delay) % 1.0);
            final opacity = (math.sin(value * math.pi)).clamp(0.2, 1.0);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: opacity.toDouble()),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }

  List<Widget> _buildOcrParticles() {
    final List<String> ocrTokens = [
      'PMJAY', 'MAA Yojana', 'Rx: Medical', '₹45,000', 'TKR', 'Hernia',
      'SB039A', 'Scanning...', 'OCR Engine', 'Extracting...', 'Rate List'
    ];
    return List.generate(ocrTokens.length, (index) {
      final text = ocrTokens[index];
      // Seed coordinates
      final top = _random.nextDouble() * 550 + 100;
      final left = _random.nextDouble() * 320 + 20;
      final size = _random.nextDouble() * 4 + 10; // Font size 10 to 14
      final rotation = _random.nextDouble() * 0.4 - 0.2;

      return Positioned(
        top: top,
        left: left,
        child: AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            // Pulse opacity slightly and slide upwards/sideways
            final opacity = ((_pulseAnimation.value * 0.15) + 0.05).clamp(0.0, 1.0);
            return Transform.rotate(
              angle: rotation,
              child: Text(
                text,
                style: TextStyle(
                  color: Colors.cyan.withValues(alpha: 0.8 * opacity),
                  fontSize: size,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  fontFamily: 'monospace',
                ),
              ),
            );
          },
        ),
      );
    });
  }
}

class _OcrHologramScannerWidget extends StatefulWidget {
  const _OcrHologramScannerWidget();

  @override
  State<_OcrHologramScannerWidget> createState() => _OcrHologramScannerWidgetState();
}

class _OcrHologramScannerWidgetState extends State<_OcrHologramScannerWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: _OcrHologramPainter(
            animationValue: _controller.value,
            primaryColor: const Color(0xFFF59E0B),   // Amber
            secondaryColor: const Color(0xFF06B6D4), // Cyan
          ),
        );
      },
    );
  }
}

class _OcrHologramPainter extends CustomPainter {
  final double animationValue;
  final Color primaryColor;
  final Color secondaryColor;

  _OcrHologramPainter({
    required this.animationValue,
    required this.primaryColor,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);
    final maxRadius = math.min(w, h) * 0.45;

    // 1. Draw glowing radar scan line sweep
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        colors: [
          secondaryColor.withValues(alpha: 0.0),
          secondaryColor.withValues(alpha: 0.25),
          secondaryColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
        transform: GradientRotation(animationValue * 2 * math.pi),
      ).createShader(Rect.fromCircle(center: center, radius: maxRadius));
    
    canvas.drawCircle(center, maxRadius, sweepPaint);

    // 2. Draw outer dashed orbits
    final orbitPaint = Paint()
      ..color = secondaryColor.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, maxRadius, orbitPaint);
    canvas.drawCircle(center, maxRadius * 0.8, orbitPaint);

    // Draw orbiting data packet nodes
    final nodePaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 3; i++) {
      final angle = (animationValue * 2 * math.pi) + (i * 2 * math.pi / 3);
      final r = maxRadius * 0.8;
      final nodeX = center.dx + math.cos(angle) * r;
      final nodeY = center.dy + math.sin(angle) * r;
      nodePaint.color = i % 2 == 0 ? primaryColor : secondaryColor;
      canvas.drawCircle(Offset(nodeX, nodeY), 4, nodePaint);
      canvas.drawCircle(Offset(nodeX, nodeY), 7, Paint()..color = nodePaint.color.withValues(alpha: 0.25)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
    }

    // 3. Draw a 3D-angled prescription paper sheet in the center
    canvas.save();
    canvas.translate(center.dx, center.dy);
    // Apply isometric tilt and slow rocking motion
    final tiltAngle = 0.08 * math.sin(animationValue * 2 * math.pi);
    canvas.rotate(0.2 + tiltAngle);

    final docW = maxRadius * 0.7;
    final docH = maxRadius * 0.9;
    final docRect = Rect.fromCenter(center: const Offset(0, 0), width: docW, height: docH);
    final docRRect = RRect.fromRectAndRadius(docRect, const Radius.circular(6));

    // Transparent document backing with glowing amber edges
    canvas.drawRRect(docRRect, Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.85));
    canvas.drawRRect(docRRect, Paint()
      ..color = primaryColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
    );

    // Draw document text lines (simulating prescription details)
    final linePaint = Paint()..style = PaintingStyle.fill;
    final laserY = docRect.top + docH * (0.15 + 0.7 * (0.5 + 0.5 * math.sin(animationValue * 2 * math.pi * 1.5)));

    final lineOffsets = [-docH * 0.25, -docH * 0.08, docH * 0.08, docH * 0.25];
    final lineWidths = [docW * 0.5, docW * 0.7, docW * 0.65, docW * 0.4];

    for (int i = 0; i < lineOffsets.length; i++) {
      final y = lineOffsets[i];
      final lineW = lineWidths[i];
      final lineRect = Rect.fromCenter(center: Offset(0, y), width: lineW, height: 2.0);
      
      // Proximity to laser line makes text lines glow bright cyan
      final dist = (y - laserY).abs();
      linePaint.color = dist < 5.0 ? secondaryColor : Colors.white.withValues(alpha: 0.25);
      canvas.drawRRect(RRect.fromRectAndRadius(lineRect, const Radius.circular(1)), linePaint);
    }

    // Draw sweeping green/cyan laser line
    final laserPaint = Paint()
      ..color = secondaryColor
      ..strokeWidth = 1.5;
    final laserGlow = Paint()
      ..color = secondaryColor.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    canvas.drawRect(
      Rect.fromLTRB(docRect.left + 2, laserY - 2, docRect.right - 2, laserY + 2),
      laserGlow,
    );
    canvas.drawLine(
      Offset(docRect.left + 2, laserY),
      Offset(docRect.right - 2, laserY),
      laserPaint,
    );

    // Draw camera crop corners overlay around the document
    final cropPaint = Paint()
      ..color = secondaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final cropLen = docW * 0.15;
    // Top-Left crop
    canvas.drawPath(Path()
      ..moveTo(docRect.left - 4, docRect.top - 4 + cropLen)
      ..lineTo(docRect.left - 4, docRect.top - 4)
      ..lineTo(docRect.left - 4 + cropLen, docRect.top - 4),
      cropPaint,
    );
    // Top-Right crop
    canvas.drawPath(Path()
      ..moveTo(docRect.right + 4 - cropLen, docRect.top - 4)
      ..lineTo(docRect.right + 4, docRect.top - 4)
      ..lineTo(docRect.right + 4, docRect.top - 4 + cropLen),
      cropPaint,
    );
    // Bottom-Left crop
    canvas.drawPath(Path()
      ..moveTo(docRect.left - 4, docRect.bottom + 4 - cropLen)
      ..lineTo(docRect.left - 4, docRect.bottom + 4)
      ..lineTo(docRect.left - 4 + cropLen, docRect.bottom + 4),
      cropPaint,
    );
    // Bottom-Right crop
    canvas.drawPath(Path()
      ..moveTo(docRect.right + 4 - cropLen, docRect.bottom + 4)
      ..lineTo(docRect.right + 4, docRect.bottom + 4)
      ..lineTo(docRect.right + 4, docRect.bottom + 4 - cropLen),
      cropPaint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OcrHologramPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor;
  }
}

class _GridPainter extends CustomPainter {
  final double opacity;
  _GridPainter({required this.opacity});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
      ..strokeWidth = 0.5;

    const spacing = 40.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.opacity != opacity;
}
