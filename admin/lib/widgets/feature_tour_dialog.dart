import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A "What's New" feature tour overlay shown once per version.
class FeatureTourDialog {
  static const String _shownKey = 'feature_tour_v2_cart';

  /// Call this from your home screen's initState.
  static Future<void> showIfNeeded(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_shownKey) == true) return;

    // Small delay so home screen finishes building
    await Future.delayed(const Duration(milliseconds: 800));
    if (!context.mounted) return;

    await showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'feature_tour',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 500),
      transitionBuilder: (ctx, a1, a2, child) {
        return FadeTransition(
          opacity: a1,
          child: ScaleTransition(
            scale: CurvedAnimation(parent: a1, curve: Curves.easeOutBack),
            child: child,
          ),
        );
      },
      pageBuilder: (ctx, a1, a2) => _FeatureTourContent(),
    );

    await prefs.setBool(_shownKey, true);
  }
}

class _FeatureTourContent extends StatefulWidget {
  @override
  State<_FeatureTourContent> createState() => _FeatureTourContentState();
}

class _FeatureTourContentState extends State<_FeatureTourContent> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_TourStep> _steps = [
    _TourStep(
      emoji: '🎉',
      title: "What's New!",
      subtitle: 'Package Lists & Checklist',
      description:
          'Now you can add packages to your list, see total values, and generate checklists to track Pre-Auth & Claim documents!',
      icon: Icons.new_releases_outlined,
      gradient: [Color(0xFF667eea), Color(0xFF764ba2)],
    ),
    _TourStep(
      emoji: '📋',
      title: 'Step 1',
      subtitle: 'Use the MP Menu',
      description:
          'Tap the MP button with the ▼ arrow at the top-right. Select "Package Lists" to see your list with total package value and details.',
      icon: Icons.touch_app,
      gradient: [Color(0xFF0080FF), Color(0xFF00C6FF)],
    ),
    _TourStep(
      emoji: '🛒',
      title: 'Step 2',
      subtitle: 'Add Packages',
      description:
          'Open any package detail → tap "Add to List". A package list is auto-created for you! You can see each package\'s name, code, and price.',
      icon: Icons.add_shopping_cart,
      gradient: [Color(0xFF11998e), Color(0xFF38ef7d)],
    ),
    _TourStep(
      emoji: '✅',
      title: 'Step 3',
      subtitle: 'Generate Checklist',
      description:
          'Once you\'ve added packages, tap "Generate Checklist" to see all required Pre-Auth & Claim documents. Tick them off as you go!',
      icon: Icons.checklist,
      gradient: [Color(0xFFf093fb), Color(0xFFf5576c)],
    ),
    _TourStep(
      emoji: '🎊',
      title: 'All Done!',
      subtitle: 'Mark as Complete',
      description:
          'When all documents are verified, tap "Mark as Done". Your checklist becomes read-only and you can always review it later.',
      icon: Icons.verified,
      gradient: [Color(0xFFffecd2), Color(0xFFfcb69f)],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: MediaQuery.of(context).size.width * 0.88,
          constraints: const BoxConstraints(maxHeight: 460, maxWidth: 400),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 40,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Page View
              SizedBox(
                height: 340,
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  itemCount: _steps.length,
                  itemBuilder: (context, index) {
                    final step = _steps[index];
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(28, 24, 28, 0),
                      child: Column(
                        children: [
                          // Gradient icon circle
                          FadeInDown(
                            duration: const Duration(milliseconds: 400),
                            child: Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: step.gradient,
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: step.gradient[0].withOpacity(0.4),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(step.emoji, style: const TextStyle(fontSize: 36)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Title
                          FadeInUp(
                            delay: const Duration(milliseconds: 100),
                            duration: const Duration(milliseconds: 400),
                            child: Text(
                              step.title,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: step.gradient[0],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          FadeInUp(
                            delay: const Duration(milliseconds: 150),
                            duration: const Duration(milliseconds: 400),
                            child: Text(
                              step.subtitle,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.onSurface,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 14),
                          FadeInUp(
                            delay: const Duration(milliseconds: 200),
                            duration: const Duration(milliseconds: 400),
                            child: Text(
                              step.description,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.5,
                                color: theme.colorScheme.onSurface.withOpacity(0.65),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // Dots + Buttons
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Skip
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Skip',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withOpacity(0.4),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    // Dots
                    Row(
                      children: List.generate(_steps.length, (i) {
                        final isActive = i == _currentPage;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: isActive ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color: isActive
                                ? _steps[_currentPage].gradient[0]
                                : theme.colorScheme.onSurface.withOpacity(0.15),
                          ),
                        );
                      }),
                    ),

                    // Next / Got It
                    _currentPage == _steps.length - 1
                        ? ElevatedButton(
                            onPressed: () => Navigator.pop(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _steps[_currentPage].gradient[0],
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            ),
                            child: const Text('Got It! 🚀', style: TextStyle(fontWeight: FontWeight.w700)),
                          )
                        : TextButton(
                            onPressed: () {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 400),
                                curve: Curves.easeInOut,
                              );
                            },
                            child: Row(
                              children: [
                                Text(
                                  'Next',
                                  style: TextStyle(
                                    color: _steps[_currentPage].gradient[0],
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(Icons.arrow_forward_ios, size: 14, color: _steps[_currentPage].gradient[0]),
                              ],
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
}

class _TourStep {
  final String emoji;
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final List<Color> gradient;

  const _TourStep({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.gradient,
  });
}
