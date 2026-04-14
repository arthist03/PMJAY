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

                  const Spacer(flex: 2),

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
                                  color: Colors.red.withOpacity(0.5),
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
                                  color: Colors.cyan.withOpacity(0.5),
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
                              Colors.white.withOpacity(_pulseAnimation.value),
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
                        color: Colors.white.withOpacity(0.2),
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
        return Opacity(
          opacity: 0.03 + (_pulseAnimation.value * 0.02),
          child: CustomPaint(
            size: MediaQuery.of(context).size,
            painter: _GridPainter(),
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
            return Opacity(
              opacity: (_pulseAnimation.value * 0.4).clamp(0.0, 1.0),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withOpacity(0.3),
                      blurRadius: 6,
                      spreadRadius: 1,
                    ),
                  ],
                ),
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
                color: Colors.white.withOpacity(opacity.toDouble()),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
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
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
