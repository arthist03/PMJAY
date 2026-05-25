import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../utils/ocr_theme.dart';

/// ─────────────────────────────────────────────────────
///  SCANNING ANIMATION — Responsive + Mobile-Optimized
/// ─────────────────────────────────────────────────────
class ScanningAnimation extends StatefulWidget {
  final int currentPage;
  final int totalPages;
  final double progress; // 0.0 → 1.0
  final String? pipelineStatus;

  const ScanningAnimation({
    Key? key,
    required this.currentPage,
    required this.totalPages,
    required this.progress,
    this.pipelineStatus,
  }) : super(key: key);

  @override
  State<ScanningAnimation> createState() => _ScanningAnimationState();
}

class _ScanningAnimationState extends State<ScanningAnimation>
    with TickerProviderStateMixin {
  // ── Only 2 looping controllers (down from 5) — halves ticker load ──
  late final AnimationController _fastLoop; // pulse + glow
  late final AnimationController _slowLoop; // orbits + particles + waves
  late final AnimationController _stepEntry;

  late final Animation<double> _pulse;
  late final Animation<double> _glow;

  double _prevProgress = 0.0;

  static const _steps = <_AgentStep>[
    _AgentStep('Extracting Text', Icons.document_scanner_rounded),
    _AgentStep('AI Reasoning', Icons.psychology_rounded),
    _AgentStep('Validating Structure', Icons.verified_rounded),
    _AgentStep('Matching Packages', Icons.inventory_2_rounded),
    _AgentStep('Finalizing Results', Icons.task_alt_rounded),
  ];

  @override
  void initState() {
    super.initState();

    _fastLoop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _slowLoop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6000),
    )..repeat();

    _stepEntry = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();

    _pulse = Tween<double>(begin: 0.94, end: 1.06).animate(
      CurvedAnimation(parent: _fastLoop, curve: Curves.easeInOutSine),
    );
    _glow = Tween<double>(begin: 0.3, end: 0.75).animate(
      CurvedAnimation(parent: _fastLoop, curve: Curves.easeInOutQuad),
    );
  }

  @override
  void didUpdateWidget(covariant ScanningAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_stepOf(widget.progress) != _stepOf(oldWidget.progress)) {
      _stepEntry.forward(from: 0);
    }
    _prevProgress = oldWidget.progress;
  }

  @override
  void dispose() {
    _fastLoop.dispose();
    _slowLoop.dispose();
    _stepEntry.dispose();
    super.dispose();
  }

  static int _stepOf(double p) {
    if (p < 0.15) return 0;
    if (p < 0.45) return 1;
    if (p < 0.65) return 2;
    if (p < 0.85) return 3;
    return 4;
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;
    final isCompact = sh < 700;

    // ── Responsive metrics ──
    final m = _Metrics(
      orbSize: (sw * 0.4).clamp(120.0, 200.0),
      cardWidth: (sw * 0.82).clamp(260.0, 360.0),
      cardPadH: (sw * 0.05).clamp(14.0, 24.0),
      cardPadV: isCompact ? 16.0 : 22.0,
      stepSpacing: isCompact ? 12.0 : 16.0,
      gapOrbCard: isCompact ? 28.0 : 40.0,
      gapCardFooter: isCompact ? 24.0 : 34.0,
      fontSize: (sw * 0.035).clamp(12.0, 15.0),
      percentSize: (sw * 0.055).clamp(18.0, 24.0),
      barWidth: (sw * 0.5).clamp(160.0, 220.0),
    );

    final step = _stepOf(widget.progress);
    final accent = OcrTheme.accent(context);

    return RepaintBoundary(
      child: Center(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(
            vertical: isCompact ? 16 : 24,
            horizontal: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Core Orb ──
              _OrbWidget(
                size: m.orbSize,
                fastLoop: _fastLoop,
                slowLoop: _slowLoop,
                pulse: _pulse,
                glow: _glow,
                accent: accent,
                bgColor: OcrTheme.bgPrimary(context),
                nodeColor: OcrTheme.textPrimary(context),
                progress: widget.progress,
              ),
              SizedBox(height: m.gapOrbCard),

              // ── Steps Card ──
              _StepsCard(
                metrics: m,
                step: step,
                accent: accent,
                stepEntry: _stepEntry,
              ),
              SizedBox(height: m.gapCardFooter),

              // ── Footer ──
              _Footer(
                metrics: m,
                prevProgress: _prevProgress,
                progress: widget.progress,
                currentPage: widget.currentPage,
                totalPages: widget.totalPages,
                accent: accent,
                pipelineStatus: widget.pipelineStatus,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ... unchanged metrics, orb, steps ...
class _Metrics {
  final double orbSize;
  final double cardWidth;
  final double cardPadH;
  final double cardPadV;
  final double stepSpacing;
  final double gapOrbCard;
  final double gapCardFooter;
  final double fontSize;
  final double percentSize;
  final double barWidth;

  const _Metrics({
    required this.orbSize,
    required this.cardWidth,
    required this.cardPadH,
    required this.cardPadV,
    required this.stepSpacing,
    required this.gapOrbCard,
    required this.gapCardFooter,
    required this.fontSize,
    required this.percentSize,
    required this.barWidth,
  });
}

// ═══════════════════════════════════════════════════════
//  ORB — Isolated RepaintBoundary + CustomPaint
// ═══════════════════════════════════════════════════════
class _OrbWidget extends StatelessWidget {
  final double size;
  final AnimationController fastLoop;
  final AnimationController slowLoop;
  final Animation<double> pulse;
  final Animation<double> glow;
  final Color accent;
  final Color bgColor;
  final Color nodeColor;
  final double progress;

  const _OrbWidget({
    required this.size,
    required this.fastLoop,
    required this.slowLoop,
    required this.pulse,
    required this.glow,
    required this.accent,
    required this.bgColor,
    required this.nodeColor,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: AnimatedBuilder(
          animation: Listenable.merge([fastLoop, slowLoop]),
          builder: (context, child) {
            return CustomPaint(
              painter: _OrbPainter(
                pulse: pulse.value,
                glow: glow.value,
                orbitPhase: slowLoop.value,
                wavePhase: slowLoop.value,
                particlePhase: slowLoop.value,
                accent: accent,
                bgColor: bgColor,
                nodeColor: nodeColor,
                progress: progress,
                canvasSize: size,
              ),
              child: child,
            );
          },
          // Icon is static — passed as child so it's not rebuilt per frame
          child: Center(
            child: ScaleTransition(
              scale: pulse,
              child: Icon(
                Icons.smart_toy_rounded,
                size: size * 0.22,
                color: accent.withValues(alpha: 0.9),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
//  STEPS CARD
// ═══════════════════════════════════════════════════════
class _StepsCard extends StatelessWidget {
  final _Metrics metrics;
  final int step;
  final Color accent;
  final AnimationController stepEntry;

  const _StepsCard({
    required this.metrics,
    required this.step,
    required this.accent,
    required this.stepEntry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: metrics.cardWidth,
      padding: EdgeInsets.symmetric(
        horizontal: metrics.cardPadH,
        vertical: metrics.cardPadV,
      ),
      decoration: BoxDecoration(
        color: OcrTheme.bgSecondary(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.12), width: 1),
        // No boxShadow — saves compositing on mobile GPU
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(_ScanningAnimationState._steps.length, (i) {
          return _StepRow(
            step: _ScanningAnimationState._steps[i],
            completed: i < step,
            active: i == step,
            accent: accent,
            isLast: i == _ScanningAnimationState._steps.length - 1,
            spacing: metrics.stepSpacing,
            fontSize: metrics.fontSize,
            entryAnim: i == step ? stepEntry : null,
          );
        }),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
//  STEP ROW
// ═══════════════════════════════════════════════════════
class _AgentStep {
  final String label;
  final IconData icon;
  const _AgentStep(this.label, this.icon);
}

class _StepRow extends StatelessWidget {
  final _AgentStep step;
  final bool completed;
  final bool active;
  final Color accent;
  final bool isLast;
  final double spacing;
  final double fontSize;
  final AnimationController? entryAnim;

  const _StepRow({
    required this.step,
    required this.completed,
    required this.active,
    required this.accent,
    required this.isLast,
    required this.spacing,
    required this.fontSize,
    this.entryAnim,
  });

  @override
  Widget build(BuildContext context) {
    Widget row = AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      margin: EdgeInsets.only(bottom: isLast ? 0 : spacing),
      padding: EdgeInsets.symmetric(
        horizontal: active ? 10 : 6,
        vertical: active ? 8 : 4,
      ),
      decoration: BoxDecoration(
        color: active ? accent.withValues(alpha: 0.08) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: active
            ? Border.all(color: accent.withValues(alpha: 0.18), width: 1)
            : null,
      ),
      child: Row(
        children: [
          // Indicator
          _Indicator(
            completed: completed,
            active: active,
            accent: accent,
            icon: step.icon,
          ),
          const SizedBox(width: 12),
          // Label
          Expanded(
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                fontFamily: OcrTheme.headline(context).fontFamily,
                fontSize: active ? fontSize + 1 : fontSize,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: completed
                    ? OcrTheme.textSecondary(context).withValues(alpha: 0.45)
                    : active
                        ? accent
                        : OcrTheme.textTertiary(context),
                decoration: completed ? TextDecoration.lineThrough : null,
                decorationColor:
                    OcrTheme.textTertiary(context).withValues(alpha: 0.35),
              ),
              child: Text(step.label),
            ),
          ),
          if (active) _PulsingDot(color: accent),
        ],
      ),
    );

    // Slide-in for active step
    if (active && entryAnim != null) {
      row = SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.04, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: entryAnim!,
          curve: Curves.easeOutCubic,
        )),
        child: FadeTransition(
          opacity: CurvedAnimation(parent: entryAnim!, curve: Curves.easeOut),
          child: row,
        ),
      );
    }

    return row;
  }
}

// ═══════════════════════════════════════════════════════
//  INDICATOR — No boxShadow, simple border
// ═══════════════════════════════════════════════════════
class _Indicator extends StatelessWidget {
  final bool completed;
  final bool active;
  final Color accent;
  final IconData icon;

  const _Indicator({
    required this.completed,
    required this.active,
    required this.accent,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: completed
            ? accent.withValues(alpha: 0.15)
            : active
                ? accent.withValues(alpha: 0.1)
                : Colors.transparent,
        border: Border.all(
          color: completed || active
              ? accent.withValues(alpha: completed ? 0.5 : 0.35)
              : OcrTheme.border(context),
          width: 1.5,
        ),
      ),
      child: Center(
        child: completed
            ? Icon(Icons.check_rounded, size: 14, color: accent)
            : active
                ? SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.8,
                      color: accent,
                    ),
                  )
                : Icon(icon, size: 13,
                    color: OcrTheme.textTertiary(context)),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
//  PULSING DOT — Lightweight, no shadow
// ═══════════════════════════════════════════════════════
class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color.withValues(alpha: 0.5 + _c.value * 0.5),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
//  FOOTER
// ═══════════════════════════════════════════════════════
class _Footer extends StatelessWidget {
  final _Metrics metrics;
  final double prevProgress;
  final double progress;
  final int currentPage;
  final int totalPages;
  final Color accent;
  final String? pipelineStatus;

  const _Footer({
    required this.metrics,
    required this.prevProgress,
    required this.progress,
    required this.currentPage,
    required this.totalPages,
    required this.accent,
    this.pipelineStatus,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: metrics.barWidth,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: prevProgress, end: progress),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, val, _) {
              return Column(
                children: [
                   if (pipelineStatus != null && pipelineStatus!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        pipelineStatus!,
                        textAlign: TextAlign.center,
                        style: OcrTheme.body(context).copyWith(
                          fontSize: metrics.fontSize,
                          color: accent.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  // Progress bar — flat, no shadows
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 5,
                      child: Stack(
                        children: [
                          Container(color: OcrTheme.border(context)),
                          FractionallySizedBox(
                            widthFactor: val.clamp(0.0, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                color: accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${(val * 100).toInt()}%',
                    style: OcrTheme.headline(context).copyWith(
                      fontSize: metrics.percentSize,
                      color: accent,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Page $currentPage of $totalPages',
          style: OcrTheme.body(context).copyWith(
            fontSize: metrics.fontSize - 2,
            color: OcrTheme.textTertiary(context),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_rounded,
                size: 12, color: OcrTheme.textTertiary(context)),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                'Local AI Processing · Zero Cloud Upload',
                style: OcrTheme.body(context).copyWith(
                  fontSize: metrics.fontSize - 2.5,
                  color: OcrTheme.textTertiary(context),
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════
//  CUSTOM PAINTER — All GPU, zero widget overhead
// ═══════════════════════════════════════════════════════
class _OrbPainter extends CustomPainter {
  final double pulse;
  final double glow;
  final double orbitPhase;
  final double wavePhase;
  final double particlePhase;
  final Color accent;
  final Color bgColor;
  final Color nodeColor;
  final double progress;
  final double canvasSize;

  // Pre-generated once — static + seeded = zero per-frame alloc
  static final _rng = Random(42);
  static final _particles = List.generate(
    12, // 12 instead of 20 — plenty for visual richness, light on GPU
    (_) => _Particle(
      angle: _rng.nextDouble() * 2 * pi,
      radius: 0.22 + _rng.nextDouble() * 0.35,
      speed: 0.3 + _rng.nextDouble() * 0.6,
      size: 0.012 + _rng.nextDouble() * 0.018,
      phase: _rng.nextDouble() * 2 * pi,
    ),
  );

  // Reusable paint objects — no GC pressure
  static final _pFill = Paint()..style = PaintingStyle.fill;
  static final _pStroke = Paint()..style = PaintingStyle.stroke;

  _OrbPainter({
    required this.pulse,
    required this.glow,
    required this.orbitPhase,
    required this.wavePhase,
    required this.particlePhase,
    required this.accent,
    required this.bgColor,
    required this.nodeColor,
    required this.progress,
    required this.canvasSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final u = size.width;

    _drawPulseWaves(canvas, c, u);
    _drawGlowHalo(canvas, c, u);
    _drawCoreCircle(canvas, c, u);
    _drawOrbitRings(canvas, c, u);
    _drawOrbitingNodes(canvas, c, u);
    _drawParticles(canvas, c, u);
    _drawProgressArc(canvas, c, u);
  }

  void _drawPulseWaves(Canvas canvas, Offset c, double u) {
    _pStroke
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    for (int i = 0; i < 2; i++) {
      final phase = (wavePhase + i * 0.5) % 1.0;
      _pStroke.color = accent.withValues(alpha: (1.0 - phase) * 0.09);
      canvas.drawCircle(c, u * (0.18 + phase * 0.3), _pStroke);
    }
  }

  void _drawGlowHalo(Canvas canvas, Offset c, double u) {
    _pFill
      ..shader = ui.Gradient.radial(
        c,
        u * 0.48,
        [accent.withValues(alpha: glow * 0.1), accent.withValues(alpha: 0)],
        [0.25, 1.0],
      );
    canvas.drawCircle(c, u * 0.48, _pFill);
    _pFill.shader = null;
  }

  void _drawCoreCircle(Canvas canvas, Offset c, double u) {
    final r = u * 0.23 * pulse;
    _pFill
      ..shader = ui.Gradient.radial(
        c,
        r,
        [
          accent.withValues(alpha: 0.2),
          accent.withValues(alpha: 0.04),
          bgColor.withValues(alpha: 0),
        ],
        [0.0, 0.6, 1.0],
      );
    canvas.drawCircle(c, r, _pFill);
    _pFill.shader = null;

    _pStroke
      ..color = accent.withValues(alpha: 0.16 + glow * 0.1)
      ..strokeWidth = 0.8;
    canvas.drawCircle(c, r * 0.85, _pStroke);
  }

  void _drawOrbitRings(Canvas canvas, Offset c, double u) {
    _pStroke
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;
    for (final f in [0.22, 0.33, 0.42]) {
      _pStroke.color = accent.withValues(alpha: 0.045);
      canvas.drawCircle(c, u * f, _pStroke);
    }
  }

  void _drawOrbitingNodes(Canvas canvas, Offset c, double u) {
    const rings = [
      _OrbitDef(radiusFrac: 0.22, count: 3, speed: 1.0, sizeFrac: 0.024),
      _OrbitDef(radiusFrac: 0.33, count: 3, speed: -0.55, sizeFrac: 0.019),
      _OrbitDef(radiusFrac: 0.42, count: 2, speed: 0.3, sizeFrac: 0.027),
    ];

    _pStroke
      ..strokeWidth = 0.4
      ..style = PaintingStyle.stroke;

    for (final ring in rings) {
      final r = u * ring.radiusFrac;
      final ns = u * ring.sizeFrac;
      final positions = <Offset>[];

      for (int i = 0; i < ring.count; i++) {
        final a =
            (orbitPhase * ring.speed * 2 * pi) + (i * 2 * pi / ring.count);
        final pos = c + Offset(cos(a) * r, sin(a) * r);
        positions.add(pos);

        // Node dot
        _pFill.color = accent.withValues(alpha: 0.75);
        canvas.drawCircle(pos, ns, _pFill);

        // Soft halo (cheaper than boxShadow)
        _pFill.color = accent.withValues(alpha: 0.1);
        canvas.drawCircle(pos, ns * 2, _pFill);
      }

      // Connection lines
      _pStroke.color = accent.withValues(alpha: 0.06);
      for (int i = 0; i < positions.length; i++) {
        for (int j = i + 1; j < positions.length; j++) {
          canvas.drawLine(positions[i], positions[j], _pStroke);
        }
      }
    }
  }

  void _drawParticles(Canvas canvas, Offset c, double u) {
    for (final p in _particles) {
      final a = p.angle + particlePhase * p.speed * 2 * pi;
      final drift = sin(particlePhase * 2 * pi * p.speed + p.phase) * u * 0.04;
      final pos = c +
          Offset(
            cos(a) * (u * p.radius + drift),
            sin(a) * (u * p.radius + drift),
          );
      final flicker =
          0.35 + 0.65 * ((sin(particlePhase * 4 * pi + p.phase) + 1) / 2);
      _pFill.color = nodeColor.withValues(alpha: 0.1 * flicker);
      canvas.drawCircle(pos, u * p.size * flicker, _pFill);
    }
  }

  void _drawProgressArc(Canvas canvas, Offset c, double u) {
    if (progress <= 0) return;
    final r = u * 0.46;
    final rect = Rect.fromCircle(center: c, radius: r);
    final sweep = progress * 2 * pi;

    // Track
    _pStroke
      ..color = accent.withValues(alpha: 0.05)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -pi / 2, 2 * pi, false, _pStroke);

    // Fill arc
    _pStroke.color = accent.withValues(alpha: 0.5 + glow * 0.25);
    canvas.drawArc(rect, -pi / 2, sweep, false, _pStroke);

    // Leading dot
    final da = -pi / 2 + sweep;
    final dp = c + Offset(cos(da) * r, sin(da) * r);
    _pFill.color = accent;
    canvas.drawCircle(dp, u * 0.02, _pFill);
    _pFill.color = accent.withValues(alpha: 0.18);
    canvas.drawCircle(dp, u * 0.038, _pFill);
  }

  @override
  bool shouldRepaint(covariant _OrbPainter old) {
    // Smart repaint — skips if nothing changed
    return old.pulse != pulse ||
        old.glow != glow ||
        old.orbitPhase != orbitPhase ||
        old.progress != progress ||
        old.canvasSize != canvasSize ||
        old.accent != accent;
  }
}

// ═══════════════════════════════════════════════════════
//  DATA MODELS
// ═══════════════════════════════════════════════════════
class _OrbitDef {
  final double radiusFrac;
  final int count;
  final double speed;
  final double sizeFrac;
  const _OrbitDef({
    required this.radiusFrac,
    required this.count,
    required this.speed,
    required this.sizeFrac,
  });
}

class _Particle {
  final double angle;
  final double radius;
  final double speed;
  final double size;
  final double phase;
  const _Particle({
    required this.angle,
    required this.radius,
    required this.speed,
    required this.size,
    required this.phase,
  });
}