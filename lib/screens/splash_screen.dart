import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math' as math;
import '../config/app_config.dart';
import '../services/auth_service.dart';
import '../services/update_service.dart';
import 'update_screen.dart';
import 'home_screen.dart';
import 'auth/onboarding_screen.dart';
import 'disclaimer_screen.dart';
import 'auth/login_screen.dart';
import '../utils/app_logger.dart';
import '../widgets/pwa_install_dialog.dart';
// animated_medical_magnifier import removed — unused in this file

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late AnimationController _rockController;
  bool _didPrecacheLogo = false;

  // Animations
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<Offset> _logoSlide;
  late Animation<double> _ring1Scale;
  late Animation<double> _ring2Scale;
  late Animation<double> _ring3Scale;
  late Animation<double> _titleOpacity;
  late Animation<Offset> _titleSlide;
  late Animation<double> _subtitleOpacity;
  late Animation<double> _lineWidth;
  late Animation<double> _taglineOpacity;
  late Animation<double> _dotsOpacity;
  late Animation<double> _glowOpacity;
  late Animation<double> _logoRock;
  late Animation<double> _logoPulse;

  // Fewer particles on web for performance on low-end devices
  final List<_ParticleSpec> _particles = List.generate(kIsWeb ? 6 : 12, (i) {
    final random = math.Random(42 + i);
    return _ParticleSpec(
      dx: random.nextDouble(),
      dy: random.nextDouble(),
      size: 3.0 + random.nextDouble() * 4,
      delay: random.nextDouble(),
    );
  });

  @override
  void initState() {
    super.initState();

    // Trigger PWA install dialog early on the initial splash screen load
    if (kIsWeb) {
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) PwaInstallDialog.showIfNeeded(context);
      });
    }

    // Main sequencer – faster on web since HTML splash already showed branding
    _mainController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: kIsWeb ? 800 : 3000),
    );

    // Pulse for root icon (matches pulse.xml: 1850ms)
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1850),
    )..repeat(reverse: true);

    // Rocking for magnifier (matches magnifier_rock.xml: 1350ms)
    _rockController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..repeat(reverse: true);

    // Placeholder for decorative rotate (kept from original)
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    // Phase 1: Logo pops (0-600ms)
    _logoScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _mainController, curve: const Interval(0.0, 0.2, curve: Curves.elasticOut)),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _mainController, curve: const Interval(0.0, 0.1, curve: Curves.easeIn)),
    );
    _logoSlide = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(
      CurvedAnimation(parent: _mainController, curve: const Interval(0.0, 0.22, curve: Curves.easeOutCubic)),
    );

    // Phase 1b: Expanding rings (100-800ms)
    _ring1Scale = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _mainController, curve: const Interval(0.03, 0.2, curve: Curves.easeOut)),
    );
    _ring2Scale = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _mainController, curve: const Interval(0.06, 0.25, curve: Curves.easeOut)),
    );
    _ring3Scale = Tween<double>(begin: 0.2, end: 1.0).animate(
      CurvedAnimation(parent: _mainController, curve: const Interval(0.1, 0.3, curve: Curves.easeOut)),
    );

    // Phase 1c: Glow behind logo
    _glowOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _mainController, curve: const Interval(0.15, 0.35, curve: Curves.easeIn)),
    );

    // Native Animator Parity (matching pulse.xml & magnifier_rock.xml)
    _logoPulse = Tween<double>(begin: 0.93, end: 1.07).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _logoRock = Tween<double>(begin: -6.5 * (math.pi / 180), end: 6.5 * (math.pi / 180)).animate(
      CurvedAnimation(parent: _rockController, curve: Curves.easeInOut),
    );

    // Phase 2: Title (500-1000ms)
    _titleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _mainController, curve: const Interval(0.2, 0.37, curve: Curves.easeIn)),
    );
    _titleSlide = Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero).animate(
      CurvedAnimation(parent: _mainController, curve: const Interval(0.2, 0.37, curve: Curves.easeOut)),
    );

    // Phase 3: Subtitle + line (800-1400ms)
    _subtitleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _mainController, curve: const Interval(0.3, 0.47, curve: Curves.easeIn)),
    );
    _lineWidth = Tween<double>(begin: 0.0, end: 120.0).animate(
      CurvedAnimation(parent: _mainController, curve: const Interval(0.33, 0.5, curve: Curves.easeOut)),
    );

    // Phase 4: Tagline (1200-1800ms)
    _taglineOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _mainController, curve: const Interval(0.43, 0.6, curve: Curves.easeIn)),
    );

    // Phase 5: Loading dots (1800-2400ms)
    _dotsOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _mainController, curve: const Interval(0.6, 0.8, curve: Curves.easeIn)),
    );

    // We no longer wait for the animation to finish before starting network calls.
    // Start animation and network operations concurrently.
    _mainController.forward();
    
    // Defer the network call slightly to ensure the first frame renders
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigate();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didPrecacheLogo) {
      _didPrecacheLogo = true;
      precacheImage(const AssetImage('assets/icon/icon.png'), context);
    }
  }

  Future<void> _navigate() async {
    // 0. Check for Updates immediately
    try {
      final updateInfo = await UpdateService.checkForUpdate().timeout(
        const Duration(seconds: 4),
        onTimeout: () => null,
      );
      if (updateInfo != null && mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => UpdateScreen(
              latestVersion: updateInfo['latestVersion'],
              releaseNotes: updateInfo['releaseNotes'],
              apkUrl: updateInfo['apkUrl'],
              updateText: updateInfo['updateText'] ?? '',
              forceUpdate: updateInfo['forceUpdate'],
            ),
          ),
        );
      }
    } catch (e) {
      AppLogger.log('Splash Update Check Error: $e');
    }

    if (!mounted) return;

    final authService = Provider.of<AuthService>(context, listen: false);
    final prefs = await SharedPreferences.getInstance();

    // 2. Check if user is logged in
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      // Ensure animation has finished before we transition
      if (_mainController.isAnimating) {
        await _mainController.forward();
      }
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const LoginScreen(),
            transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
            transitionDuration: const Duration(milliseconds: 800),
          ),
        );
      }
      return;
    }

    // 3. Load Profile to check onboarding status
    try {
      await authService.loadUserProfile().timeout(const Duration(seconds: 6));
    } catch (e) {
      // Ensure animation has finished before we transition
      if (_mainController.isAnimating) {
        await _mainController.forward();
      }
      if (mounted) {
        authService.signOut();
        Navigator.of(context).pushReplacement(
             PageRouteBuilder(
            pageBuilder: (_, __, ___) => const LoginScreen(),
            transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
            transitionDuration: const Duration(milliseconds: 800),
          ),
        );
      }
      return;
    }

    if (!mounted) return;

    // 4. Check Onboarding
    if (!authService.isOnboarded) {
      // Ensure animation has finished before we transition
      if (_mainController.isAnimating) {
        await _mainController.forward();
      }
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const OnboardingScreen(),
            transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
            transitionDuration: const Duration(milliseconds: 800),
          ),
        );
      }
      return;
    }

    // 5. Check Disclaimer
    final disclaimerAccepted = prefs.getBool('disclaimer_accepted') ?? false;

    // Ensure animation has finished before we transition to the next screen.
    if (_mainController.isAnimating) {
      await _mainController.forward();
    }

    if (!disclaimerAccepted) {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const DisclaimerScreen(),
            transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
            transitionDuration: const Duration(milliseconds: 800),
          ),
        );
      }
      return;
    }

    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const HomeScreen(),
          transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
          transitionDuration: const Duration(milliseconds: 800),
        ),
      );
    }
  }

  @override
  void dispose() {
    _mainController.dispose();
    _pulseController.dispose();
    _rotateController.dispose();
    _rockController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_mainController, _pulseController, _rotateController]),
        builder: (context, child) {
          final size = MediaQuery.of(context).size;
          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0052D4),
                  Color(0xFF0080FF),
                  Color(0xFF4FC3F7),
                ],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Background floating particles
                ..._buildParticles(size),

                // Main content
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(flex: 3),

                    // Logo zone with rings
                    SizedBox(
                      width: 220,
                      height: 220,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Outer rotating ring
                          Transform.rotate(
                            angle: _rotateController.value * 2 * math.pi,
                            child: Opacity(
                              opacity: _ring3Scale.value.clamp(0.0, 0.15),
                              child: Transform.scale(
                                scale: _ring3Scale.value,
                                child: Container(
                                  width: 220,
                                  height: 220,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1,
                                      strokeAlign: BorderSide.strokeAlignOutside,
                                    ),
                                  ),
                                  child: CustomPaint(painter: _DashedCirclePainter()),
                                ),
                              ),
                            ),
                          ),

                          // Middle ring
                          Opacity(
                            opacity: (_ring2Scale.value * 0.3).clamp(0.0, 0.2),
                            child: Transform.scale(
                              scale: _ring2Scale.value,
                              child: Container(
                                width: 170,
                                height: 170,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 1.5),
                                ),
                              ),
                            ),
                          ),

                          // Inner glow ring (pulses)
                          Opacity(
                            opacity: (_glowOpacity.value * (0.2 + _pulseController.value * 0.15)).clamp(0.0, 0.35),
                            child: Transform.scale(
                              scale: _ring1Scale.value * (1.0 + _pulseController.value * 0.05),
                              child: Container(
                                width: 140,
                                height: 140,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.white.withValues(alpha: 0.3),
                                      blurRadius: 30,
                                      spreadRadius: 10,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Logo
                          Opacity(
                            opacity: _logoOpacity.value,
                            child: SlideTransition(
                              position: _logoSlide,
                              child: Transform.scale(
                                scale: _logoScale.value * _logoPulse.value,
                                child: Transform.rotate(
                                  angle: _logoRock.value,
                                  child: Container(
                                    width: 110,
                                    height: 110,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(28),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.12),
                                          blurRadius: 15,
                                          offset: const Offset(0, 8),
                                        ),
                                        BoxShadow(
                                          color: Colors.white.withValues(alpha: 0.1),
                                          blurRadius: 1,
                                          spreadRadius: 1,
                                        ),
                                      ],
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.4),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(28),
                                      child: Image.asset(
                                        'assets/icon/icon.png',
                                        fit: BoxFit.cover,
                                        cacheWidth: 220,
                                        cacheHeight: 220,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // App name
                    SlideTransition(
                      position: _titleSlide,
                      child: Opacity(
                        opacity: _titleOpacity.value,
                        child: ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [Colors.white, Color(0xFFE0F7FA)],
                          ).createShader(bounds),
                          child: const Text(
                            'MediPackages',
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 1.5,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Animated line
                    Opacity(
                      opacity: _subtitleOpacity.value,
                      child: Container(
                        height: 2.5,
                        width: _lineWidth.value,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0),
                              Colors.white.withValues(alpha: 0.8),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Subtitle
                    Opacity(
                      opacity: _subtitleOpacity.value,
                      child: Column(
                        children: [
                          Text(
                            'Your Package Reference Guide',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.85),
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Tagline
                    Opacity(
                      opacity: _taglineOpacity.value,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                        ),
                        child: Text(
                          '✦ Search · Select · Verify ✦',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.9),
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ),

                    const Spacer(flex: 2),

                    // Loading dots
                    Opacity(
                      opacity: _dotsOpacity.value,
                      child: const _PulsingDots(),
                    ),

                    const SizedBox(height: 40),

                    // Bottom branding
                    Opacity(
                      opacity: _taglineOpacity.value,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 30),
                        child: Column(
                          children: [
                            Text(
                              'Developed by',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.white.withValues(alpha: 0.4),
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AppConfig.institutionName,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.6),
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildParticles(Size screenSize) {
    return _particles.map((p) {
      return Positioned(
        left: p.dx * screenSize.width,
        top: p.dy * screenSize.height,
        child: Opacity(
          opacity: ((_pulseController.value + p.delay) % 1.0 * 0.4).clamp(0.05, 0.25),
          child: Container(
            width: p.size,
            height: p.size,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.3),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
        ),
      );
    }).toList();
  }
}

class _ParticleSpec {
  final double dx;
  final double dy;
  final double size;
  final double delay;

  const _ParticleSpec({
    required this.dx,
    required this.dy,
    required this.size,
    required this.delay,
  });
}

// Dashed circle painter for the outer ring
class _DashedCirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;

    const dashCount = 40;
    const dashAngle = (2 * math.pi) / dashCount;
    const gapRatio = 0.4;

    for (int i = 0; i < dashCount; i++) {
      final startAngle = i * dashAngle;
      const sweepAngle = dashAngle * (1 - gapRatio);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PulsingDots extends StatefulWidget {
  const _PulsingDots();

  @override
  State<_PulsingDots> createState() => _PulsingDotsState();
}

class _PulsingDotsState extends State<_PulsingDots> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final progress = (_pulseController.value + index * 0.2) % 1.0;
            final scale = 0.5 + 0.5 * math.sin(progress * math.pi);
            return Transform.scale(
              scale: scale,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 5),
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.7 + 0.3 * scale),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.3 * scale),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
