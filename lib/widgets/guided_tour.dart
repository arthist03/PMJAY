import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GuidedTourStep {
  final GlobalKey targetKey;
  final String title;
  final String description;
  final IconData icon;
  final Color themeColor;

  const GuidedTourStep({
    required this.targetKey,
    required this.title,
    required this.description,
    required this.icon,
    required this.themeColor,
  });
}

class GuidedTour {
  static const String _tourCompletedKey = 'guided_tour_completed_v1';

  static Future<void> showIfNeeded(
    BuildContext context, {
    required List<GuidedTourStep> steps,
    bool force = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Check if tour already completed (skip check if forced)
    if (!force && prefs.getBool(_tourCompletedKey) == true) {
      return;
    }

    // Wait slightly for layout to settle
    await Future.delayed(const Duration(milliseconds: 1000));
    if (!context.mounted) return;

    OverlayEntry? entry;

    entry = OverlayEntry(
      builder: (context) {
        return GuidedTourOverlay(
          steps: steps,
          onFinish: () async {
            entry?.remove();
            await prefs.setBool(_tourCompletedKey, true);
          },
          onSkip: () async {
            entry?.remove();
            await prefs.setBool(_tourCompletedKey, true);
          },
        );
      },
    );

    Overlay.of(context).insert(entry);
  }
}

class GuidedTourOverlay extends StatefulWidget {
  final List<GuidedTourStep> steps;
  final VoidCallback onFinish;
  final VoidCallback onSkip;

  const GuidedTourOverlay({
    super.key,
    required this.steps,
    required this.onFinish,
    required this.onSkip,
  });

  @override
  State<GuidedTourOverlay> createState() => _GuidedTourOverlayState();
}

class _GuidedTourOverlayState extends State<GuidedTourOverlay>
    with SingleTickerProviderStateMixin {
  int _currentStepIndex = 0;
  Rect? _prevRect;
  Rect? _currentRect;
  
  // Custom tooltip height approximation
  static const double _tooltipApproxHeight = 175.0;

  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOutSine),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateTargetRect();
    });
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  void _updateTargetRect() {
    if (!mounted || widget.steps.isEmpty) return;
    
    final step = widget.steps[_currentStepIndex];
    final key = step.targetKey;
    final context = key.currentContext;

    setState(() {
      _prevRect = _currentRect;
      if (context != null) {
        final renderBox = context.findRenderObject() as RenderBox?;
        if (renderBox != null) {
          final position = renderBox.localToGlobal(Offset.zero);
          _currentRect = position & renderBox.size;
          return;
        }
      }
      _currentRect = null;
    });
  }

  void _nextStep() {
    if (_currentStepIndex < widget.steps.length - 1) {
      setState(() {
        _currentStepIndex++;
      });
      // Allow frame to build then update position
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _updateTargetRect();
      });
    } else {
      widget.onFinish();
    }
  }

  void _prevStep() {
    if (_currentStepIndex > 0) {
      setState(() {
        _currentStepIndex--;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _updateTargetRect();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.steps.isEmpty) return const SizedBox.shrink();

    final step = widget.steps[_currentStepIndex];
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final screenHeight = mediaQuery.size.height;
    
    // Default rect at center of screen if target is missing
    final defaultRect = Rect.fromCenter(
      center: Offset(screenWidth / 2, screenHeight / 2),
      width: 10,
      height: 10,
    );

    final targetRectForTween = _currentRect ?? defaultRect;

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // 1. Semi-transparent backdrop with animated spotlight cutout
          TweenAnimationBuilder<Rect?>(
            tween: RectTween(begin: _prevRect ?? targetRectForTween, end: targetRectForTween),
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOutCubic,
            builder: (context, animRect, child) {
              final activeRect = animRect ?? defaultRect;
              return RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _glowAnimation,
                  builder: (context, child) {
                    return CustomPaint(
                      size: Size(screenWidth, screenHeight),
                      painter: SpotlightPainter(
                        spotlightRect: activeRect,
                        barrierOpacity: 0.65,
                        barrierColor: const Color(0xFF0F172A), // Premium dark slate overlay
                        glowColor: step.themeColor,
                        hasSpotlight: _currentRect != null,
                        glowPulseValue: _glowAnimation.value,
                      ),
                    );
                  },
                ),
              );
            },
          ),

          // 2. Click shield (prevents interaction with elements behind it)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
            ),
          ),

          // 3. Floating Tooltip container positioned relative to active widget
          TweenAnimationBuilder<Rect?>(
            tween: RectTween(begin: _prevRect ?? targetRectForTween, end: targetRectForTween),
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOutCubic,
            builder: (context, animRect, child) {
              final rect = animRect ?? defaultRect;
              
              double? top;
              double? bottom;
              const spacing = 18.0;

              // Decide if it should go above or below the highlighted widget
              if (_currentRect == null) {
                // Center tooltip if no target is found
                top = (screenHeight - _tooltipApproxHeight) / 2;
              } else {
                final spaceBelow = screenHeight - rect.bottom;
                final spaceAbove = rect.top;

                if (spaceBelow > _tooltipApproxHeight + spacing + 30) {
                  top = rect.bottom + spacing;
                } else if (spaceAbove > _tooltipApproxHeight + spacing + 30) {
                  bottom = (screenHeight - rect.top) + spacing;
                } else {
                  // Fallback: place below but offset a bit, or center
                  top = rect.bottom + spacing;
                }
              }

              return AnimatedPositioned(
                duration: const Duration(milliseconds: 150),
                left: 16,
                right: 16,
                top: top,
                bottom: bottom,
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: _buildTooltipCard(context, step),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTooltipCard(BuildContext context, GuidedTourStep step) {
    final isLastStep = _currentStepIndex == widget.steps.length - 1;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B), // Premium dark slate card
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: step.themeColor.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: step.themeColor.withValues(alpha: 0.15),
            blurRadius: 25,
            spreadRadius: 2,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (Widget child, Animation<double> animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.0, 0.05),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
                  child: child,
                ),
              );
            },
            child: Padding(
              key: ValueKey<int>(_currentStepIndex),
              padding: const EdgeInsets.all(18.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header (Icon & Title & Step count)
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: step.themeColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          step.icon,
                          color: step.themeColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          step.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${_currentStepIndex + 1}/${widget.steps.length}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Description
                  Text(
                    step.description,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: Color(0xFFCBD5E1), // Slate 300
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Footer (Buttons & Dots)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Skip button or Dots indicators
                      _currentStepIndex == 0
                          ? TextButton(
                              onPressed: widget.onSkip,
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white60,
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(50, 30),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Skip Tour',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            )
                          : TextButton.icon(
                              onPressed: _prevStep,
                              icon: const Icon(Icons.arrow_back_rounded, size: 14),
                              label: const Text('Back'),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white70,
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(60, 30),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ),

                      // Page Indicator Dots
                      Row(
                        children: List.generate(
                          widget.steps.length,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: index == _currentStepIndex ? 14 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: index == _currentStepIndex
                                  ? step.themeColor
                                  : Colors.white24,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),

                      // Next/Finish button
                      ElevatedButton(
                        onPressed: _nextStep,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: step.themeColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(isLastStep ? 'Get Started' : 'Next'),
                            if (!isLastStep) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.arrow_forward_rounded, size: 14),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SpotlightPainter extends CustomPainter {
  final Rect spotlightRect;
  final double barrierOpacity;
  final Color barrierColor;
  final Color glowColor;
  final bool hasSpotlight;
  final double glowPulseValue;

  SpotlightPainter({
    required this.spotlightRect,
    required this.barrierOpacity,
    required this.barrierColor,
    required this.glowColor,
    required this.hasSpotlight,
    this.glowPulseValue = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = barrierColor.withValues(alpha: barrierOpacity)
      ..style = PaintingStyle.fill;

    final backgroundPath = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    if (!hasSpotlight) {
      canvas.drawPath(backgroundPath, paint);
      return;
    }

    final spotlightPath = Path()
      ..addRRect(RRect.fromRectAndRadius(
        spotlightRect.inflate(8),
        const Radius.circular(12),
      ));

    // Combine using difference to get the overlay with a cutout
    final combinedPath = Path.combine(PathOperation.difference, backgroundPath, spotlightPath);
    canvas.drawPath(combinedPath, paint);

    // Draw glowing border around spotlight with breathing animation
    final opacity = 0.35 + (glowPulseValue * 0.45);
    final strokeWidth = 1.5 + (glowPulseValue * 2.5);
    final glowPaint = Paint()
      ..color = glowColor.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        spotlightRect.inflate(8),
        const Radius.circular(12),
      ),
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant SpotlightPainter oldDelegate) {
    return oldDelegate.spotlightRect != spotlightRect ||
        oldDelegate.barrierOpacity != barrierOpacity ||
        oldDelegate.barrierColor != barrierColor ||
        oldDelegate.glowColor != glowColor ||
        oldDelegate.hasSpotlight != hasSpotlight ||
        oldDelegate.glowPulseValue != glowPulseValue;
  }
}
