import 'dart:math';
import 'package:flutter/material.dart';
import '../utils/ocr_theme.dart';

class ScanningAnimation extends StatefulWidget {
  final int currentPage;
  final int totalPages;
  final double progress;

  const ScanningAnimation({
    Key? key,
    required this.currentPage,
    required this.totalPages,
    required this.progress,
  }) : super(key: key);

  @override
  State<ScanningAnimation> createState() => _ScanningAnimationState();
}

class _ScanningAnimationState extends State<ScanningAnimation>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _scanController;

  @override
  void initState() {
    super.initState();
    // Pulse animation for the document area
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.02).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Sweeping scan line
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The main circular progress and document area
          SizedBox(
            width: 180,
            height: 180,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Inner Document
                ScaleTransition(
                  scale: _pulseAnimation,
                  child: Container(
                    width: 120,
                    height: 160,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: OcrTheme.border(context), width: 1.5),
                    ),
                    clipBehavior: Clip.hardEdge,
                    child: Stack(
                      children: [
                        Center(
                          child: Icon(
                            Icons.description,
                            size: 48,
                            color: OcrTheme.textPrimary(context).withOpacity(0.15),
                          ),
                        ),
                        // Scan line with gradient trail
                        AnimatedBuilder(
                          animation: _scanController,
                          builder: (context, child) {
                            final yOffset = _scanController.value * 200 - 30;
                            return Positioned(
                              top: yOffset,
                              left: 0,
                              right: 0,
                              child: Column(
                                children: [
                                  Container(
                                    height: 30,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          OcrTheme.accent(context).withOpacity(0.06),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Container(
                                    height: 2,
                                    decoration: BoxDecoration(
                                      color: OcrTheme.accent(context),
                                      boxShadow: [
                                        BoxShadow(
                                          color: OcrTheme.accent(context).withOpacity(0.15),
                                          blurRadius: 12,
                                          spreadRadius: 30,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                // Outer Progress Ring
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.0, end: widget.progress),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  builder: (context, val, child) {
                    return CustomPaint(
                      size: const Size(180, 180),
                      painter: _ProgressRingPainter(
                        progress: val,
                        activeColor: OcrTheme.textPrimary(context),
                        bgColor: OcrTheme.textPrimary(context).withOpacity(0.08),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          // Percentage
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: widget.progress),
            duration: const Duration(milliseconds: 500),
            builder: (context, val, child) {
              return Text(
                '${(val * 100).toInt()}%',
                style: OcrTheme.headline(context).copyWith(fontSize: 16),
              );
            },
          ),
          const SizedBox(height: 8),
          // Status Text
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Row(
              key: ValueKey(widget.currentPage),
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Scanning page ${widget.currentPage} of ${widget.totalPages}',
                  style: OcrTheme.body(context),
                ),
                const SizedBox(width: 4),
                const _AnimatedDots(),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Page completion pills
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(widget.totalPages, (index) {
              final isComplete = index < widget.currentPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                width: isComplete ? 28 : 10,
                height: 10,
                decoration: BoxDecoration(
                  color: isComplete
                      ? OcrTheme.textPrimary(context)
                      : OcrTheme.textPrimary(context).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(5),
                ),
              );
            }),
          ),
          const SizedBox(height: 48),
          // Privacy Note
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, size: 14, color: OcrTheme.textTertiary(context)),
              const SizedBox(width: 6),
              Text(
                'Processing on your device. No data uploaded.',
                style: OcrTheme.body(context).copyWith(
                  fontSize: 12,
                  color: OcrTheme.textTertiary(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnimatedDots extends StatefulWidget {
  const _AnimatedDots({Key? key}) : super(key: key);

  @override
  State<_AnimatedDots> createState() => _AnimatedDotsState();
}

class _AnimatedDotsState extends State<_AnimatedDots>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      3,
      (index) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 600),
      ),
    );

    for (int i = 0; i < 3; i++) {
      Future.delayed(Duration(milliseconds: i * 200), () {
        if (mounted) _controllers[i].repeat(reverse: true);
      });
    }
  }

  @override
  void dispose() {
    for (var c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        return AnimatedBuilder(
          animation: _controllers[index],
          builder: (context, child) {
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: OcrTheme.textPrimary(context).withOpacity(
                  0.3 + (_controllers[index].value * 0.7),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color bgColor;

  _ProgressRingPainter({
    required this.progress,
    required this.activeColor,
    required this.bgColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final bgPaint = Paint()
      ..color = bgColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    // Draw background ring
    canvas.drawCircle(center, radius, bgPaint);

    // Draw active arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2, // Start at top
      progress * 2 * pi, // Sweep based on progress
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.bgColor != bgColor;
  }
}
