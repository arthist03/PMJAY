import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/update_service.dart';
import 'update_screen.dart';
import 'home_screen.dart';
import 'auth/onboarding_screen.dart';
import 'disclaimer_screen.dart';
import 'auth/login_screen.dart';
import '../widgets/app_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _iconScaleAnimation;
  late Animation<double> _textFadeAnimation;
  late Animation<Offset> _textSlideAnimation;
  late Animation<double> _subtitleFadeAnimation;
  late Animation<double> _lineWidthAnimation;
  late Animation<double> _loadingFadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    // Phase 1: Icon Scales (0-500ms)
    _iconScaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.2, curve: Curves.elasticOut),
    );

    // Phase 2: "MedAssist Pro" fades in + slides up (300-900ms)
    _textFadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.12, 0.36, curve: Curves.easeIn),
    );
    _textSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5), // Start slightly lower (relative to itself)
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.12, 0.36, curve: Curves.easeOut),
    ));

    // Phase 3: Subtitle + Line (700-1300ms)
    _subtitleFadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.28, 0.52, curve: Curves.easeIn),
    );
    _lineWidthAnimation = Tween<double>(begin: 0.0, end: 80.0).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.28, 0.52, curve: Curves.easeOut),
    ));

    // Phase 4: Loading Dots (1500-2200ms)
    _loadingFadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.6, 0.88, curve: Curves.easeInOut),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _navigate();
      }
    });

    _controller.forward();
  }

  Future<void> _navigate() async {
    // 0. Check for Updates immediately
    try {
      final updateInfo = await UpdateService.checkForUpdate();
      if (updateInfo != null && mounted) {
        // Show Blocking Update Screen
        // We use push (not replacement) so we can "await" the result if they skip.
        // If forceUpdate is true, they can't pop, so they never pass this line.
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => UpdateScreen(
              latestVersion: updateInfo['latestVersion'],
              releaseNotes: updateInfo['releaseNotes'],
              apkUrl: updateInfo['apkUrl'],
              forceUpdate: updateInfo['forceUpdate'],
            ),
          ),
        );
        // If we reach here, it means user skipped (forceUpdate was false)
      }
    } catch (e) {
      debugPrint('Splash Update Check Error: $e');
      // Fallthrough to normal flow
    }

    if (!mounted) return;

    final authService = Provider.of<AuthService>(context, listen: false);
    final prefs = await SharedPreferences.getInstance();

    // 2. Check if user is logged in
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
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
      await authService.loadUserProfile();
    } catch (e) {
      if (mounted) {
        authService.signOut(); // Ensure clean state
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
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const OnboardingScreen(),
          transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
          transitionDuration: const Duration(milliseconds: 800),
        ),
      );
      return;
    }

    // 5. Check Disclaimer
    final disclaimerAccepted = prefs.getBool('disclaimer_accepted') ?? false;
    if (!disclaimerAccepted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const DisclaimerScreen(),
          transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
          transitionDuration: const Duration(milliseconds: 800),
        ),
      );
      return;
    }

    // 6. All clear -> Home
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 800),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0080FF), // Premium Blue
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Phase 1: Icon
            ScaleTransition(
              scale: _iconScaleAnimation,
              child: const AppLogo(size: 80),
            ),
            const SizedBox(height: 24),
            
            // Phase 2: App Name
            SlideTransition(
              position: _textSlideAnimation,
              child: FadeTransition(
                opacity: _textFadeAnimation,
                child: const Text(
                  'Find N Claim',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Phase 3: Subtitle & Line
            FadeTransition(
              opacity: _subtitleFadeAnimation,
              child: Column(
                children: [
                  Text(
                    'Clinical Support System',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.9),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'by AIIMS Jodhpur',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withOpacity(0.9),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AnimatedBuilder(
                    animation: _lineWidthAnimation,
                    builder: (context, child) {
                      return Container(
                        height: 2,
                        width: _lineWidthAnimation.value,
                        color: Colors.white.withOpacity(0.5),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 60),

            // Phase 4: Pulse Loading Dots
            FadeTransition(
              opacity: _loadingFadeAnimation,
              child: const _PulsingDots(),
            ),
          ],
        ),
      ),
    );
  }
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
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }
  
  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: _pulseController,
            curve: Interval(
              index * 0.2, 
              0.6 + (index * 0.2), 
              curve: Curves.easeInOut
            ),
          ),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        );
      }),
    );
  }
}
