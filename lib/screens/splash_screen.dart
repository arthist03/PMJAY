import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/data_service.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _iconScaleAnimation;
  late Animation<double> _findOpacityAnimation;
  late Animation<Offset> _findSlideAnimation;
  late Animation<double> _myOpacityAnimation;
  late Animation<Offset> _mySlideAnimation;
  late Animation<double> _subtitleOpacityAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _exitOpacityAnimation;
  late Animation<Offset> _exitSlideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    // Phase 1: Icon Scale (0-600ms of 2000ms -> 0.0 to 0.3)
    _iconScaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.3, curve: Curves.elasticOut),
    );

    // Phase 2: "Find" Text (400-1000ms -> 0.2 to 0.5)
    _findOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.2, 0.5, curve: Curves.easeOut)),
    );
    _findSlideAnimation = Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.2, 0.5, curve: Curves.easeOut)),
    );

    // Phase 2: "MY" Text (slightly delayed, 0.25 to 0.55 ?)
    _myOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.25, 0.55, curve: Curves.easeOut)),
    );
    _mySlideAnimation = Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.25, 0.55, curve: Curves.easeOut)),
    );

    // Phase 3: Subtitle (800-1400ms -> 0.4 to 0.7)
    _subtitleOpacityAnimation = Tween<double>(begin: 0.0, end: 0.5).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.4, 0.7, curve: Curves.easeIn)),
    );

    // Phase 4: Pulse (1200-1800ms -> 0.6 to 0.9) - We'll use this for a subtle scale up/down loop or just one ping
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.6, 0.9, curve: Curves.easeInOut)),
    );

    // Phase 5: Exit (1800-2000ms -> 0.9 to 1.0)
    // Actually we will handle exit transition in navigation, but let's animate out slightly
    _exitOpacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.9, 1.0, curve: Curves.easeIn)),
    );
    _exitSlideAnimation = Tween<Offset>(begin: Offset.zero, end: const Offset(0, -0.1)).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.9, 1.0, curve: Curves.easeIn)),
    );

    _startApp();
  }

  Future<void> _startApp() async {
    // 1. Start Animation
    _controller.forward();

    // 2. Preload Data
    final dataService = context.read<DataService>();
    final dataFuture = dataService.loadDataset('packages');

    // 3. Wait for both (min 2 seconds for animation, plus data loading)
    await Future.wait([
      Future.delayed(const Duration(milliseconds: 2200)), // slightly longer than animation
      dataFuture,
    ]);

    if (!mounted) return;

    // 4. Navigate
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const HomeScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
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
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D9488), Color(0xFF0F766E)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return FadeTransition(
              opacity: _exitOpacityAnimation,
              child: SlideTransition(
                position: _exitSlideAnimation,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Icon Layer
                      ScaleTransition(
                        scale: _iconScaleAnimation,
                        child: Transform.scale(
                          scale: _pulseAnimation.value,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                  BoxShadow(
                                    color: Colors.white.withOpacity(0.2 * _findOpacityAnimation.value),
                                    blurRadius: 20,
                                    spreadRadius: 5,
                                  )
                              ]
                            ),
                            child: const Icon(
                              Icons.search,
                              size: 100,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      
                      // Text Layer
                      Column(
                        children: [
                          FadeTransition(
                            opacity: _findOpacityAnimation,
                            child: SlideTransition(
                              position: _findSlideAnimation,
                              child: const Text(
                                'Find',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w300,
                                  fontFamily: 'Roboto',
                                  height: 1.0,
                                ),
                              ),
                            ),
                          ),
                          FadeTransition(
                            opacity: _myOpacityAnimation,
                            child: SlideTransition(
                              position: _mySlideAnimation,
                              child: const Text(
                                'MY',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 48,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'Roboto',
                                  height: 1.0,
                                  letterSpacing: 2.0,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      // Subtitle Layer
                      FadeTransition(
                        opacity: _subtitleOpacityAnimation,
                        child: const Text(
                          'Medical Packages • Yojana',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.normal,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 60),
                      
                      // Loading Indicator (only visible in later stages if needed, or constant)
                      // Prompt asked for a small loading dots animation or progress bar in Phase 4.
                      // Let's just create a custom simple one or use LinearProgressIndicator
                      Opacity(
                        opacity: (_controller.value > 0.6 && _controller.value < 0.9) ? 1.0 : 0.0,
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: CircularProgressIndicator(
                            color: Colors.white.withOpacity(0.5),
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
