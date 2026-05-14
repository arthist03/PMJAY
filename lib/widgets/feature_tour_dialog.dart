import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A card-grid walkthrough overlay shown once per version.
/// Each card highlights a specific feature area of the app.
class FeatureTourDialog {
  static const String _shownKey = 'feature_tour_v4_grid';

  /// Call this from your home screen's initState.
  static Future<void> showIfNeeded(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_shownKey) == true) return;

    await Future.delayed(const Duration(milliseconds: 800));
    if (!context.mounted) return;

    await showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'feature_tour',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 400),
      transitionBuilder: (ctx, a1, a2, child) {
        return FadeTransition(
          opacity: a1,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.08),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: a1, curve: Curves.easeOutCubic)),
            child: child,
          ),
        );
      },
      pageBuilder: (ctx, a1, a2) => const _FeatureTourGrid(),
    );

    await prefs.setBool(_shownKey, true);
  }
}

class _FeatureTourGrid extends StatelessWidget {
  const _FeatureTourGrid();

  static const _features = <_FeatureItem>[
    _FeatureItem(
      icon: Icons.search_rounded,
      title: 'Search Packages',
      description: 'Search 1900+ PMJAY packages by name, code, or speciality.',
      color: Color(0xFF3B82F6),
    ),
    _FeatureItem(
      icon: Icons.auto_awesome,
      title: 'Smart Search',
      description: 'Toggle Smart mode — describe a case in plain language, AI finds packages.',
      color: Color(0xFF8B5CF6),
      badge: 'AI',
    ),
    _FeatureItem(
      icon: Icons.chat_outlined,
      title: 'Interactive Search',
      description: 'Step-by-step guided flow to select the perfect package combination.',
      color: Color(0xFFF59E0B),
      badge: 'AI',
    ),
    _FeatureItem(
      icon: Icons.description_outlined,
      title: 'Package Lists',
      description: 'Save packages to lists and generate pre-auth & claim checklists.',
      color: Color(0xFF10B981),
    ),
    _FeatureItem(
      icon: Icons.document_scanner_outlined,
      title: 'OCR Scanner',
      description: 'Scan printed documents or PDFs to extract package codes instantly.',
      color: Color(0xFFEF4444),
      badge: 'PRO',
    ),
    _FeatureItem(
      icon: Icons.settings,
      title: 'Settings & Plan',
      description: 'View your AI tokens, subscription plan, and manage your account.',
      color: Color(0xFF6B7280),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenW = MediaQuery.of(context).size.width;
    final isWide = screenW > 500;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: screenW * 0.92,
          constraints: const BoxConstraints(maxWidth: 440),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.35),
                blurRadius: 40,
                spreadRadius: 2,
              ),
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.explore_rounded, color: Colors.white, size: 32),
                ),
                const SizedBox(height: 14),
                Text(
                  'Welcome to MediPackages',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: theme.colorScheme.onSurface,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Here\'s everything you can do',
                  style: TextStyle(
                    fontSize: 14,
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 20),

                // Feature Grid
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isWide ? 3 : 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: isWide ? 0.85 : 0.82,
                  ),
                  itemCount: _features.length,
                  itemBuilder: (context, index) {
                    return _FeatureCard(
                      feature: _features[index],
                      isDark: isDark,
                      delay: index * 80,
                    );
                  },
                ),

                const SizedBox(height: 18),

                // Got it button
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF4F46E5),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Got It, Let\'s Go! 🚀',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureCard extends StatefulWidget {
  final _FeatureItem feature;
  final bool isDark;
  final int delay;

  const _FeatureCard({
    required this.feature,
    required this.isDark,
    required this.delay,
  });

  @override
  State<_FeatureCard> createState() => _FeatureCardState();
}

class _FeatureCardState extends State<_FeatureCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.feature;
    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: widget.isDark
                ? f.color.withOpacity(0.08)
                : f.color.withOpacity(0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: f.color.withOpacity(widget.isDark ? 0.2 : 0.15),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: f.color.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(f.icon, size: 18, color: f.color),
                  ),
                  if (f.badge != null) ...[
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: f.color.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        f.badge!,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: f.color,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Text(
                f.title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Text(
                  f.description,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.35,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.55),
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureItem {
  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final String? badge;

  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    this.badge,
  });
}
