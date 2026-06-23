import 'package:flutter/material.dart';
import 'dart:ui' show ImageFilter, PathMetric, PathMetrics;
import 'dart:math' as math;
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_config.dart';
import 'package:animate_do/animate_do.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../features/ocr/providers/ocr_provider.dart';
import '../features/ocr/widgets/ocr_error_boundary.dart';
import '../utils/page_transitions.dart';
import 'dart:async';
import '../services/data_service.dart';
import '../models/medical_package.dart';
import 'detail_screen.dart';
import 'newsletters_screen.dart';
import '../services/auth_service.dart';
import 'settings_screen.dart';
import 'admin/admin_dashboard.dart';
import '../services/feedback_service.dart';
import '../services/update_service.dart';
import '../services/smart_search_service.dart';
import '../services/ai_usage_tracker_service.dart';
import '../services/funnel_analytics_service.dart';
import '../services/streak_service.dart';
import '../screens/coming_soon_screen.dart';
import '../widgets/mp_animated_icon.dart';
import 'cart_screen.dart';
import '../models/smart_search_result.dart';
import 'interactive_search_screen.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../security/security_manager.dart';
import 'package:flutter/services.dart';
import '../utils/responsive_utils.dart';
import '../widgets/lottie_loader.dart';
import '../widgets/pro_locked_overlay.dart';
import '../widgets/guided_tour.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_logger.dart';
import '../widgets/pwa_install_dialog.dart';
import '../services/interaction_intelligence_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin, WidgetsBindingObserver {
  // Guided Tour Keys
  final GlobalKey _searchModeSelectorKey = GlobalKey();
  final GlobalKey _searchFieldKey = GlobalKey();
  final GlobalKey _packageListDropdownKey = GlobalKey();
  final GlobalKey _newsButtonKey = GlobalKey();
  final GlobalKey _appBarMenuKey = GlobalKey();

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  AnimationController? _pulseController;
  Animation<double>? _pulseAnimation;
  SearchMode _searchMode = SearchMode.normal;
  Timer? _debounce;
  Timer? _internetTimer;
  Timer? _presenceTimer;
  Map<String, dynamic>? _updateInfo; // Store update info for banner
  bool _hasInternet = true;
  bool _isCheckingSecurity = true;
  String _sspScheme = 'maa';
  String _sspPatientType = 'Adult';
  PageController? _scenarioPageController;
  Timer? _scenarioAutoSwipeTimer;
  int _currentScenarioPage = 0;
  bool _hasAiAccess = true;
  bool _isPromoBannerDismissed = false;

  // Static Search Placeholders

  AnimationController? _sspMotionController;

  AnimationController get sspMotionController {
    _sspMotionController ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2400),
      )..repeat();
    return _sspMotionController!;
  }

  Animation<double> get pulseAnim {
    if (_pulseController == null) {
      _pulseController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1500),
      )..repeat(reverse: true);
      _pulseAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
        CurvedAnimation(parent: _pulseController!, curve: Curves.easeInOut),
      );
    }
    return _pulseAnimation!;
  }

  void _startScenarioAutoSwipe() {
    _scenarioAutoSwipeTimer?.cancel();
    _scenarioAutoSwipeTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (_scenarioPageController != null && _scenarioPageController!.hasClients) {
        final nextPage = (_scenarioPageController!.page!.round() + 1) % 3;
        _scenarioPageController!.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void initState() {
    super.initState();
    FunnelAnalyticsService.trackScreenView('home');
    WidgetsBinding.instance.addObserver(this);
    
    // Security check is event-driven (ValueNotifier listener), not blocking.
    // Resolve immediately: only block the UI if a threat is ALREADY detected.
    if (kIsWeb) {
      _isCheckingSecurity = false;
    } else {
      SecurityManager.threatCauseNotifier.addListener(_onSecurityThreatDetected);
      // If no threat detected yet, show the home screen immediately.
      // The listener will catch any threats that arrive later.
      _isCheckingSecurity = SecurityManager.threatCause != null;
    }
    // Force-init the animation
    pulseAnim;
    sspMotionController;
    _scenarioPageController = PageController(viewportFraction: 0.88);
    _startScenarioAutoSwipe();
    _loadSearchHistory();
    
    AiUsageTrackerService.checkAiAccess().then((val) {
      if (mounted) {
        setState(() {
          _hasAiAccess = val;
        });
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final ds = context.read<DataService>();
      final ss = context.read<SmartSearchService>();
      final auth = context.read<AuthService>();
      final feedbackService = FeedbackService();

      // ── Wire up 30-second session conflict warning callback ──
      auth.onSessionWarningTick = () {
        if (mounted) _showSessionConflictWarning();
      };

      // ── Wire up Subscription Callbacks ──
      auth.onProUpgradeDetected = () {
        if (mounted) _showProUpgradeDialog();
      };

      auth.onSubscriptionExpiryWarning = (daysLeft) {
        if (mounted) _showSubscriptionExpiryDialog(daysLeft);
      };
      
      auth.onSubscriptionExpired = () {
        if (mounted) _showSubscriptionExpiredDialog();
      };

      auth.onAiEnabled = () {
        if (mounted) _showAiEnabledDialog();
      };

      // Load data in the background — home screen is already visible
      // Run update check and data loading in parallel for speed
      final results = await Future.wait([
        UpdateService.checkForUpdate().catchError((_) => null),
        ds.loadDataset('packages'),
        ss.loadPackages(),
      ]);

      // Handle update info
      final updateInfo = results[0] as Map<String, dynamic>?;
      if (updateInfo != null && mounted) {
        setState(() => _updateInfo = updateInfo);
        _showUpdateDialog(updateInfo);
      }

      if (!mounted) return;

      // Restore search state: if DataService has a stale search query
      // but the controller is empty (HomeScreen was re-created after navigation),
      // clear the stale query so all packages show
      if (ds.currentSearchQuery.isNotEmpty && _searchController.text.isEmpty) {
        ds.setSearch('');
      }

      if (auth.currentUser != null && mounted) {
        auth.setOnlineStatus(true);
        auth.notifyAppLaunch();
        StreakService.trackActiveDay();
        
        // Re-check security after profile loads (for exemption)
        if (!kIsWeb && !auth.isSecurityExempt && SecurityManager.threatCause != null) {
           if (mounted) setState(() { _isCheckingSecurity = false; });
           return;
        }

        if (mounted) {
           setState(() { _isCheckingSecurity = false; });
           if (auth.loginCount <= 1) {
             _showWelcomeNotification(auth.userName ?? 'User');
           }
           feedbackService.checkAndShowFeedback(context);
            
            final List<GuidedTourStep> tourSteps = [
              GuidedTourStep(
                targetKey: _searchModeSelectorKey,
                title: 'Search Modes',
                description: 'Toggle between Normal Search and AI Smart Search. Describe a condition in plain language, and AI will find the best-fit packages.',
                icon: Icons.auto_awesome_rounded,
                themeColor: const Color(0xFF8B5CF6),
              ),
              GuidedTourStep(
                targetKey: _searchFieldKey,
                title: 'Search Packages',
                description: 'Enter keywords, package codes, or medical procedures to search through 1900+ PMJAY packages.',
                icon: Icons.search_rounded,
                themeColor: const Color(0xFF3B82F6),
              ),
              GuidedTourStep(
                targetKey: _packageListDropdownKey,
                title: 'Scheme Catalog',
                description: 'Filter packages by MAA Yojana Standard, Robotic, PMJAY, or view all packages.',
                icon: Icons.description_outlined,
                themeColor: const Color(0xFF10B981),
              ),
              GuidedTourStep(
                targetKey: _newsButtonKey,
                title: 'Healthcare News & Tips',
                description: 'Stay updated with AI-curated global and Indian healthcare news, plus daily wellness guides.',
                icon: Icons.newspaper_rounded,
                themeColor: const Color(0xFFF59E0B),
              ),
              GuidedTourStep(
                targetKey: _appBarMenuKey,
                title: 'More Features',
                description: 'Scan medical bills with the OCR Scanner, check your saved package cart, or configure app settings here.',
                icon: Icons.menu_rounded,
                themeColor: const Color(0xFFEF4444),
              ),
            ];

            if (!auth.isPro) {
              tourSteps.add(
                GuidedTourStep(
                  targetKey: _appBarMenuKey,
                  title: 'MediPackages Pro 🚀',
                  description: 'Unlock premium capabilities like the AI OCR Scanner, PDF Exporting, and AI Autopilot. Upgrade on the website today!',
                  icon: Icons.workspace_premium_rounded,
                  themeColor: const Color(0xFF6366F1),
                ),
              );
            }

            GuidedTour.showIfNeeded(
              context,
              steps: tourSteps,
            );
           
           // Added PWA Install Prompt Logic
           if (kIsWeb) {
             Future.delayed(const Duration(seconds: 3), () {
               if (mounted) PwaInstallDialog.showIfNeeded(context);
             });
           }
        }
      } else {
        if (mounted) setState(() { _isCheckingSecurity = false; });
      }
    });

    _checkInternetStatus();
    // Reduced from 6s to 30s to save battery and reduce CPU usage
    _internetTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkInternetStatus();
    });

    _presenceTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      final auth = context.read<AuthService>();
      if (auth.currentUser != null && mounted) {
        auth.setOnlineStatus(true);
      }
    });
  }

  List<String> _searchHistory = [];

  Future<void> _loadSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final history = prefs.getStringList('recent_search_queries') ?? [];
    if (mounted) {
      setState(() {
        _searchHistory = history;
      });
    }
  }

  Future<void> _saveSearchToHistory(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList('recent_search_queries') ?? [];
    history.remove(trimmed);
    history.insert(0, trimmed);
    if (history.length > 10) {
      history = history.sublist(0, 10);
    }
    await prefs.setStringList('recent_search_queries', history);
    _loadSearchHistory();
  }

  Future<void> _checkInternetStatus() async {
    bool connected = true;

    if (!mounted) return;

    if (!mounted) return;
    if (connected != _hasInternet) {
      setState(() => _hasInternet = connected);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final authProvider = Provider.of<AuthService>(context, listen: false);
    if (state == AppLifecycleState.resumed) {
      _checkInternetStatus();
      authProvider.setOnlineStatus(true);
      StreakService.trackActiveDay();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      authProvider.setOnlineStatus(false);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _internetTimer?.cancel();
    _presenceTimer?.cancel();
    _pulseController?.dispose();
    _sspMotionController?.dispose();
    _scenarioAutoSwipeTimer?.cancel();
    _scenarioPageController?.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    // Clean up session warning callback
    try {
      final auth = context.read<AuthService>();
      auth.onSessionWarningTick = null;
      auth.onProUpgradeDetected = null;
      auth.onSubscriptionExpiryWarning = null;
      auth.onSubscriptionExpired = null;
      auth.onAiEnabled = null;
    } catch (_) {}
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _showUpdateDialog(Map<String, dynamic> updateInfo) {
    final bool forceUpdate = updateInfo['forceUpdate'];
    showDialog(
      context: context,
      barrierDismissible: !forceUpdate,
      builder: (ctx) => WillPopScope(
        onWillPop: () async => !forceUpdate,
        child: AlertDialog(
          title: const Text('Update Available'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('A new version (${updateInfo['latestVersion']}) is available.'),
                const SizedBox(height: 8),
                const Text('What\'s New:', style: TextStyle(fontWeight: FontWeight.bold)),
                 const SizedBox(height: 8),
                 Text(updateInfo['releaseNotes']),
                 if (updateInfo['apkUrl'].toString().isEmpty && (updateInfo['updateText'] ?? '').toString().isNotEmpty) ...[
                   const SizedBox(height: 16),
                   const Text('Update Instructions:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                   const SizedBox(height: 4),
                   Container(
                     padding: const EdgeInsets.all(10),
                     decoration: BoxDecoration(
                       color: Colors.grey.withValues(alpha: 0.1),
                       borderRadius: BorderRadius.circular(8),
                     ),
                     child: Text(
                       updateInfo['updateText'],
                       style: const TextStyle(fontSize: 13, height: 1.4),
                     ),
                   ),
                 ],
               ],
             ),
           ),
           actions: [
             if (!forceUpdate)
               TextButton(
                 onPressed: () => Navigator.pop(ctx),
                 child: const Text('Later'),
               ),
             if (updateInfo['apkUrl'].toString().isNotEmpty)
               Padding(
                 padding: const EdgeInsets.only(bottom: 8.0),
                 child: ElevatedButton(
                   onPressed: () {
                      if (!forceUpdate) Navigator.pop(ctx);
                      UpdateService.launchUpdateUrl(updateInfo['apkUrl']);
                   },
                   child: const Text('Update Now'),
                 ),
               ),
             if ((updateInfo['updateText'] ?? '').toString().isNotEmpty)
               ElevatedButton.icon(
                 onPressed: () {
                   Clipboard.setData(ClipboardData(text: updateInfo['updateText']));
                   ScaffoldMessenger.of(context).showSnackBar(
                     const SnackBar(content: Text('Instructions copied')),
                   );
                 },
                 icon: const Icon(Icons.copy, size: 16),
                 label: const Text('Copy Instructions'),
                 style: ElevatedButton.styleFrom(
                   backgroundColor: Colors.grey.withValues(alpha: 0.1),
                   foregroundColor: Colors.black,
                   elevation: 0,
                 ),
               ),
           ],
        ),
      ),
    );
  }

  void _onSearchChanged(String query) {
    if (_searchMode == SearchMode.smart && !_hasAiAccess) {
      _searchController.clear();
      _showAiAccessDeniedDialog(context);
      return;
    }

    final ds = context.read<DataService>();
    final ss = context.read<SmartSearchService>();

    if (_debounce?.isActive ?? false) _debounce!.cancel();

    if (_searchMode == SearchMode.normal) {
      _debounce = Timer(const Duration(milliseconds: 400), () async {
        await ds.setSearch(query);
        if (query.isEmpty) {
          ss.clearSearch();
        }
      });
      return;
    }

    if (query.isEmpty) {
      _debounce = Timer(const Duration(milliseconds: 120), () async {
        if (!mounted) return;
        context.read<DataService>().setSearch('');
        context.read<SmartSearchService>().clearSearch();
      });
    }
  }

  /// Launches the device email client pre-filled with the AI access request.
  Future<void> _launchEmailRequest(BuildContext ctx, {bool closeCurrentRoute = true}) async {
    final auth = Provider.of<AuthService>(ctx, listen: false);
    final name = auth.userName ?? 'Unknown User';
    final email = auth.currentUser?.email ?? 'Unknown Email';
    final hospital = auth.userMedicalCollege ?? 'Unknown Hospital';
    final position = auth.userPosition ?? 'Unknown Position';

    final subject = Uri.encodeComponent(
      'AI Access Request – $name',
    );
    final body = Uri.encodeComponent(
      'Dear MediPackages Team,\n\n'
      'I would like to request access to the AI features in the MediPackages.\n\n'
      'Name: $name\n'
      'Email: $email\n'
      'Hospital/Medical College: $hospital\n'
      'Position: $position\n\n'
      'Kindly grant me AI access at the earliest.\n\n'
      'Thank you.',
    );
    final cc = Uri.encodeComponent(
      'm25im1006@iitj.ac.in,m25im1004@iitj.ac.in,d25im1005@iitj.ac.in',
    );

    final mailtoUri = Uri.parse(
      'mailto:claimsure.packages@gmail.com?cc=$cc&subject=$subject&body=$body',
    );

    if (await canLaunchUrl(mailtoUri)) {
      await launchUrl(mailtoUri);
    } else {
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          const SnackBar(content: Text('Could not open email client. Please email claimsure.packages@gmail.com directly.')),
        );
      }
    }

    // Also log the request to Firestore so it shows in the admin panel
    AiUsageTrackerService.submitAiAccessRequest(
      userName: name,
      userEmail: email,
      hospital: hospital,
      position: position,
      department: auth.userDepartment,
    );

    // In dialog contexts we close the current route; in page-card contexts we keep the screen open.
    if (closeCurrentRoute && ctx.mounted) {
      Navigator.of(ctx).pop();
    }
  }

  /// Shows a beautiful dialog when the user doesn't have AI access.
  void _showAiAccessDeniedDialog(BuildContext ctx) {
    final theme = Theme.of(ctx);
    final isDark = theme.brightness == Brightness.dark;

    showDialog(
      context: ctx,
      barrierDismissible: true,
      builder: (dialogCtx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 60),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [const Color(0xFF1A1E2E), const Color(0xFF0F1320)]
                    : [const Color(0xFFFFFFFF), const Color(0xFFF6F8FF)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4F46E5).withValues(alpha: isDark ? 0.35 : 0.18),
                  blurRadius: 40,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF4F46E5).withValues(alpha: 0.4),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.lock_outline_rounded, color: Colors.white, size: 34),
                ),
                const SizedBox(height: 22),

                // Title
                Text(
                  'AI Access Required',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 12),

                // Body
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.055)
                        : const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF4F46E5).withValues(alpha: isDark ? 0.25 : 0.18),
                    ),
                  ),
                  child: Text(
                    'Smart Search and OCR Scanner are premium AI features.\n\nTo activate AI on your account, please contact the MediPackages Team.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark ? Colors.white70 : const Color(0xFF374151),
                      height: 1.55,
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Subtle tag
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.verified_rounded, size: 13,
                        color: const Color(0xFF4F46E5).withValues(alpha: 0.7)),
                    const SizedBox(width: 5),
                    Text(
                      'Managed by Team MediPackages',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: const Color(0xFF4F46E5).withValues(alpha: 0.7),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Close button
                SizedBox(
                  width: double.infinity,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF4F46E5),
                          side: const BorderSide(color: Color(0xFF4F46E5)),
                          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 24),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                      ),
                      FilledButton(
                        onPressed: () => _launchEmailRequest(dialogCtx),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF4F46E5),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 24),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text(
                          'Send Mail',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _onSecurityThreatDetected() {
    if (mounted) {
      setState(() {}); // Rebuild to show the security blocked screen if threatCause != null
    }
  }

  bool _isSessionWarningShowing = false;

  /// Shows a dialog warning the user that another device is using their account.
  /// Called both from the initial gate-check and the 30-second timer.
  void _showSessionConflictWarning() {
    if (!mounted || _isSessionWarningShowing) return;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    _isSessionWarningShowing = true;
    try {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 60),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [const Color(0xFF2D1B1B), const Color(0xFF1A0F0F)]
                  : [const Color(0xFFFFF5F5), const Color(0xFFFFEBEB)],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withValues(alpha: isDark ? 0.35 : 0.18),
                blurRadius: 40,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFDC2626), Color(0xFFEF4444)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withValues(alpha: 0.4),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.devices_other_rounded, color: Colors.white, size: 34),
              ),
              const SizedBox(height: 22),

              // Title
              Text(
                'Account In Use',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : const Color(0xFF7F1D1D),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),

              // Body
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.055)
                      : Colors.red.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.red.withValues(alpha: isDark ? 0.25 : 0.18),
                  ),
                ),
                child: Text(
                  'Another device is currently using this account.\n\nSmart Search and AI features are disabled on this device to protect your subscription.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDark ? Colors.white70 : const Color(0xFF991B1B),
                    height: 1.55,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Close button
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text(
                    'Understood',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).then((_) {
      if (mounted) {
        _isSessionWarningShowing = false;
      }
    });
    } catch (e) {
      _isSessionWarningShowing = false;
      AppLogger.log('⚠️ Session conflict dialog error: $e');
    }
  }

  /// Builds a persistent red warning banner for session conflicts.
  Widget _buildSessionConflictBanner(ThemeData theme, bool isDark) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFDC2626), Color(0xFFB91C1C)],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '⚠️ Another device is using this account. Smart Search is disabled.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _executeSearch() async {
    final query = _searchController.text.trim();
    final ds = context.read<DataService>();
    final ss = context.read<SmartSearchService>();

    await ds.setSearch(query);
    ss.setSearchMode(_searchMode);

    if (query.isEmpty) {
      ss.clearSearch();
      return;
    }

    _saveSearchToHistory(query);

    if (_searchMode == SearchMode.smart) {
      final theme = Theme.of(context);
      // Removed overly restrictive 'isTermInDatabase' check that was blocking valid AI abbreviations.

      // 2. Check for potential spelling correction
      final suggestion = await ss.checkSpelling(query);
      if (suggestion != null) {
        if (!mounted) return;
        final bool? useCorrection = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Did you mean?'),
            content: Text('We found a better match for your search:\n\n"$suggestion"'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Search Original'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Yes, Correct it'),
              ),
            ],
          ),
        );

        if (useCorrection == null) return; // User dismissed dialog

        if (useCorrection) {
          _searchController.text = suggestion;
          // Re-call with new query
          return _executeSearch();

        }
      }



      await _checkInternetStatus();
      if (!_hasInternet) {
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const _NoInternetSmartSearchScreen(),
          ),
        );
        return;
      }

      // ━━ Session Conflict Gate ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
      final authForSession = context.read<AuthService>();
      if (authForSession.isSessionConflict) {
        if (!mounted) return;
        _showSessionConflictWarning();
        return;
      }

      // ━━ AI Access Gate ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
      final hasAiAccess = await AiUsageTrackerService.checkAiAccess();
      if (!mounted) return;
      if (!hasAiAccess) {
        _showAiAccessDeniedDialog(context);
        return;
      }

      // Navigate to InteractiveSearchScreen for step-by-step guided flow
      if (!mounted) return;
      
      final isProUser = Provider.of<AuthService>(context, listen: false).isPro;
      if (isProUser) {
        final queryMentionsPtType = _queryHasPatientType(query);
        final Map<String, String>? results = await showDialog<Map<String, String>>(
          context: context,
          barrierDismissible: false,
          builder: (context) {
            String selectedScheme = _sspScheme;
            String selectedPatientType = _sspPatientType;
            
            return StatefulBuilder(
              builder: (context, setState) {
                final isDark = Theme.of(context).brightness == Brightness.dark;
                final dialogBg = isDark ? const Color(0xFF0F172A) : Colors.white;
                final cardBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
                final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
                
                return AlertDialog(
                  backgroundColor: dialogBg,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  title: Row(
                    children: [
                      const Icon(Icons.psychology, color: Color(0xFFF59E0B), size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'AI Case Configuration',
                          style: TextStyle(
                            color: textPrimary,
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Configure the billing scheme for this case.',
                          style: TextStyle(
                            color: isDark ? Colors.white60 : Colors.black54,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 18),
                        
                        Text(
                          'Target Scheme',
                          style: TextStyle(
                            color: textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => selectedScheme = 'maa'),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  decoration: BoxDecoration(
                                    color: selectedScheme == 'maa'
                                        ? const Color(0xFF3B82F6)
                                        : cardBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: selectedScheme == 'maa'
                                          ? const Color(0xFF3B82F6)
                                          : Colors.transparent,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'MAA Yojana',
                                    style: TextStyle(
                                      color: selectedScheme == 'maa' ? Colors.white : textPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => selectedScheme = 'pmjay'),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  decoration: BoxDecoration(
                                    color: selectedScheme == 'pmjay'
                                        ? const Color(0xFF3B82F6)
                                        : cardBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: selectedScheme == 'pmjay'
                                          ? const Color(0xFF3B82F6)
                                          : Colors.transparent,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'PMJAY',
                                    style: TextStyle(
                                      color: selectedScheme == 'pmjay' ? Colors.white : textPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        
                        if (!queryMentionsPtType) ...[
                          const SizedBox(height: 20),
                          Text(
                            'Patient Type',
                            style: TextStyle(
                              color: textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => selectedPatientType = 'Adult'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    decoration: BoxDecoration(
                                      color: selectedPatientType == 'Adult'
                                          ? const Color(0xFFF59E0B)
                                          : cardBg,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: selectedPatientType == 'Adult'
                                            ? const Color(0xFFF59E0B)
                                            : Colors.transparent,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      'Adult',
                                      style: TextStyle(
                                        color: selectedPatientType == 'Adult' ? Colors.white : textPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => selectedPatientType = 'Pediatric'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    decoration: BoxDecoration(
                                      color: selectedPatientType == 'Pediatric'
                                          ? const Color(0xFFF59E0B)
                                          : cardBg,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: selectedPatientType == 'Pediatric'
                                            ? const Color(0xFFF59E0B)
                                            : Colors.transparent,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      'Pediatric',
                                      style: TextStyle(
                                        color: selectedPatientType == 'Pediatric' ? Colors.white : textPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  actionsPadding: const EdgeInsets.only(bottom: 20, right: 24, left: 24),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, null),
                      child: Text(
                        'Cancel',
                        style: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3B82F6),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                      onPressed: () {
                        Navigator.pop(context, {
                          'scheme': selectedScheme,
                          'patientType': selectedPatientType,
                        });
                      },
                      child: const Text('Start Smart Search', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                );
              },
            );
          },
        );
        
        if (results == null) return;
        
        _sspScheme = results['scheme']!;
        if (!queryMentionsPtType) {
          _sspPatientType = results['patientType']!;
        } else {
          _sspPatientType = 'Adult';
        }
      }

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => InteractiveSearchScreen(
            initialQuery: _searchController.text,
            preSelectedScheme: _sspScheme,
            preSelectedPatientType: _sspPatientType,
          ),
        ),
      );
    }

  }

  bool _queryHasPatientType(String query) {
    final q = query.toLowerCase();
    final hasAge = RegExp(r'\b\d+\s*(?:yr|year|years|yo|yoa|yrs)\b', caseSensitive: false).hasMatch(q) ||
                   RegExp(r'\bage\s*\d+\b', caseSensitive: false).hasMatch(q);
    
    final hasKeywords = q.contains('adult') || 
                        q.contains('pedia') || 
                        q.contains('child') || 
                        q.contains('infant') || 
                        q.contains('newborn') || 
                        q.contains('neonat');
                        
    return hasAge || hasKeywords;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    final authProvider = Provider.of<AuthService>(context);

    if (_isCheckingSecurity) {
      // Show branded loading instead of blank white screen
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/icon/icon.png',
                width: 72,
                height: 72,
                cacheWidth: 144,
                cacheHeight: 144,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (!kIsWeb && SecurityManager.threatCause != null && !authProvider.isSecurityExempt) {
      // 🚨 THREAT BLOCK 🚨
      // Wait 6 seconds and forcefully terminate process (native only)
      Future.delayed(const Duration(seconds: 6), () {
         SystemNavigator.pop(); // Web-safe alternative to exit(0)
      });
      return Scaffold(
        body: ResponsiveContent(
          child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.red.shade900,
                Colors.red.shade800,
                Colors.red.shade700,
              ],
            ),
          ),
          child: Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Lock icon with glow effect
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.shade400.withValues(alpha: 0.6),
                            blurRadius: 30,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.gpp_bad_rounded,
                        size: 90,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Title
                    const Text(
                      'SECURITY ALERT',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Subtitle
                    Text(
                      'Unauthorized Installation Detected',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Reason card
                    Container(
                      padding: const EdgeInsets.all(20),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withValues(alpha: 0.05),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            'REASON',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            SecurityManager.threatCause ?? 'Unknown Security Threat',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Info message
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '⚠️  App Integrity Compromised',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Please install from Google Play Store for secure access',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Loading indicator
                    SizedBox(
                      width: 50,
                      height: 50,
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.white.withValues(alpha: 0.8),
                        ),
                        strokeWidth: 3,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Status message
                    Text(
                      'Terminating app to protect data...',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: ResponsiveContent(
        child: Consumer2<DataService, SmartSearchService>(
        builder: (context, dataService, smartSearchService, child) {
          return RefreshIndicator(
            onRefresh: () async {
              // Ensure we load both sets whenever requested
              await dataService.loadDataset(dataService.currentDataset == 'frequent' || dataService.currentDataset == 'favorites' ? dataService.currentDataset : 'packages');
              // Re-check for updates on pull-to-refresh (silently ignore failures)
              try {
                final info = await UpdateService.checkForUpdate();
                if (mounted && info != null) {
                  setState(() => _updateInfo = info);
                }
              } catch (_) {}
            },
            color: theme.colorScheme.primary,
            backgroundColor: theme.cardColor,
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                _buildModernAppBar(context, theme, isDark),
                if (_updateInfo != null && _updateInfo!['forceUpdate'] == false)
                   SliverToBoxAdapter(
                     child: _buildUpdateBanner(theme),
                   ),
                // ── Session Conflict Warning Banner ──
                if (authProvider.isSessionConflict)
                  SliverToBoxAdapter(
                    child: _buildSessionConflictBanner(theme, isDark),
                  ),
                SliverToBoxAdapter(
                  child: _buildAiUsageWarningBanner(context, theme, isDark),
                ),
                SliverToBoxAdapter(
                  child: _hasInternet
                      ? const SizedBox.shrink()
                      : _buildInternetStatusBanner(theme, isDark),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: 12),
                ),
                SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: ResponsiveLayout.contentMaxWidth(context)),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(ResponsiveLayout.horizontalPadding(context), 0, ResponsiveLayout.horizontalPadding(context), 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                             if (!authProvider.isPro && !_isPromoBannerDismissed) ...[
                              _buildProPromoBanner(context, theme, isDark),
                              const SizedBox(height: 16),
                            ],
                            _buildSearchBarRow(context, dataService, smartSearchService, theme),
                            if (_searchMode == SearchMode.normal) ...[
                              const SizedBox(height: 24),
                              _buildDatasetTabs(context, dataService, theme),
                            ],
                            if (_searchMode == SearchMode.normal) ...[
                              const SizedBox(height: 24),
                              _buildStatsSummary(context, dataService, theme),
                              const SizedBox(height: 24),
                              _buildFilterSection(context, dataService, theme),
                              _buildActiveFilters(context, dataService, theme),
                            ],
                            if (_searchMode == SearchMode.smart) ...[
                              _buildSmartSearchContentWidget(context, dataService, smartSearchService, theme),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (dataService.isLoading)
                  const SliverFillRemaining(
                    child: Center(
                      child: LottieLoader(size: 150),
                    ),
                  )
                else if (dataService.filteredData.isEmpty && _searchMode == SearchMode.normal && dataService.currentSearchQuery.isNotEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search_off, size: 64, color: theme.disabledColor),
                          const SizedBox(height: 16),
                          Text(
                            'No packages available',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text('Try a different search or check spelling', style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.5))),
                        ],
                      ),
                    ),
                  )
                else ...[
                  // Show "Showing results for" when fuzzy search corrected the query
                  if (dataService.correctedSearchQuery != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline, size: 18, color: theme.colorScheme.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: RichText(
                                  text: TextSpan(
                                    style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 14),
                                    children: [
                                      const TextSpan(text: 'Showing results for '),
                                      TextSpan(
                                        text: '"${dataService.correctedSearchQuery}"',
                                        style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: ResponsiveLayout.horizontalPadding(context)),
                    sliver: Builder(
                      builder: (context) {
                        List<MedicalPackage> displayPackages = dataService.filteredData;

                        // In Smart mode, show only AI-selected packages
                        if (_searchMode == SearchMode.smart && smartSearchService.result != null) {
                          final result = smartSearchService.result!;

                          // Collect only the AI-selected package codes
                          final selectedCodes = <String>{};
                          final packagePriority = <String, int>{};
                          int nextPriority = 0;

                          void addPriority(String code) {
                            if (code.isEmpty) return;
                            packagePriority.putIfAbsent(code, () => nextPriority++);
                          }

                          if (result.mainPackage != null) {
                            selectedCodes.add(result.mainPackage!.packageCode);
                            addPriority(result.mainPackage!.packageCode);
                          }
                          if (result.autoImplant != null) {
                            selectedCodes.add(result.autoImplant!.packageCode);
                            addPriority(result.autoImplant!.packageCode);
                          }
                          for (var addon in result.suggestedAddons) {
                            selectedCodes.add(addon.packageCode);
                            addPriority(addon.packageCode);
                          }
                          // Also include raw_packages (alternatives)
                          for (var raw in result.rawPackages) {
                            selectedCodes.add(raw.code);
                            addPriority(raw.code);
                          }

                          // Filter to only selected packages
                          displayPackages = dataService.allData
                              .where((p) => selectedCodes.contains(p.packageCode))
                              .toList();

                          // Keep smart recommendations in deterministic priority order.
                          displayPackages.sort((a, b) {
                            final rankA = packagePriority[a.packageCode] ?? 999999;
                            final rankB = packagePriority[b.packageCode] ?? 999999;
                            if (rankA != rankB) return rankA.compareTo(rankB);
                            return a.packageName.compareTo(b.packageName);
                          });
                        }

                        if (smartSearchService.isSearching) {
                          if (_searchMode == SearchMode.smart) {
                            return _buildSmartLoadingState(theme, isDark);
                          }
                          return const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.all(40.0),
                              child: Center(
                                child: LottieLoader(size: 120),
                              ),
                            ),
                          );
                        }

                        if (_searchMode == SearchMode.smart && smartSearchService.result == null) {
                          return const SliverToBoxAdapter(child: SizedBox.shrink());
                        }

                        final showSmartSummaryCard =
                            _searchMode == SearchMode.smart && smartSearchService.result != null;

                        final gridCols = ResponsiveLayout.packageGridColumns(context);
                        final useGrid = gridCols > 1;

                        // Smart summary card (full width, before the grid)
                        final smartSummary = showSmartSummaryCard
                            ? SliverToBoxAdapter(
                                child: FadeInUp(
                                  duration: const Duration(milliseconds: 380),
                                  child: RepaintBoundary(child: Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: _buildAIResultsCard(context, smartSearchService, theme),
                                  )),
                                ),
                              )
                            : null;

                        Widget buildCard(int pkgIndex) {
                          final pkg = displayPackages[pkgIndex];
                          final card = _buildCleanPackageCard(
                            context,
                            pkg,
                            theme,
                            isDark,
                            smartMode: _searchMode == SearchMode.smart,
                            smartRank: _searchMode == SearchMode.smart ? pkgIndex + 1 : null,
                          );
                          if (pkgIndex < 4) {
                            return FadeInUp(
                              duration: const Duration(milliseconds: 400),
                              delay: Duration(milliseconds: pkgIndex * 50),
                              child: RepaintBoundary(child: card),
                            );
                          }
                          return card;
                        }

                        // Multi-column grid for tablet/desktop
                        if (useGrid) {
                          return SliverMainAxisGroup(
                            slivers: [
                              if (smartSummary != null) smartSummary,
                              SliverGrid(
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: gridCols,
                                  crossAxisSpacing: ResponsiveLayout.gridSpacing(context),
                                  mainAxisSpacing: ResponsiveLayout.gridSpacing(context),
                                  childAspectRatio: ResponsiveLayout.packageCardAspectRatio(context),
                                ),
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) => buildCard(index),
                                  childCount: displayPackages.length,
                                ),
                              ),
                            ],
                          );
                        }

                        // Single column for mobile (original layout)
                        return SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              if (showSmartSummaryCard && index == 0) {
                                return FadeInUp(
                                  duration: const Duration(milliseconds: 380),
                                  child: RepaintBoundary(child: _buildAIResultsCard(context, smartSearchService, theme)),
                                );
                              }
                              final pkgIndex = showSmartSummaryCard ? index - 1 : index;
                              return buildCard(pkgIndex);
                            },
                            childCount: displayPackages.length + (showSmartSummaryCard ? 1 : 0),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          );
        },
      ),
      ),
      bottomNavigationBar: Consumer<DataService>(
        builder: (context, dataService, _) => _buildPaginationBar(context, dataService, theme),
      ),
    );
  }

  Widget _buildAiUsageWarningBanner(BuildContext context, ThemeData theme, bool isDark) {
    final auth = context.read<AuthService>();
    final user = auth.currentUser;
    if (user == null) return const SizedBox.shrink();

    return StreamBuilder<AiLimitStatus>(
      stream: AiUsageTrackerService.watchLimitStatus(),
      builder: (context, snapshot) {
        final live = snapshot.data;
        if (live == null) return const SizedBox.shrink();

        final usedToday = live.usedToday;
        final dailyLimit = live.limit;
        final remaining = live.remaining;
        final isLimitReached = usedToday >= dailyLimit;

        // Condition to show: either we are reached or we are nearing (remaining < 15% or < 5000 tokens)
        final isWarningZone = !isLimitReached && (remaining < (dailyLimit * 0.15) || remaining < 5000);
        if (!isLimitReached && !isWarningZone) {
          return const SizedBox.shrink();
        }

        final progress = dailyLimit <= 0 ? 0.0 : (usedToday / dailyLimit).clamp(0.0, 1.0);
        
        // --- Red Alert UI (Reached) ---
        if (isLimitReached) {
          return StreamBuilder<int>(
            stream: Stream.periodic(const Duration(seconds: 1), (i) => i),
            builder: (context, _) {
              // Reset happens at 12:00 AM IST
              final nowUtc = DateTime.now().toUtc();
              final nowIst = nowUtc.add(const Duration(hours: 5, minutes: 30));
              
              // Midnight of the next IST day
              final tomorrowIst = DateTime.utc(nowIst.year, nowIst.month, nowIst.day + 1);
              // Convert IST midnight back to UTC to compare with nowUtc
              final midnightIstInUtc = tomorrowIst.subtract(const Duration(hours: 5, minutes: 30));
              
              final diff = midnightIstInUtc.difference(nowUtc);
              
              final h = diff.inHours.toString().padLeft(2, '0');
              final m = (diff.inMinutes % 60).toString().padLeft(2, '0');
              final s = (diff.inSeconds % 60).toString().padLeft(2, '0');
              final timeStr = "${h}h ${m}m ${s}s";

              return Container(
                margin: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [const Color(0xFF5F1414), const Color(0xFF450A0A)]
                    : [const Color(0xFFFEF2F2), const Color(0xFFFEE2E2)],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.red.withValues(alpha: 0.55)),
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withValues(alpha: isDark ? 0.16 : 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(Icons.lock_clock_rounded, color: Colors.red, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ALL AI LIMIT UTILIZED',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Resetting in $timeStr',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark ? const Color(0xFFFCA5A5).withValues(alpha: 0.8) : const Color(0xFFB91C1C),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.red.withValues(alpha: 0.15),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    minimumSize: const Size(0, 32),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('INFO', style: TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          );
        },
      );
    }

        // --- Orange Warning UI (Nearing) ---
        return Container(
          margin: const EdgeInsets.fromLTRB(20, 6, 20, 0),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [const Color(0xFF2F2615), const Color(0xFF221C10)]
                  : [const Color(0xFFFFF8E1), const Color(0xFFFFF2CC)],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.65)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.16 : 0.10),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B), size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'AI usage is nearing today\'s limit',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: isDark ? const Color(0xFFFDE68A) : const Color(0xFF7C2D12),
                      ),
                    ),
                  ),
                  Text(
                    '${(usedToday / 1000).toStringAsFixed(1)}k/${(dailyLimit / 1000).toStringAsFixed(0)}k tokens',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'You have only ${NumberFormat.decimalPattern().format(remaining)} tokens remaining today (approx. ${(remaining / 1800).ceil().clamp(0, 100)} queries left).',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? const Color(0xFFFDE68A).withValues(alpha: 0.92) : const Color(0xFF7C2D12),
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: const Color(0xFFF59E0B).withValues(alpha: 0.18),
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFF59E0B)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInternetStatusBanner(ThemeData theme, bool isDark) {
    final bgColor = _hasInternet
        ? Colors.green.withValues(alpha: isDark ? 0.20 : 0.12)
        : Colors.orange.withValues(alpha: isDark ? 0.22 : 0.14);
    final borderColor = _hasInternet ? Colors.green.shade400 : Colors.orange.shade600;
    final textColor = _hasInternet ? Colors.green.shade700 : Colors.orange.shade800;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor.withValues(alpha: 0.55)),
        ),
        child: Row(
          children: [
            Icon(
              _hasInternet ? Icons.wifi_rounded : Icons.wifi_off_rounded,
              size: 18,
              color: textColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _hasInternet
                    ? 'Internet connected'
                    : 'No internet. Some app functions will not work.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Removed _readAiLimitStatus which was outdated and buggy.
  // Using AiUsageTrackerService.watchLimitStatus() via StreamBuilder instead.


  Widget _buildModernAppBar(BuildContext context, ThemeData theme, bool isDark) {
    return SliverAppBar(
      backgroundColor: theme.scaffoldBackgroundColor,
      elevation: 0,
      pinned: true,
      expandedHeight: 72,
      titleSpacing: 16,
      title: FadeInDown(
        duration: const Duration(milliseconds: 800),
        child: RepaintBoundary(child: Row(
          children: [
            // 1. App Icon
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/icon/icon.png',
                  height: 32,
                  width: 32,
                  fit: BoxFit.cover,
                  cacheWidth: 64,
                  cacheHeight: 64,
                ),
              ),
            ),
            const SizedBox(width: 10),
            
            // 2. Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MediPackages',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800, 
                      fontSize: 18, 
                      color: theme.colorScheme.onSurface,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Text(
                    'Developed by ${AppConfig.institutionName}',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(width: 8),


          ],
        )),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 20),
          child: FadeInDown(
             duration: const Duration(milliseconds: 800),
             delay: const Duration(milliseconds: 100),
             child: RepaintBoundary(child: Row(
               children: [
                 GestureDetector(
                   key: _newsButtonKey,
                   onTap: () {
                     Navigator.push(
                       context,
                       MaterialPageRoute(builder: (context) => const NewslettersScreen()),
                     );
                   },
                   child: Container(
                     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                     decoration: BoxDecoration(
                       color: Colors.white.withValues(alpha: 0.1),
                       borderRadius: BorderRadius.circular(20),
                       border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                     ),
                     child: const Row(
                       children: [
                         Icon(Icons.newspaper_rounded, color: Colors.white, size: 16),
                         SizedBox(width: 6),
                         Text(
                           'NEWS',
                           style: TextStyle(
                             color: Colors.white,
                             fontWeight: FontWeight.bold,
                             fontSize: 11,
                             letterSpacing: 0.5,
                           ),
                         ),
                       ],
                     ),
                   ),
                 ),
                 const SizedBox(width: 12),
                 Consumer<AuthService>(
                   builder: (context, auth, _) {
                      return PopupMenuButton<String>(
                        key: _appBarMenuKey,
                        tooltip: 'Features',
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        offset: const Offset(0, 50),
                       onSelected: (value) {
                         if (value == 'cart') {
                           Navigator.push(context, SlideUpRoute(page: const CartScreen()));
                         } else if (value == 'ocr') {
                           if (kIsWeb) {
                             ScaffoldMessenger.of(context).showSnackBar(
                               const SnackBar(
                                 content: Text('OCR document scanner is available on mobile app only.'),
                                 behavior: SnackBarBehavior.floating,
                               ),
                             );
                             return;
                           }
                           // ━━ Pro Subscription Gate for OCR ━━━━━━━━━━━━━━━
                           final authService = Provider.of<AuthService>(context, listen: false);
                           if (!authService.isPro) {
                             // Show App Store compliant Pro gate
                             ProLockedOverlay.show(context, featureName: 'OCR Scanner');
                             return;
                           }
                           // ━━ AI Access Gate for OCR ━━━━━━━━━━━━━━━━━━━━━━━━
                           AiUsageTrackerService.checkAiAccess().then((hasAccess) {
                             if (!mounted) return;
                             if (!hasAccess) {
                               _showAiAccessDeniedDialog(context);
                               return;
                             }
                             Navigator.push(
                               context,
                               MaterialPageRoute(
                                 builder: (_) => OcrErrorBoundary(
                                   child: ChangeNotifierProvider(
                                     create: (_) => OcrProvider(),
                                     child: const ComingSoonScreen(),
                                   ),
                                 ),
                               ),
                             );
                           });
                         } else if (value == 'settings') {
                           Navigator.push(context, SlideUpRoute(page: const SettingsScreen()));
                         } else if (value == 'admin') {
                           Navigator.push(context, SlideUpRoute(page: const AdminDashboard()));
                         }
                       },
                       itemBuilder: (BuildContext context) {
                         final iconColor = Theme.of(context).colorScheme.onSurface;
                         final textStyle = TextStyle(color: iconColor, fontWeight: FontWeight.w500);
                         return <PopupMenuEntry<String>>[
                          PopupMenuItem<String>(
                            value: 'cart',
                            child: Row(
                              children: [
                                Icon(Icons.description_outlined, size: 20, color: iconColor),
                                const SizedBox(width: 12),
                                Text('Package Lists', style: textStyle),
                              ],
                            ),
                          ),
                          PopupMenuItem<String>(
                            value: 'ocr',
                            child: Row(
                              children: [
                                Icon(Icons.document_scanner_outlined, size: 20, color: iconColor),
                                const SizedBox(width: 12),
                                Text('OCR Scanner', style: textStyle),
                                if (!Provider.of<AuthService>(context, listen: false).isPro) ...[
                                  const SizedBox(width: 6),
                                  Icon(Icons.lock_outline_rounded, size: 14, color: iconColor.withValues(alpha: 0.4)),
                                ],
                              ],
                            ),
                          ),
                          PopupMenuItem<String>(
                            value: 'settings',
                            child: Row(
                              children: [
                                Icon(Icons.settings, size: 20, color: iconColor),
                                const SizedBox(width: 12),
                                Text('Settings', style: textStyle),
                              ],
                            ),
                          ),
                          if (auth.isAdmin)
                            const PopupMenuDivider(),
                          if (auth.isAdmin)
                            PopupMenuItem<String>(
                              value: 'admin',
                              child: Row(
                                children: [
                                  Icon(Icons.admin_panel_settings, size: 20, color: Theme.of(context).colorScheme.primary),
                                  const SizedBox(width: 12),
                                  Text('Admin Dashboard', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                        ];
                       },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.15),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              MPAnimatedIcon(color: theme.colorScheme.onSurface, size: 22),
                              const SizedBox(width: 4),
                              Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                            ],
                          ),
                        ),
                     );
                   }
                 ),
               ],
             )),
           ),
         ),
      ],
    );
  }

  Widget _buildSearchBarRow(BuildContext context, DataService dataService, SmartSearchService smartSearchService, ThemeData theme) {
    final isPro = Provider.of<AuthService>(context, listen: false).isPro;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_searchMode == SearchMode.normal) ...[
          FadeIn(
            duration: const Duration(milliseconds: 800),
            delay: const Duration(milliseconds: 200),
            child: _buildPackageListDropdown(context, dataService, theme),
          ),
          const SizedBox(height: 12),
        ],
        // Search Mode Selector
        FadeIn(
          duration: const Duration(milliseconds: 800),
          delay: const Duration(milliseconds: 200),
          child: _buildSearchModeSelector(theme, dataService, smartSearchService),
        ),
        const SizedBox(height: 12),
        // Main Search Field
        FadeIn(
          duration: const Duration(milliseconds: 800),
          delay: const Duration(milliseconds: 200),
          child: AnimatedBuilder(
            animation: sspMotionController,
            builder: (context, textFieldChild) {
              return CustomPaint(
                foregroundPainter: _LaserBorderPainter(
                  progress: sspMotionController.value,
                  isLaserActive: _searchMode == SearchMode.smart,
                  laserColor: const Color(0xFF0EA5E9), // Cyan/sky blue laser sweep
                ),
                child: Container(
                  key: _searchFieldKey,
                  decoration: BoxDecoration(
                    color: theme.cardTheme.color,
                    borderRadius: BorderRadius.circular(16),
                    border: _searchMode == SearchMode.smart
                        ? null
                        : Border.all(
                            color: theme.brightness == Brightness.dark ? Colors.white.withOpacity(0.08) : Colors.grey.withOpacity(0.15),
                          ),
                    boxShadow: _searchMode == SearchMode.smart
                        ? [
                            BoxShadow(
                              color: const Color(0xFF0EA5E9).withOpacity(0.08 * (1.0 + math.sin(sspMotionController.value * 2 * math.pi))),
                              blurRadius: 10,
                              spreadRadius: 0.5,
                            ),
                            BoxShadow(
                              color: theme.shadowColor.withValues(alpha: 0.03),
                              blurRadius: 20,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : [
                            BoxShadow(
                              color: theme.shadowColor.withValues(alpha: 0.05),
                              blurRadius: 20,
                              offset: const Offset(0, 4),
                            ),
                          ],
                  ),
                  child: textFieldChild,
                ),
              );
            },
            child: TextField(
              controller: _searchController,
              readOnly: _searchMode == SearchMode.smart && !_hasAiAccess,
              onTap: () {
                if (_searchMode == SearchMode.smart && !_hasAiAccess) {
                  _showAiAccessDeniedDialog(context);
                }
              },
              onChanged: (val) => _onSearchChanged(val),
              onSubmitted: (_) {
                _executeSearch();
                FocusScope.of(context).unfocus();
              },
              maxLines: _searchMode == SearchMode.smart ? 3 : 1,
              minLines: 1,
              keyboardType: _searchMode == SearchMode.smart
                  ? TextInputType.multiline
                  : TextInputType.text,
              textInputAction: _searchMode == SearchMode.smart
                  ? TextInputAction.newline
                  : TextInputAction.search,
              style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 16),
              decoration: InputDecoration(
                hintText: _getSearchHint(),
                hintStyle: TextStyle(color: theme.hintColor.withValues(alpha: 0.5)),
                suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Search',
                            icon: Icon(Icons.search_rounded, color: theme.colorScheme.primary),
                            onPressed: smartSearchService.isSearching
                                ? null
                                : () => _executeSearch(),

                          ),
                          if (dataService.currentSearchQuery.isNotEmpty || _searchController.text.isNotEmpty || smartSearchService.isSearching)
                            ...[
                              if (smartSearchService.isSearching)
                                const Padding(
                                  padding: EdgeInsets.only(right: 8.0),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                ),
                              IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  dataService.setSearch('');
                                  smartSearchService.clearSearch();
                                  smartSearchService.clearProcedureAndDisease();
                                },
                              ),
                            ],
                        ],
                      ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
            ),
          ),
        ),
        if (_searchMode == SearchMode.smart && smartSearchService.result != null) ...[
          const SizedBox(height: 12),
          _buildSmartModeHero(theme, smartSearchService, isPro),
        ] else if (_searchMode == SearchMode.smart && smartSearchService.result == null && _searchController.text.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.auto_awesome, size: 13, color: theme.colorScheme.primary.withOpacity(0.85)),
              const SizedBox(width: 6),
              Text(
                isPro ? 'SmartSearch Pro Engine Active' : 'Smart Match Engine Active',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary.withOpacity(0.85),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildProPromoBanner(BuildContext context, ThemeData theme, bool isDark) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E1E38), const Color(0xFF121226)]
              : [const Color(0xFFF0F3FF), const Color(0xFFE2E7FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF6366F1).withValues(alpha: isDark ? 0.35 : 0.25),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: isDark ? 0.15 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Positioned(
              right: -30,
              top: -30,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.08),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Upgrade to Pro',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'PREMIUM',
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF6366F1),
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Unlock OCR Scanner, PDF Exports, & AI Autopilot for PMJAY cases.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: isDark ? Colors.white70 : const Color(0xFF475569),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: () => ProLockedOverlay.show(context, featureName: 'MediPackages Pro'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6366F1),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    child: const Text('Upgrade'),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 6,
              top: 6,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    setState(() {
                      _isPromoBannerDismissed = true;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Icon(
                      Icons.close,
                      size: 16,
                      color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSmartSearchContentWidget(BuildContext context, DataService ds, SmartSearchService ss, ThemeData theme) {
    if (ss.result != null) {
      return const SizedBox.shrink();
    }
    if (ss.isSearching) {
      return const SizedBox.shrink();
    }
    if (ss.error.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: _buildSmartSearchErrorCard(theme, ss.error),
      );
    }
    if (ds.currentSearchQuery.isNotEmpty || _searchController.text.trim().isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: _buildSmartSearchPrompt(
          theme,
          'Smart Search is ready. Tap the search button to see results.',
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: _buildSmartSearchHintAnimation(theme),
    );
  }

  Widget _buildSmartModeHero(ThemeData theme, SmartSearchService smartSearchService, bool isPro) {
    final isDark = theme.brightness == Brightness.dark;
    final hasResult = smartSearchService.result != null;
    final totalMatches = smartSearchService.result?.rawPackages.length ?? 0;
    final addons = smartSearchService.result?.suggestedAddons.length ?? 0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF0F274A), const Color(0xFF162A42)]
              : [const Color(0xFFE8F1FF), const Color(0xFFF3F8FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: isDark ? 0.45 : 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withValues(alpha: isDark ? 0.18 : 0.10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.auto_awesome, size: 16, color: theme.colorScheme.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isPro ? 'SmartSearch Pro Engine' : 'Smart Match Engine',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'PREMIUM',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hasResult
                ? 'Curated matches based on your intent and package compatibility.'
                : 'Type a condition or procedure. Smart Search will prioritize best-fit packages first.',
            style: TextStyle(
              fontSize: 12,
              height: 1.35,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
            ),
          ),
          if (hasResult) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                _buildSmartMetric(theme, '$totalMatches', 'Matches', order: 0),
                const SizedBox(width: 8),
                _buildSmartMetric(theme, '$addons', 'Add-ons', order: 1),
                const SizedBox(width: 8),
                _buildSmartMetric(
                  theme,
                  smartSearchService.result!.mainPackage != null ? '1' : '0',
                  'Primary',
                  order: 2,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSmartMetric(ThemeData theme, String value, String label, {int order = 0}) {
    return Expanded(
      child: FadeInUp(
        duration: const Duration(milliseconds: 420),
        delay: Duration(milliseconds: 80 + (order * 90)),
        child: RepaintBoundary(child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.22)),
          ),
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        )),
      ),
    );
  }

  String _confidenceLabel(int? rank) {
    final r = rank ?? 99;
    if (r <= 1) return '98%';
    if (r <= 2) return '95%';
    if (r <= 3) return '92%';
    if (r <= 5) return '88%';
    if (r <= 8) return '82%';
    return '76%';
  }

  Color _confidenceColor(int? rank) {
    final r = rank ?? 99;
    if (r <= 3) return Colors.green;
    if (r <= 6) return Colors.teal;
    return Colors.orange;
  }

  Widget _buildSmartTag({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfidenceChip(ThemeData theme, int? smartRank) {
    final color = _confidenceColor(smartRank);
    return _buildSmartTag(
      icon: Icons.verified_rounded,
      label: 'Confidence ${_confidenceLabel(smartRank)}',
      color: color,
    );
  }

  Widget _buildSmartMatchChip(ThemeData theme, int? smartRank) {
    final smartAccent = theme.colorScheme.primary;
    return _buildSmartTag(
      icon: Icons.auto_awesome,
      label: smartRank == null ? 'AI Match' : 'AI Match #$smartRank',
      color: smartAccent,
    );
  }

  Widget _buildSmartLoadingState(ThemeData theme, bool isDark) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 16),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [const Color(0xFF10233D), const Color(0xFF1C2E45)]
                      : [const Color(0xFFEAF3FF), const Color(0xFFF7FAFF)],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Searching for best matching packages...',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(2, (index) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                height: 132,
                decoration: BoxDecoration(
                  color: theme.cardTheme.color,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: theme.dividerColor.withValues(alpha: 0.45)),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSmartSearchPrompt(ThemeData theme, String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Icon(Icons.travel_explore_rounded, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEngineStatusChip(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xFF10B981).withOpacity(0.25),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: pulseAnim,
            builder: (context, child) {
              return Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(pulseAnim.value),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF10B981).withOpacity(0.5 * (1.0 - pulseAnim.value)),
                      blurRadius: 4,
                      spreadRadius: 2 * (1.0 - pulseAnim.value),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(width: 6),
          const Text(
            'ACTIVE STANDBY',
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF10B981),
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmartSearchHintAnimation(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 0, 0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: primary.withOpacity(isDark ? 0.08 : 0.05),
          ),
          color: isDark ? const Color(0xFF0F172A).withOpacity(0.15) : Colors.grey.withOpacity(0.01),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Positioned.fill(
                child: _NeuralNodesBackdrop(color: primary.withOpacity(0.35)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_awesome,
                                  color: primary,
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Quick-Test Scenarios',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.0,
                                      color: theme.colorScheme.onSurface,
                                      letterSpacing: 0.1,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          _buildEngineStatusChip(theme),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 168,
                      child: NotificationListener<UserScrollNotification>(
                        onNotification: (notification) {
                          _startScenarioAutoSwipe();
                          return true;
                        },
                        child: PageView(
                          controller: _scenarioPageController,
                          physics: const BouncingScrollPhysics(),
                          onPageChanged: (page) {
                            setState(() {
                              _currentScenarioPage = page;
                            });
                          },
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4.0),
                              child: _ClinicalScenarioCard(
                                title: 'Bilateral TKR',
                                badgeText: 'Case 1',
                                description: '68yo Male with severe osteoarthritis of knees. Shifted to ICU for 1 day post-op for pain management.',
                                fullQuery: 'A 68-year-old male with severe bilateral osteoarthritis of the knees admitted for bilateral total knee replacement (TKR). Patient was shifted to ICU post-op for 1 day for pain management.',
                                icon: Icons.healing_outlined,
                                accentColor: Colors.blue,
                                onTap: () {
                                  _searchController.text = 'A 68-year-old male with severe bilateral osteoarthritis of the knees admitted for bilateral total knee replacement (TKR). Patient was shifted to ICU post-op for 1 day for pain management.';
                                  setState(() {
                                    _sspScheme = 'maa';
                                    _sspPatientType = 'Adult';
                                  });
                                  _executeSearch();
                                },
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4.0),
                              child: _ClinicalScenarioCard(
                                title: 'STEMI & PTCA',
                                badgeText: 'Case 2',
                                description: '72yo Male, history of CABG, presents with sudden chest pain. PTCA + stent done, ICU 3 days, 2u blood.',
                                fullQuery: '72-year-old male with a past history of CABG (5 years ago) presents with sudden onset crushing chest pain. EKG shows ST-elevation Myocardial Infarction (STEMI). Emergency cardiac catheterization was done and patient underwent PTCA with stent placement. Shifted to ICU for 3 days due to hemodynamic instability and received 2 units of whole blood transfusion.',
                                icon: Icons.favorite_border_rounded,
                                accentColor: Colors.redAccent,
                                onTap: () {
                                  _searchController.text = '72-year-old male with a past history of CABG (5 years ago) presents with sudden onset crushing chest pain. EKG shows ST-elevation Myocardial Infarction (STEMI). Emergency cardiac catheterization was done and patient underwent PTCA with stent placement. Shifted to ICU for 3 days due to hemodynamic instability and received 2 units of whole blood transfusion.';
                                  setState(() {
                                    _sspScheme = 'maa';
                                    _sspPatientType = 'Adult';
                                  });
                                  _executeSearch();
                                },
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4.0),
                              child: _ClinicalScenarioCard(
                                title: 'Pediatric Thalassemia',
                                badgeText: 'Case 3',
                                description: '7yo Child, thalassemia history, admitted with respiratory distress. ICU intubation, ventilator 4 days, 2u blood.',
                                fullQuery: 'A 7-year-old child presents with a known history of severe thalassemia and chronic anemia. The patient was admitted to the emergency department with acute respiratory distress and dropping oxygen saturation. The child was immediately shifted to the ICU and required intubation with continuous mechanical ventilator support for the next 4 days and received 2 units of packed red blood cell transfusion.',
                                icon: Icons.child_care_rounded,
                                accentColor: Colors.amber,
                                onTap: () {
                                  _searchController.text = 'A 7-year-old child presents with a known history of severe thalassemia and chronic anemia. The patient was admitted to the emergency department with acute respiratory distress and dropping oxygen saturation. The child was immediately shifted to the ICU and required intubation with continuous mechanical ventilator support for the next 4 days and received 2 units of packed red blood cell transfusion.';
                                  setState(() {
                                    _sspScheme = 'maa';
                                    _sspPatientType = 'Pediatric';
                                  });
                                  _executeSearch();
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (index) {
                        final isCurrent = _currentScenarioPage == index;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          height: 5,
                          width: isCurrent ? 16 : 5,
                          decoration: BoxDecoration(
                            color: isCurrent 
                                ? primary 
                                : (isDark ? Colors.white24 : Colors.black26),
                            borderRadius: BorderRadius.circular(2.5),
                          ),
                        );
                      }),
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

  // _buildHorizontalScenarioCard removed - replaced with _ClinicalScenarioCard widget class below

  bool _isAiLimitReachedMessage(String message) {
    final lower = message.toLowerCase();
    return lower.contains('ai limit reached') ||
        lower.contains("today's ai limit reached") ||
        lower.contains('usage limit reached') ||
        lower.contains('quota exceeded');
  }

  Widget _buildSmartSearchErrorCard(ThemeData theme, String message) {
    final isDark = theme.brightness == Brightness.dark;
    final isAiLimit = _isAiLimitReachedMessage(message);
    final match = RegExp(r'\((\d+)\s*/\s*(\d+)\)').firstMatch(message);
    final used = int.tryParse(match?.group(1) ?? '');
    final limit = int.tryParse(match?.group(2) ?? '');
    final progress = (used != null && limit != null && limit > 0)
        ? (used / limit).clamp(0.0, 1.0)
        : 0.0;

    final accent = isAiLimit ? const Color(0xFFEF4444) : theme.colorScheme.error;

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 0, 20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isAiLimit
                ? (isDark
                    ? [const Color(0xFF2F1717), const Color(0xFF201111)]
                    : [const Color(0xFFFFF3F2), const Color(0xFFFFFAF9)])
                : [theme.cardColor, theme.cardColor],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.45)),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: isDark ? 0.20 : 0.10),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isAiLimit ? Icons.hourglass_disabled_rounded : Icons.error_outline_rounded,
                    color: accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isAiLimit ? 'AI limit reached for today' : 'Search error',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              isAiLimit
                  ? 'You have exhausted today\'s AI quota. Please try again tomorrow or contact Super Admin.'
                  : message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isDark ? Colors.white70 : const Color(0xFF4B5563),
                height: 1.35,
              ),
            ),
            if (isAiLimit && used != null && limit != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'Usage',
                    style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  Text(
                    '$used/$limit',
                    style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  minHeight: 7,
                  value: progress,
                  backgroundColor: accent.withValues(alpha: 0.18),
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _launchEmailRequest(context, closeCurrentRoute: false),
                  icon: const Icon(Icons.mail_outline_rounded, size: 18),
                  label: const Text('Send Mail for AI Access'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accent,
                    side: BorderSide(color: accent.withValues(alpha: 0.7)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAIResultsCard(BuildContext context, SmartSearchService ss, ThemeData theme) {
    final result = ss.result!;
    final isDark = theme.brightness == Brightness.dark;
    final addonCount = result.suggestedAddons.length;
    final totalVisible = result.rawPackages.length;
    final warningCount = result.blockedRules.length;
    final approval = result.approvalLikelihood.isNotEmpty
        ? result.approvalLikelihood
        : 'REVIEW';

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF0F2038), const Color(0xFF102A4A), const Color(0xFF15365D)]
              : [const Color(0xFFEAF3FF), const Color(0xFFF5FAFF), const Color(0xFFFFFFFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.28),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withValues(alpha: isDark ? 0.20 : 0.12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.psychology_alt_rounded, color: theme.colorScheme.primary, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Smart Search Results',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: theme.colorScheme.primary,
                        letterSpacing: 0.2,
                      ),
                    ),
                    Text(
                      'Relevance-ranked results',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: approval == 'HIGH'
                      ? Colors.green.withValues(alpha: 0.15)
                      : approval == 'LOW' || approval == 'REJECTED'
                          ? Colors.orange.withValues(alpha: 0.16)
                          : theme.colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  approval,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: approval == 'HIGH'
                        ? Colors.green.shade700
                        : approval == 'LOW' || approval == 'REJECTED'
                            ? Colors.orange.shade700
                            : theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildSmartTag(
                icon: Icons.stars_rounded,
                label: '${result.mainPackage != null ? 1 : 0} Primary',
                color: theme.colorScheme.primary,
              ),
              _buildSmartTag(
                icon: Icons.add_circle_outline_rounded,
                label: '$addonCount Add-ons',
                color: const Color(0xFF0EA5E9),
              ),
              _buildSmartTag(
                icon: Icons.grid_view_rounded,
                label: '$totalVisible Matches',
                color: const Color(0xFF7C3AED),
              ),
              _buildSmartTag(
                icon: Icons.gpp_maybe_rounded,
                label: '$warningCount Alerts',
                color: warningCount > 0 ? Colors.orange : const Color(0xFF16A34A),
              ),
            ],
          ),

          if (result.doctorReasoning.isNotEmpty)
            ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: isDark ? Colors.black.withValues(alpha: 0.20) : Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.14)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.medical_information_rounded, size: 16, color: theme.colorScheme.primary),
                        const SizedBox(width: 6),
                        Text(
                          'Search Reasoning',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      result.doctorReasoning,
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurface,
                        height: 1.42,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],

          if (result.mainPackage != null) ...[
            const SizedBox(height: 12),
            _buildRecommendedPackageChip(
              context: context,
              label: 'PRIMARY',
              code: result.mainPackage!.packageCode,
              name: result.mainPackage!.packageName.split('\n').first,
              rate: result.mainPackage!.rate,
              color: const Color(0xFF16A34A),
              theme: theme,
            ),
          ],

          if (result.compatibleImplants.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...result.compatibleImplants.map((implant) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _buildRecommendedPackageChip(
                context: context,
                label: 'IMPLANT',
                code: implant.packageCode,
                name: implant.packageName.split('\n').first,
                rate: implant.rate,
                color: const Color(0xFFF97316),
                theme: theme,
              ),
            )),
          ],

          if (result.compatibleStratifications.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...result.compatibleStratifications.map((strat) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _buildRecommendedPackageChip(
                context: context,
                label: 'STRATIFICATION',
                code: strat.packageCode,
                name: strat.packageName.split('\n').first,
                rate: strat.rate,
                color: const Color(0xFF7C3AED),
                theme: theme,
              ),
            )),
          ],

          if (result.suggestedAddons.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...result.suggestedAddons.map((addon) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _buildRecommendedPackageChip(
                context: context,
                label: 'ADD-ON',
                code: addon.packageCode,
                name: addon.packageName.split('\n').first,
                rate: addon.rate,
                color: const Color(0xFF0EA5E9),
                theme: theme,
              ),
            )),
          ],

          if (result.blockedRules.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...result.blockedRules.map((rule) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              margin: const EdgeInsets.only(bottom: 4),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.withValues(alpha: 0.20)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 15, color: Colors.red),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      rule,
                      style: const TextStyle(fontSize: 11.5, color: Colors.red, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            )),
          ],
        ],
      ),
    );
  }

  Widget _buildRecommendedPackageChip({
    required BuildContext context,
    required String label,
    required String code,
    required String name,
    required double rate,
    required Color color,
    required ThemeData theme,
  }) {
    return InkWell(
      onTap: () {
        // Find package and navigate to detail
        final ds = context.read<DataService>();
        final matches = ds.allData.where((p) => p.packageCode == code).toList();
        if (matches.isNotEmpty) {
          final pkg = matches.first;
          ds.incrementViewCount(pkg.packageCode);
          // 🧠 AI Learning: Record Smart Search result selection
          InteractionIntelligenceService.recordSmartSearchSelection(
            query: _searchController.text,
            selectedCode: code,
            allSuggestedCodes: [], // context-dependent
          );
          Navigator.push(context, SlideUpRoute(page: DetailScreen(package: pkg)));
        }
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Builder(
          builder: (context) {
            final ds = context.read<DataService>();
            final matches = ds.allData.where((p) => p.packageCode == code).toList();
            final pkg = matches.isNotEmpty ? matches.first : null;
            final packageType = _resolvePackageTypeLabel(
              name: pkg?.packageName ?? name,
              category: pkg?.packageCategory ?? '',
              stratification: pkg?.packageStratification ?? '',
            );
            final packageTypeColor = _packageTypeColor(packageType);

            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(5),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        code,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: theme.colorScheme.primary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (packageType.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: packageTypeColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: packageTypeColor.withValues(alpha: 0.35)),
                          ),
                          child: Text(
                            packageType,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: packageTypeColor,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      rate == 0 ? '₹____' : '₹${rate.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: color,
                        letterSpacing: -0.4,
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 18, color: color.withValues(alpha: 0.6)),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  bool _isStandaloneText(String value) {
    final text = value.toLowerCase();
    return text.contains('stand-alone') || text.contains('stand alone') || text.contains('standalone');
  }

  bool _isAddOnText(String value) {
    final text = value.toLowerCase();
    return text.contains('add-on') || text.contains('add on') || text.contains('addon') || text.contains('extended los');
  }

  String _resolvePackageTypeLabel({
    required String name,
    required String category,
    required String stratification,
  }) {
    final combined = '$name $category $stratification';
    if (_isStandaloneText(combined)) return 'Stand Alone';
    if (_isAddOnText(combined)) return 'Add On';
    return 'Regular';
  }

  Color _packageTypeColor(String label) {
    switch (label) {
      case 'Stand Alone':
        return Colors.orange;
      case 'Add On':
        return const Color(0xFF0EA5E9);
      default:
        return const Color(0xFF10B981);
    }
  }

  Widget _buildSearchModeSelector(ThemeData theme, DataService ds, SmartSearchService ss) {
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final isPro = Provider.of<AuthService>(context, listen: false).isPro;

    return AnimatedBuilder(
      animation: Listenable.merge([pulseAnim, sspMotionController]),
      builder: (context, child) {
        return Container(
          key: _searchModeSelectorKey,
          height: 48,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.withOpacity(0.12),
              width: 1,
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  // Smooth sliding capsule selector
                  AnimatedAlign(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutBack,
                    alignment: _searchMode == SearchMode.normal
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    child: FractionallySizedBox(
                      widthFactor: 0.5,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: _searchMode == SearchMode.smart
                              ? const LinearGradient(
                                  colors: [
                                    Color(0xFF1E3A8A), // Deep Blue
                                    Color(0xFF2563EB), // Royal Blue
                                    Color(0xFF0EA5E9), // Sky Blue / Cyan
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : LinearGradient(
                                  colors: [
                                    primary,
                                    primary.withOpacity(0.85),
                                  ],
                                ),
                          boxShadow: [
                            BoxShadow(
                              color: (_searchMode == SearchMode.smart ? const Color(0xFF2563EB) : primary)
                                  .withOpacity(0.35 + 0.08 * math.sin(sspMotionController.value * 2 * math.pi)),
                              blurRadius: 8 + 4 * math.sin(sspMotionController.value * 2 * math.pi),
                              spreadRadius: _searchMode == SearchMode.smart ? 0.5 : 0,
                              offset: const Offset(0, 1.5),
                            ),
                          ],
                          border: _searchMode == SearchMode.smart
                              ? Border.all(
                                  color: Colors.white.withOpacity(0.3 + 0.15 * math.sin(sspMotionController.value * 2 * math.pi)),
                                  width: 1,
                                )
                              : null,
                        ),
                        child: CustomPaint(
                          painter: _CyberFlowPainter(
                            animationValue: sspMotionController.value,
                            isSmartMode: _searchMode == SearchMode.smart,
                            color: Colors.white,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                  // Clickable Tab Buttons
                  Row(
                    children: SearchMode.values.map((mode) {
                      final isSelected = _searchMode == mode;
                      final isSmart = mode == SearchMode.smart;
                      final labelColor = isSelected
                          ? Colors.white
                          : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B));

                      Widget labelWidget = Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          isSmart
                              ? _buildAnimatedSmartSearchIcon(isSelected, labelColor, theme)
                              : Icon(
                                  Icons.search_rounded,
                                  size: 16,
                                  color: labelColor,
                                ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _getModeLabel(mode, isPro: isPro),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                color: labelColor,
                                letterSpacing: 0.15,
                              ),
                            ),
                          ),
                        ],
                      );

                      if (!isSelected && isSmart) {
                        labelWidget = _buildUnselectedSSPAnimation(
                          child: labelWidget,
                          theme: theme,
                          isDark: isDark,
                        );
                      }

                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () async {
                            if (mode == SearchMode.smart) {
                              final hasAccess = await AiUsageTrackerService.checkAiAccess();
                              if (mounted) {
                                setState(() {
                                  _hasAiAccess = hasAccess;
                                });
                              }
                              if (!hasAccess) {
                                if (mounted) {
                                  _showAiAccessDeniedDialog(context);
                                }
                                return;
                              }
                            }
                            setState(() => _searchMode = mode);
                            ss.setSearchMode(mode);
                            if (_searchController.text.trim().isEmpty) {
                              ss.clearSearch();
                            }
                          },
                          child: Center(child: labelWidget),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildUnselectedSSPAnimation({
    required Widget child,
    required ThemeData theme,
    required bool isDark,
  }) {
    return AnimatedBuilder(
      animation: sspMotionController,
      builder: (context, childWidget) {
        // Slow soft breathing glow value between 0.05 and 0.20
        final pulse = (0.06 + 0.07 * math.sin(sspMotionController.value * 2 * math.pi)).clamp(0.0, 1.0);
        // Slowly shifting gradient stops
        final sheenVal = -2.5 + (sspMotionController.value * 5.0);

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: const Color(0xFF0EA5E9).withOpacity(pulse),
            border: Border.all(
              color: const Color(0xFF0EA5E9).withOpacity((pulse * 1.5).clamp(0.0, 1.0)),
              width: 0.8,
            ),
          ),
          child: ShaderMask(
            shaderCallback: (bounds) {
              return LinearGradient(
                begin: Alignment(sheenVal - 0.5, -1.0),
                end: Alignment(sheenVal + 0.5, 1.0),
                colors: [
                  Colors.white.withOpacity(0.0),
                  Colors.white.withOpacity(0.15),
                  Colors.white.withOpacity(0.95),
                  Colors.white.withOpacity(0.15),
                  Colors.white.withOpacity(0.0),
                ],
                stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
              ).createShader(bounds);
            },
            blendMode: BlendMode.srcATop,
            child: childWidget,
          ),
        );
      },
      child: child,
    );
  }

  Widget _buildAnimatedSmartSearchIcon(bool isSelected, Color unselectedColor, ThemeData theme) {
    final primary = theme.colorScheme.primary;
    
    return AnimatedBuilder(
      animation: sspMotionController,
      builder: (context, child) {
        final angle = sspMotionController.value * 2 * math.pi;
        final scale = 1.0 + 0.22 * math.sin(sspMotionController.value * 2 * math.pi);
        
        if (isSelected) {
          return Transform.scale(
            scale: scale,
            child: Transform.rotate(
              angle: -angle * 1.5,
              child: const Icon(
                Icons.auto_awesome,
                size: 16,
                color: Colors.white,
              ),
            ),
          );
        }
        
        final lerpedColor = Color.lerp(
          Colors.amber,
          primary,
          (math.sin(sspMotionController.value * 2 * math.pi) + 1.0) / 2.0
        )!;
        
        return Transform.scale(
          scale: scale,
          child: Transform.rotate(
            angle: angle,
            child: Icon(
              Icons.auto_awesome,
              size: 16,
              color: lerpedColor,
            ),
          ),
        );
      },
    );
  }

  IconData _getModeIcon(SearchMode mode) {
    switch (mode) {
      case SearchMode.normal:
        return Icons.search;
      case SearchMode.smart:
        return Icons.auto_awesome;
    }
  }

  String _getModeLabel(SearchMode mode, {bool isPro = false}) {
    switch (mode) {
      case SearchMode.normal:
        return 'Normal Search';
      case SearchMode.smart:
        return isPro ? 'SmartSearch Pro' : 'Smart Search';
    }
  }

  String _getSearchHint() {
    if (_searchMode == SearchMode.smart) {
      return 'Describe the clinical case details (e.g. procedure, symptoms)...';
    } else {
      return 'Search by package code, name, or speciality...';
    }
  }

  Widget _buildPackageListDropdown(BuildContext context, DataService dataService, ThemeData theme) {
    final activeListFilters = dataService.activeFilters['packageList'];
    final hasSelection = activeListFilters != null && activeListFilters.isNotEmpty;
    // For single selection, we can just grab the first one if it exists
    final rawSelection = hasSelection ? activeListFilters.first : 'All';
    String uiSelection = 'All Packages';
    if (rawSelection == 'Standard') {
      uiSelection = 'MAA YOJANA Standard';
    } else if (rawSelection == 'Robotic') uiSelection = 'MAA YOJANA Robotic';
    else if (rawSelection == 'PMJAY') uiSelection = 'PMJAY Packages';

    return AnimatedBuilder(
      animation: pulseAnim,
      builder: (context, child) {
        return Container(
          key: _packageListDropdownKey,
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
      child: PopupMenuButton<String>(
        tooltip: 'Select Package List',
        initialValue: rawSelection,
        color: theme.cardTheme.color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        offset: const Offset(0, 50),
        constraints: BoxConstraints(
          minWidth: MediaQuery.of(context).size.width - 32,
          maxWidth: MediaQuery.of(context).size.width - 32,
        ),
        onSelected: (String value) async {
          // Clear any existing selection
          if (activeListFilters != null) {
            final toRemove = activeListFilters.toList();
            for (var old in toRemove) {
               await dataService.toggleFilter('packageList', old);
            }
          }
          
          if (value != 'All') {
            await dataService.toggleFilter('packageList', value);
          }
        },
        itemBuilder: (context) {
           final lists = ['All', 'Standard', 'Robotic', 'PMJAY'];
           return lists.map((list) {
              final isSelected = list == rawSelection;
              String displayList = 'All Packages';
              if (list == 'Standard') {
                displayList = 'MAA YOJANA Standard';
              } else if (list == 'Robotic') displayList = 'MAA YOJANA Robotic';
              else if (list == 'PMJAY') displayList = 'PMJAY Packages';

              return PopupMenuItem<String>(
                value: list,
                child: Container(
                  width: double.infinity,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    displayList,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              );
           }).toList();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                uiSelection,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              Icon(
                Icons.arrow_drop_down_circle_outlined,
                color: theme.colorScheme.primary,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );  // end Container
      },  // end builder
    );  // end AnimatedBuilder
  }

  Widget _buildDatasetTabs(BuildContext context, DataService dataService, ThemeData theme) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildIconTab(context, Icons.history, 'frequent', 'Frequently Seen', dataService, theme),
          const SizedBox(width: 12),
          _buildIconTab(context, Icons.favorite, 'favorites', 'Favorites', dataService, theme),
          // Both specific package lists removed. Now relying on filters.
        ],
      ),
    );
  }

  Widget _buildIconTab(BuildContext context, IconData icon, String value, String tooltip, DataService ds, ThemeData theme) {
    final isSelected = ds.currentDataset == value;
    final primary = theme.colorScheme.primary;

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: () {
          if (isSelected) {
            ds.loadDataset('packages'); // Toggle off, return to all packages
          } else {
            ds.loadDataset(value); // Toggle on
          }
        },
        borderRadius: BorderRadius.circular(30),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? primary : theme.cardTheme.color,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: isSelected ? primary : theme.dividerColor.withValues(alpha: 0.5)),
            boxShadow: isSelected ? [
              BoxShadow(color: primary.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 2))
            ] : [],
          ),
          child: Icon(
            icon,
            color: isSelected ? Colors.white : theme.colorScheme.onSurface.withValues(alpha: 0.6),
            size: 20,
          ),
        ),
      ),
    );
  }


  Widget _buildUpdateBanner(ThemeData theme) {
    return FadeInDown(
      duration: const Duration(milliseconds: 600),
      child: RepaintBoundary(child: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.orange.shade50, Colors.orange.shade100],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.orange.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.orange.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.system_update, color: Colors.deepOrange),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Update Available',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.deepOrange,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.deepOrange,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'v${_updateInfo!['latestVersion']}',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Get the latest features & fixes.',
                    style: TextStyle(color: Colors.deepOrange.shade800, fontSize: 12),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: () {
                UpdateService.launchUpdateUrl(_updateInfo!['apkUrl']);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepOrange,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              child: const Text('Update'),
            ),
          ],
        ),
      )),
    );
  }

  Widget _buildStatsSummary(BuildContext context, DataService dataService, ThemeData theme) {
    if (dataService.isLoading) return const SizedBox.shrink();
    final isDark = theme.brightness == Brightness.dark;

    return FadeInUp(
      duration: const Duration(milliseconds: 600),
      delay: const Duration(milliseconds: 200),
      child: RepaintBoundary(child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [const Color(0xFF1A1D2E), const Color(0xFF1E2235)]
                : [Colors.white, const Color(0xFFF8F9FF)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark
                ? theme.colorScheme.primary.withValues(alpha: 0.15)
                : theme.colorScheme.primary.withValues(alpha: 0.12),
          ),
          boxShadow: isDark ? [] : [
            BoxShadow(
              color: theme.colorScheme.primary.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildStatCard(
                icon: Icons.inventory_2_outlined,
                label: 'Total Packages',
                value: dataService.filteredRows,
                color: theme.colorScheme.primary,
                theme: theme,
                isDark: isDark,
              ),
            ),
            Container(
              width: 1,
              height: 52,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    theme.dividerColor.withValues(alpha: 0),
                    theme.dividerColor.withValues(alpha: 0.5),
                    theme.dividerColor.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _buildStatCard(
                icon: Icons.medical_services_outlined,
                label: 'Specialities',
                value: dataService.displayedSpecialityCount,
                color: const Color(0xFF00B894),
                theme: theme,
                isDark: isDark,
              ),
            ),
            Container(
              width: 1,
              height: 52,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    theme.dividerColor.withValues(alpha: 0),
                    theme.dividerColor.withValues(alpha: 0.5),
                    theme.dividerColor.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _buildStatCard(
                icon: Icons.category_outlined,
                label: 'Categories',
                value: dataService.displayedCategoryCount,
                color: const Color(0xFFF39C12),
                theme: theme,
                isDark: isDark,
              ),
            ),
          ],
        ),
      )),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required int value,
    required Color color,
    required ThemeData theme,
    required bool isDark,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: color.withValues(alpha: isDark ? 0.15 : 0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 14, color: color),
            ),
            const SizedBox(width: 8),
            TweenAnimationBuilder<int>(
              key: ValueKey(value),
              tween: IntTween(begin: 0, end: value),
              duration: const Duration(milliseconds: 1500),
              curve: Curves.easeOutExpo,
              builder: (context, val, child) {
                // Format large numbers with commas
                final formatted = val.toString().replaceAllMapped(
                  RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                  (m) => '${m[1]},',
                );
                return Text(
                  formatted,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: color,
                    letterSpacing: -0.5,
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white54 : Colors.grey.shade600,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterSection(BuildContext context, DataService dataService, ThemeData theme) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildActionChip(
            context: context, 
            label: 'Sort', 
            icon: Icons.sort, 
            onTap: () => _showSortSheet(context, dataService, theme),
            theme: theme
          ),
          const SizedBox(width: 12),
          if (dataService.activeFilters.isNotEmpty)
             Padding(
                padding: const EdgeInsets.only(right: 12.0),
                child: _buildActionChip(
                  context: context,
                  label: 'Clear',
                  icon: Icons.close,
                  isDestructive: true,
                  onTap: () => dataService.clearFilters(),
                  theme: theme,
                ),
             ),

          ...['category', 'speciality', 'implant', 'govtReserve'].map((field) {
             final isActive = dataService.activeFilters.containsKey(field);
             String label = field;
             if (field == 'govtReserve') label = 'Govt Reserve';
             
             return Padding(
               padding: const EdgeInsets.only(right: 8.0),
               child: FilterChip(
                 label: Text(label[0].toUpperCase() + label.substring(1)),
                 selected: isActive,
                 onSelected: (_) => _showFilterBottomSheet(context, dataService, field, label.toUpperCase(), theme),
                 backgroundColor: theme.cardTheme.color,
                 selectedColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                 labelStyle: TextStyle(
                   color: isActive ? theme.colorScheme.primary : theme.colorScheme.onSurface,
                   fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                   fontSize: 13,
                 ),
                 checkmarkColor: theme.colorScheme.primary,
                 side: BorderSide(
                   color: isActive ? theme.colorScheme.primary : theme.dividerColor.withValues(alpha: 0.5)
                 ),
                 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                 padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
               ),
             );
          }),
        ],
      ),
    );
  }

  Widget _buildActionChip({
    required BuildContext context, 
    required String label, 
    required IconData icon, 
    required VoidCallback onTap,
    required ThemeData theme,
    bool isDestructive = false,
  }) {
    final color = isDestructive ? Colors.red : theme.colorScheme.onSurface;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isDestructive ? Colors.red.withValues(alpha: 0.3) : theme.dividerColor),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveFilters(BuildContext context, DataService dataService, ThemeData theme) {
     if (dataService.activeFilters.isEmpty) return const SizedBox.shrink();
     
     List<Widget> chips = [];
     dataService.activeFilters.forEach((field, values) {
       for (var val in values) {
         chips.add(
           InputChip(
             label: Text(val),
             onDeleted: () => dataService.toggleFilter(field, val),
             deleteIconColor: theme.colorScheme.onPrimary,
             backgroundColor: theme.colorScheme.primary,
             labelStyle: TextStyle(color: theme.colorScheme.onPrimary, fontSize: 12),
             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide.none),
           )
         );
       }
     });

     return Padding(
       padding: const EdgeInsets.only(top: 12),
       child: Wrap(spacing: 8, runSpacing: 8, children: chips),
     );
  }

  Widget _buildCleanPackageCard(
    BuildContext context,
    MedicalPackage pkg,
    ThemeData theme,
    bool isDark, {
    bool smartMode = false,
    int? smartRank,
  }) {
    final smartAccent = theme.colorScheme.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark ? [] : [
          BoxShadow(
            color: smartMode
                ? smartAccent.withValues(alpha: 0.10)
                : Colors.grey.withValues(alpha: 0.05),
            blurRadius: smartMode ? 22 : 15,
            offset: Offset(0, smartMode ? 8 : 5),
          )
        ],
        border: Border.all(
          color: smartMode
              ? smartAccent.withValues(alpha: isDark ? 0.45 : 0.35)
              : theme.dividerColor.withValues(alpha: 0.5),
          width: smartMode ? 1.2 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            // Increment view count
            context.read<DataService>().incrementViewCount(pkg.packageCode);
            Navigator.push(context, SlideUpRoute(page: DetailScreen(package: pkg)));
          },
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (smartMode) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildSmartMatchChip(theme, smartRank),
                      _buildConfidenceChip(theme, smartRank),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _buildCodeBadge(pkg.packageCode, theme),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      pkg.rate == 0 ? '₹____' : '₹${pkg.rate}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold, 
                        color: theme.colorScheme.primary,
                        fontSize: 18
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Builder(
                  builder: (context) {
                    String clean(String value) {
                      return value
                          .replaceAll(RegExp(r'\s+'), ' ')
                          .replaceAll('•', '')
                          .trim();
                    }

                    final rawLines = pkg.packageName
                        .split('\n')
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .toList();

                    final lines = rawLines
                        .expand((line) => line.split('|'))
                        .map(clean)
                        .where((e) => e.isNotEmpty)
                        .toList();

                    if (lines.isEmpty) return const SizedBox.shrink();

                    final title = lines.first;
                    final detailLines = lines
                        .skip(1)
                        .where((line) => !(line.startsWith('[') && line.endsWith(']')))
                        .toList();

                    final bracketLine = rawLines.firstWhere(
                      (line) => line.startsWith('[') && line.endsWith(']'),
                      orElse: () => '',
                    );

                    final procedureTag = bracketLine.isNotEmpty
                        ? bracketLine.replaceAll(RegExp(r'^\[|\]$'), '')
                        : (pkg.packageStratification.isNotEmpty &&
                                pkg.packageStratification.toUpperCase() != 'NO STRATIFICATION' &&
                                pkg.packageStratification.toUpperCase() != 'REGULAR PKG'
                            ? pkg.packageStratification
                            : '');

                    final categoryTag =
                        (pkg.packageCategory.isNotEmpty && pkg.packageCategory.toUpperCase() != 'PACKAGE')
                            ? pkg.packageCategory
                            : '';

                    bool isStandaloneTag(String value) {
                      final text = value.toLowerCase();
                      return text.contains('stand-alone') || text.contains('stand alone') || text.contains('standalone');
                    }

                    final procedureIsStandalone = isStandaloneTag(procedureTag);
                    final categoryIsStandalone = isStandaloneTag(categoryTag);
                    final showStandaloneTag = procedureIsStandalone || categoryIsStandalone;
                    final normalizedProcedureTag = procedureIsStandalone ? '' : procedureTag;
                    final normalizedCategoryTag = categoryIsStandalone ? '' : categoryTag;
                    final packageType = _resolvePackageTypeLabel(
                      name: pkg.packageName,
                      category: pkg.packageCategory,
                      stratification: pkg.packageStratification,
                    );
                    final packageTypeColor = _packageTypeColor(packageType);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                            fontSize: 17,
                          ),
                        ),
                        if (detailLines.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: detailLines.take(2).map((line) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  '• $line',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w400,
                                    fontSize: 14,
                                    height: 1.3,
                                    color: theme.colorScheme.onSurface.withValues(alpha: 0.82),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                        if (smartMode || normalizedProcedureTag.isNotEmpty || normalizedCategoryTag.isNotEmpty || showStandaloneTag || pkg.packageList == 'Robotic') ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (smartMode)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: packageTypeColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: packageTypeColor.withValues(alpha: 0.35)),
                                  ),
                                  child: Text(
                                    packageType,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: packageTypeColor,
                                    ),
                                  ),
                                ),
                              if (showStandaloneTag && !(smartMode && packageType == 'Stand Alone'))
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: Colors.orange.withValues(alpha: 0.35)),
                                  ),
                                  child: const Text(
                                    'Stand Alone',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.orange,
                                    ),
                                  ),
                                ),
                              if (normalizedProcedureTag.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary.withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    normalizedProcedureTag,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                              if (normalizedCategoryTag.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    normalizedCategoryTag,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              if (pkg.packageList == 'Robotic')
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.indigo.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'Robotic',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.indigo.shade400,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                        if (pkg.packageList == 'Robotic' && pkg.specialityName.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            pkg.specialityName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.5)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.1),
                                border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.medical_services_outlined, size: 14, color: isDark ? Colors.red.shade300 : Colors.red.shade700),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      pkg.speciality,
                                      style: TextStyle(
                                        color: isDark ? Colors.red.shade300 : Colors.red.shade700,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.2,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (pkg.govtReserve == 'YES') ...[
                      const SizedBox(width: 8),
                      _buildMiniBadge('Govt Reserved', Colors.orange, theme),
                    ],
                    if (pkg.implant.isNotEmpty && 
                        pkg.implant.toUpperCase() != 'NO IMPLANT' && 
                        pkg.implant.toUpperCase() != 'NO' &&
                        pkg.implant.toUpperCase() != 'NONE') ...[
                      const SizedBox(width: 8),
                      _buildMiniBadge('Implant', Colors.purple, theme),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCodeBadge(String code, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        code,
        style: TextStyle(
          fontSize: 12, 
          fontWeight: FontWeight.w600, 
          color: theme.colorScheme.onSurfaceVariant,
          fontFamily: 'monospace'
        ),
      ),
    );
  }

  Widget _buildMiniBadge(String label, MaterialColor color, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  // ── Notification Dialogs ──

  void _showProUpgradeDialog() {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.workspace_premium_rounded, color: Colors.amber, size: 48),
            ),
            const SizedBox(height: 16),
            const Text('Welcome to Pro! 🎉', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          'Your Pro subscription is now active.\n\nYou now have full access to Smart AI Search, Unlimited Interactive Queries, and more!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('Start Exploring', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  void _showSubscriptionExpiryDialog(int daysLeft) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.info_outline_rounded, color: Colors.orange, size: 28),
            SizedBox(width: 10),
            Expanded(child: Text('Subscription Expiring Soon', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          ],
        ),
        content: Text(
          'Your Pro subscription will expire in $daysLeft day${daysLeft == 1 ? '' : 's'}.\n\nRenew now to avoid losing access to AI features.',
          style: const TextStyle(fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Later'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange.shade600,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
               Navigator.pop(context);
               Navigator.push(context, SlideUpRoute(page: const SettingsScreen()));
            },
            child: const Text('Renew Now'),
          ),
        ],
      ),
    );
  }

  void _showSubscriptionExpiredDialog() {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.error_outline_rounded, color: Colors.red, size: 28),
            SizedBox(width: 10),
            Expanded(child: Text('Subscription Expired', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          ],
        ),
        content: const Text(
          'Your Pro subscription has ended.\n\nYou have been switched to the Free plan. Some premium features are no longer available.',
          style: TextStyle(fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Okay'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
               Navigator.pop(context);
               Navigator.push(context, SlideUpRoute(page: const SettingsScreen()));
            },
            child: const Text('Upgrade Again'),
          ),
        ],
      ),
    );
  }
  void _showAiEnabledDialog() {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF4F46E5).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFF4F46E5), size: 48),
            ),
            const SizedBox(height: 16),
            const Text('AI Unlocked! 🤖', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          'Smart Search is now active on your account!\n\nYou can now use AI-powered package search and Interactive Smart Selection.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4F46E5),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('Awesome!', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  void _showWelcomeNotification(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final hasShown = prefs.getBool('welcome_shown_v1') ?? false;
    if (hasShown) return;
    
    if (!mounted) return;
    prefs.setBool('welcome_shown_v1', true);
    
    final theme = Theme.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.waving_hand_rounded, color: Colors.amber, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Welcome, $name!', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white)),
                  const Text('We are glad to have you here.', style: TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 80),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Widget _buildPaginationBar(BuildContext context, DataService dataService, ThemeData theme) {
    return Container(
       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
       decoration: BoxDecoration(
         color: theme.scaffoldBackgroundColor,
         border: Border(top: BorderSide(color: theme.dividerColor)),
       ),
       child: Row(
         mainAxisAlignment: MainAxisAlignment.center,
         children: [
           Icon(Icons.inventory_2_outlined, size: 16, color: theme.colorScheme.primary),
           const SizedBox(width: 8),
           Text(
             '${dataService.totalRows} packages',
             style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface, fontWeight: FontWeight.w600),
           ),
         ],
       ),
    );
  }

  void _showSortSheet(BuildContext context, DataService dataService, ThemeData theme) {
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.cardTheme.color,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Sort Packages By', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface)),
              const SizedBox(height: 16),
              ...['Rate', 'Code', 'Name', 'SrNo'].map((sort) {
                final key = sort.toLowerCase() == 'srno' ? 'srNo' : sort.toLowerCase();
                final isSelected = dataService.sortColumn == key;
                 return ListTile(
                  leading: Icon(
                    isSelected 
                      ? (dataService.sortAscending ? Icons.arrow_upward : Icons.arrow_downward)
                      : Icons.sort,
                    color: isSelected ? theme.colorScheme.primary : theme.disabledColor,
                  ),
                  title: Text(sort, style: TextStyle(color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurface, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                  onTap: () {
                    dataService.setSort(key);
                    Navigator.pop(context);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  void _showFilterBottomSheet(BuildContext context, DataService dataService, String field, String label, ThemeData theme) {
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.cardTheme.color,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            final uniqueValues = dataService.getUniqueValues(field);
            return StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Filter by $label', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface)),
                          IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close, color: theme.disabledColor)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        controller: scrollController,
                        itemCount: uniqueValues.length,
                        separatorBuilder: (_, __) => Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.5)),
                        itemBuilder: (context, index) {
                           final val = uniqueValues[index];
                           final isSelected = dataService.activeFilters[field]?.contains(val) ?? false;
                           return CheckboxListTile(
                             title: Text(val, style: TextStyle(color: theme.colorScheme.onSurface, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal)),
                             value: isSelected,
                             onChanged: (bool? v) {
                               dataService.toggleFilter(field, val);
                               setState(() {}); 
                             },
                             activeColor: theme.colorScheme.primary,
                             checkColor: theme.colorScheme.onPrimary,
                             contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                           );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            foregroundColor: theme.colorScheme.onPrimary,
                          ),
                          child: const Text('Apply Filters', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildProSettingsPanel(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
    final borderColor = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tune_rounded, color: theme.colorScheme.primary, size: 18),
              const SizedBox(width: 8),
              Text(
                'AI Case Configuration (Pre-Filters)',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  letterSpacing: 0.2,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Active Brain',
                  style: TextStyle(
                    color: Color(0xFFD97706),
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildConfigLabel(theme, 'Target Scheme'),
                    const SizedBox(height: 6),
                    _buildConfigSegment(
                      options: ['MAA Yojana', 'PMJAY'],
                      selected: _sspScheme == 'maa' ? 'MAA Yojana' : 'PMJAY',
                      onChanged: (val) {
                        setState(() {
                          _sspScheme = val == 'MAA Yojana' ? 'maa' : 'pmjay';
                        });
                      },
                      theme: theme,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildConfigLabel(theme, 'Patient Type'),
                    const SizedBox(height: 6),
                    _buildConfigSegment(
                      options: ['Adult', 'Pediatric'],
                      selected: _sspPatientType,
                      onChanged: (val) {
                        setState(() {
                          _sspPatientType = val;
                        });
                      },
                      theme: theme,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConfigLabel(ThemeData theme, String text) {
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.hintColor.withValues(alpha: 0.7),
        fontWeight: FontWeight.w700,
        fontSize: 11,
      ),
    );
  }

  Widget _buildConfigSegment({
    required List<String> options,
    required String selected,
    required ValueChanged<String> onChanged,
    required ThemeData theme,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      height: 36,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: options.map((opt) {
          final isSelected = opt == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(opt),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? (opt == 'MAA Yojana' || opt == 'PMJAY'
                          ? theme.colorScheme.primary
                          : const Color(0xFFF59E0B))
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  opt,
                  style: TextStyle(
                    color: isSelected ? Colors.white : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}


class _NoInternetSmartSearchScreen extends StatelessWidget {
  const _NoInternetSmartSearchScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('No Internet'),
      ),
      body: ResponsiveContent(
        child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.wifi_off_rounded, size: 84, color: Colors.orange.shade700),
              const SizedBox(height: 20),
              Text(
                'No internet connection',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'Smart Search needs internet. Please reconnect and try again.',
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Go Back'),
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



// ── Neural Network Ambient Motion Graphics Backdrop widgets ──

class _NeuralNode {
  double x, y;
  double vx, vy;
  _NeuralNode(this.x, this.y, this.vx, this.vy);
}

class _NeuralNodesBackdrop extends StatefulWidget {
  final Color color;
  const _NeuralNodesBackdrop({required this.color});

  @override
  State<_NeuralNodesBackdrop> createState() => _NeuralNodesBackdropState();
}

class _NeuralNodesBackdropState extends State<_NeuralNodesBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final List<_NeuralNode> _nodes = [];
  final int _numNodes = 14;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();

    final r = math.Random();
    for (int i = 0; i < _numNodes; i++) {
      _nodes.add(_NeuralNode(
        r.nextDouble(),
        r.nextDouble(),
        (r.nextDouble() - 0.5) * 0.006, // slow, organic drift
        (r.nextDouble() - 0.5) * 0.006,
      ));
    }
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
        for (var node in _nodes) {
          node.x = (node.x + node.vx) % 1.0;
          if (node.x < 0) node.x += 1.0;
          node.y = (node.y + node.vy) % 1.0;
          if (node.y < 0) node.y += 1.0;
        }

        return CustomPaint(
          painter: _NeuralPainter(_nodes, widget.color),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

class _NeuralPainter extends CustomPainter {
  final List<_NeuralNode> nodes;
  final Color color;
  _NeuralPainter(this.nodes, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final baseOpacity = color.opacity;
    final paint = Paint()
      ..color = color.withValues(alpha: 0.12 * baseOpacity)
      ..strokeWidth = 0.8;
      
    final dotPaint = Paint()
      ..color = color.withValues(alpha: 0.20 * baseOpacity)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < nodes.length; i++) {
      final n1 = nodes[i];
      final p1 = Offset(n1.x * size.width, n1.y * size.height);
      
      canvas.drawCircle(p1, 2.0, dotPaint);
      
      for (int j = i + 1; j < nodes.length; j++) {
        final n2 = nodes[j];
        final p2 = Offset(n2.x * size.width, n2.y * size.height);
        
        final dx = p1.dx - p2.dx;
        final dy = p1.dy - p2.dy;
        final distSq = dx * dx + dy * dy;
        final maxDist = size.width * 0.35;
        final maxDistSq = maxDist * maxDist;
        
        if (distSq < maxDistSq) {
          final dist = math.sqrt(distSq);
          final opacity = (1.0 - (dist / maxDist)).clamp(0.0, 1.0) * 0.10 * baseOpacity;
          paint.color = color.withValues(alpha: opacity);
          canvas.drawLine(p1, p2, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _ClinicalScenarioCard extends StatefulWidget {
  final String title;
  final String badgeText;
  final String description;
  final String fullQuery;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  const _ClinicalScenarioCard({
    required this.title,
    required this.badgeText,
    required this.description,
    required this.fullQuery,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  @override
  State<_ClinicalScenarioCard> createState() => _ClinicalScenarioCardState();
}

class _ClinicalScenarioCardState extends State<_ClinicalScenarioCard> with SingleTickerProviderStateMixin {
  bool _isHovered = false;
  late AnimationController _hoverController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _hoverController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _hoverController, curve: Curves.easeOutCubic),
    );
    _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _hoverController, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _hoverController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return MouseRegion(
      onEnter: (_) {
        setState(() => _isHovered = true);
        _hoverController.forward();
      },
      onExit: (_) {
        setState(() => _isHovered = false);
        _hoverController.reverse();
      },
      child: AnimatedBuilder(
        animation: _hoverController,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Color.lerp(
                      Colors.black.withOpacity(isDark ? 0.15 : 0.03),
                      widget.accentColor.withOpacity(isDark ? 0.25 : 0.08),
                      _glowAnimation.value
                    )!,
                    blurRadius: 6 + (_glowAnimation.value * 6),
                    spreadRadius: _glowAnimation.value * 0.5,
                    offset: Offset(0, 2 + (_glowAnimation.value * 2)),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8.0, sigmaY: 8.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark 
                          ? Color.lerp(
                              const Color(0xFF1E293B).withOpacity(0.55),
                              const Color(0xFF2E3B52).withOpacity(0.75),
                              _glowAnimation.value
                            )
                          : Color.lerp(
                              Colors.white.withOpacity(0.65),
                              const Color(0xFFF1F5F9).withOpacity(0.85),
                              _glowAnimation.value
                            ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Color.lerp(
                          isDark ? Colors.white.withOpacity(0.08) : Colors.grey.withOpacity(0.15),
                          widget.accentColor.withOpacity(0.5),
                          _glowAnimation.value
                        )!,
                        width: 1 + (_glowAnimation.value * 0.5),
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: widget.onTap,
                        onHighlightChanged: (highlighted) {
                          if (highlighted) {
                            _hoverController.forward();
                          } else if (!_isHovered) {
                            _hoverController.reverse();
                          }
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: widget.accentColor.withOpacity(_isHovered ? 0.22 : 0.12),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: widget.accentColor.withOpacity(_isHovered ? 0.4 : 0.15),
                                        width: 1,
                                      ),
                                    ),
                                    child: Icon(
                                      widget.icon, 
                                      color: widget.accentColor, 
                                      size: 16
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      widget.title,
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                        color: theme.colorScheme.onSurface,
                                        letterSpacing: -0.1,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: widget.accentColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: widget.accentColor.withOpacity(0.2),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Text(
                                      widget.badgeText,
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        color: widget.accentColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Expanded(
                                child: Text(
                                  widget.description,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontSize: 11,
                                    color: theme.colorScheme.onSurface.withOpacity(isDark ? 0.75 : 0.65),
                                    height: 1.4,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 200),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: _isHovered ? widget.accentColor : theme.colorScheme.primary.withOpacity(0.85),
                                    ),
                                    child: const Text('Run Case'),
                                  ),
                                  const SizedBox(width: 4),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    transform: Matrix4.translationValues(_isHovered ? 3.0 : 0.0, 0.0, 0.0),
                                    child: Icon(
                                      Icons.arrow_forward_rounded,
                                      color: _isHovered ? widget.accentColor : theme.colorScheme.primary.withOpacity(0.85),
                                      size: 12,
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
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LaserBorderPainter extends CustomPainter {
  final double progress;
  final bool isLaserActive;
  final Color laserColor;

  _LaserBorderPainter({
    required this.progress,
    required this.isLaserActive,
    required this.laserColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!isLaserActive) return;

    final RRect rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(16),
    );

    final bgPaint = Paint()
      ..color = laserColor.withOpacity(0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawRRect(rrect, bgPaint);

    final path = Path()..addRRect(rrect);
    final PathMetrics pathMetrics = path.computeMetrics();
    final List<PathMetric> metricsList = pathMetrics.toList();
    if (metricsList.isEmpty) return;

    final PathMetric metric = metricsList.first;
    final double pathLength = metric.length;

    final double segmentLength = pathLength * 0.22;
    final double start = progress * pathLength;
    
    Path laserPath;
    if (start + segmentLength <= pathLength) {
      laserPath = metric.extractPath(start, start + segmentLength);
    } else {
      laserPath = metric.extractPath(start, pathLength);
      laserPath.addPath(metric.extractPath(0, (start + segmentLength) % pathLength), Offset.zero);
    }

    final laserPaint = Paint()
      ..color = laserColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final shadowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..color = laserColor.withOpacity(0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    canvas.drawPath(laserPath, shadowPaint);

    canvas.drawPath(laserPath, laserPaint);
  }

  @override
  bool shouldRepaint(covariant _LaserBorderPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isLaserActive != isLaserActive ||
      oldDelegate.laserColor != laserColor;
}

class _CyberFlowPainter extends CustomPainter {
  final double animationValue;
  final bool isSmartMode;
  final Color color;

  _CyberFlowPainter({
    required this.animationValue,
    required this.isSmartMode,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!isSmartMode) return;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final double waveLength = size.width;
    final double waveHeight = size.height * 0.15;
    final double midY = size.height * 0.5;

    final path1 = Path();
    for (double x = 0; x <= size.width; x += 3) {
      final double relativeX = x / waveLength;
      final double y = midY +
          waveHeight *
              math.sin(relativeX * 2 * math.pi + animationValue * 2 * math.pi);
      if (x == 0) {
        path1.moveTo(x, y);
      } else {
        path1.lineTo(x, y);
      }
    }
    paint.color = const Color(0xFF0EA5E9).withOpacity(0.22);
    canvas.drawPath(path1, paint);

    final path2 = Path();
    for (double x = 0; x <= size.width; x += 3) {
      final double relativeX = x / waveLength;
      final double y = midY +
          waveHeight *
              0.8 *
              math.cos(relativeX * 2 * math.pi - animationValue * 2 * math.pi);
      if (x == 0) {
        path2.moveTo(x, y);
      } else {
        path2.lineTo(x, y);
      }
    }
    paint.color = Colors.white.withOpacity(0.15);
    canvas.drawPath(path2, paint);
  }

  @override
  bool shouldRepaint(covariant _CyberFlowPainter oldDelegate) =>
      oldDelegate.animationValue != animationValue ||
      oldDelegate.isSmartMode != isSmartMode;
}
