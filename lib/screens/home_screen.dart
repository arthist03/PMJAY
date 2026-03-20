import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:provider/provider.dart';
import '../features/ocr/providers/ocr_provider.dart';
import '../features/ocr/screens/ocr_home_screen.dart';
import '../features/ocr/widgets/ocr_error_boundary.dart';
import '../utils/page_transitions.dart';
import 'dart:async';
import '../services/data_service.dart';
import '../models/medical_package.dart';
import '../utils/animations.dart';
import 'detail_screen.dart';
import '../providers/theme_provider.dart';
import '../services/auth_service.dart';
import 'settings_screen.dart';
import 'admin/admin_dashboard.dart';
import '../widgets/department_category_list.dart'; 
import '../services/feedback_service.dart';
import '../services/update_service.dart';
import '../screens/coming_soon_screen.dart';
import '../widgets/mp_animated_icon.dart';
import '../widgets/feature_tour_dialog.dart';
import 'cart_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  AnimationController? _pulseController;
  Animation<double>? _pulseAnimation;
  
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

  @override
  void initState() {
    super.initState();
    // Force-init the animation
    pulseAnim;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final ds = context.read<DataService>();
      final auth = context.read<AuthService>();
      final feedbackService = FeedbackService();

      // Check for updates first
      final updateInfo = await UpdateService.checkForUpdate();
      if (updateInfo != null && mounted) {
        setState(() => _updateInfo = updateInfo);
        _showUpdateDialog(updateInfo);
      }

      if (ds.totalRows == 0) {
        ds.loadDataset('packages');
      }
      
      // Notify app launch to increment count
      await auth.notifyAppLaunch();
      
      
      // Auto-filter by department removed as per request
      
      
      // Check for daily feedback trigger
      if (mounted) {
        feedbackService.checkAndShowFeedback(context);
      }

      // Show feature tour for new Cart/Checklist feature
      if (mounted) {
        FeatureTourDialog.showIfNeeded(context);
      }
    });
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
                Text(updateInfo['releaseNotes']),
              ],
            ),
          ),
          actions: [
            if (!forceUpdate)
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Later'),
              ),
            ElevatedButton(
              onPressed: () {
                 if (!forceUpdate) Navigator.pop(ctx);
                 UpdateService.launchUpdateUrl(updateInfo['apkUrl']);
              },
              child: const Text('Update Now'),
            ),
          ],
        ),
      ),
    );
  }

  Timer? _debounce;
  Map<String, dynamic>? _updateInfo; // Store update info for banner

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _debounce?.cancel();
    _pulseController?.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query, DataService ds) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      await ds.setSearch(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Consumer<DataService>(
        builder: (context, dataService, child) {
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
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSearchBarRow(context, dataService, theme),
                        const SizedBox(height: 24),
                        _buildDatasetTabs(context, dataService, theme),
                        const SizedBox(height: 24),
                        // DepartmentCategoryList removed as per request
                        _buildStatsSummary(context, dataService, theme),
                        const SizedBox(height: 24),
                        _buildFilterSection(context, dataService, theme),
                        _buildActiveFilters(context, dataService, theme),
                      ],
                    ),
                  ),
                ),
                if (dataService.isLoading)
                  SliverFillRemaining(
                    child: Center(
                      child: CircularProgressIndicator(color: theme.colorScheme.primary),
                    ),
                  )
                else if (dataService.filteredData.isEmpty)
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
                              color: theme.colorScheme.onBackground.withOpacity(0.6),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text('Try a different search or check spelling', style: TextStyle(color: theme.colorScheme.onBackground.withOpacity(0.5))),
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
                            color: theme.colorScheme.primaryContainer.withOpacity(0.3),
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
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final pkg = dataService.currentPageData[index];
                          // Simple fade in for performance
                          if (index < 6) {
                             return FadeInUp(
                               duration: const Duration(milliseconds: 400),
                               delay: Duration(milliseconds: index * 50),
                               child: _buildCleanPackageCard(context, pkg, theme, isDark),
                             );
                          }
                          return _buildCleanPackageCard(context, pkg, theme, isDark);
                        },
                        childCount: dataService.currentPageData.length,
                      ),
                    ),
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: Consumer<DataService>(
        builder: (context, dataService, _) => _buildPaginationBar(context, dataService, theme),
      ),
    );
  }

  Widget _buildModernAppBar(BuildContext context, ThemeData theme, bool isDark) {
    return SliverAppBar(
      backgroundColor: theme.scaffoldBackgroundColor,
      elevation: 0,
      pinned: true,
      expandedHeight: 80, // Reduced height for cleaner look
      titleSpacing: 20,
      title: FadeInDown(
        duration: const Duration(milliseconds: 800),
        child: Row(
          children: [
            // 1. App Icon
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/icon/icon.png',
                  height: 32,
                  width: 32,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 12),
            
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
                      fontSize: 20, 
                      color: theme.colorScheme.onBackground,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Text(
                    'Smarter way to choose your healthcare packages',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11, 
                      color: theme.colorScheme.onBackground.withOpacity(0.5), 
                      fontWeight: FontWeight.w500
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(width: 12),


          ],
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 20),
          child: FadeInDown(
             duration: const Duration(milliseconds: 800),
             delay: const Duration(milliseconds: 100),
             child: Row(
               children: [
                 Consumer<AuthService>(
                   builder: (context, auth, _) {
                      return PopupMenuButton<String>(
                        tooltip: 'Features',
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.onBackground.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: theme.colorScheme.onBackground.withOpacity(0.15),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              MPAnimatedIcon(color: theme.colorScheme.onBackground, size: 22),
                              const SizedBox(width: 4),
                              Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: theme.colorScheme.onBackground.withOpacity(0.6)),
                            ],
                          ),
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        offset: const Offset(0, 50),
                       onSelected: (value) {
                         if (value == 'cart') {
                           Navigator.push(context, SlideUpRoute(page: const CartScreen()));
                         } else if (value == 'ocr') {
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
                     );
                   }
                 ),
               ],
             ),
           ),
         ),
      ],
    );
  }

  Widget _buildSearchBarRow(BuildContext context, DataService dataService, ThemeData theme) {
    return FadeIn(
      duration: const Duration(milliseconds: 800),
      delay: const Duration(milliseconds: 200),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPackageListDropdown(context, dataService, theme),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: theme.cardTheme.color,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: theme.shadowColor.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => _onSearchChanged(val, dataService),
              style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 16),
              decoration: InputDecoration(
                hintText: 'Search packages, codes...',
                hintStyle: TextStyle(color: theme.hintColor.withOpacity(0.5)),
                prefixIcon: Icon(Icons.search, color: theme.colorScheme.primary),
                suffixIcon: dataService.currentSearchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          dataService.setSearch('');
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPackageListDropdown(BuildContext context, DataService dataService, ThemeData theme) {
    final activeListFilters = dataService.activeFilters['packageList'];
    final hasSelection = activeListFilters != null && activeListFilters.isNotEmpty;
    // For single selection, we can just grab the first one if it exists
    final rawSelection = hasSelection ? activeListFilters.first : 'Select Package';
    final uiSelection = rawSelection == 'Standard' ? 'MAA YOJANA Standard' : (rawSelection == 'Robotic' ? 'MAA YOJANA Robotic' : rawSelection);

    return AnimatedBuilder(
      animation: pulseAnim,
      builder: (context, child) {
        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: hasSelection ? Colors.transparent : theme.cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: hasSelection
                  ? Colors.transparent
                  : theme.colorScheme.primary.withOpacity(pulseAnim.value),
              width: hasSelection ? 1 : 2,
            ),
            boxShadow: hasSelection ? [] : [
              BoxShadow(
                color: theme.colorScheme.primary.withOpacity(0.15 * pulseAnim.value),
                blurRadius: 12,
                spreadRadius: 2,
              ),
            ],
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
        onSelected: (String value) {
          // If the user selects the same option, toggle it off (which reverts to 'Select Package' meaning all)
          if (hasSelection && activeListFilters.contains(value)) {
             dataService.toggleFilter('packageList', value);
             return;
          }

          // Otherwise, clear any existing selection and set the new one
          if (hasSelection) {
            final toRemove = activeListFilters.toList();
            for (var old in toRemove) {
               dataService.toggleFilter('packageList', old);
            }
          }
          dataService.toggleFilter('packageList', value);
        },
        itemBuilder: (context) {
           final lists = ['Standard', 'Robotic'];
           return lists.map((list) {
              final isSelected = list == rawSelection;
              final displayList = list == 'Standard' ? 'MAA YOJANA Standard' : 'MAA YOJANA Robotic';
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
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: hasSelection ? 8 : 16),
          child: Row(
            mainAxisAlignment: hasSelection ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween,
            children: [
              if (!hasSelection) ...[
                Text(
                  uiSelection,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down,
                  color: theme.disabledColor,
                  size: 20,
                ),
              ] else ...[
                Text(
                  uiSelection,
                  style: TextStyle(
                    color: theme.colorScheme.onBackground,
                    fontWeight: FontWeight.w900,
                    fontSize: 26,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_drop_down_circle_outlined,
                  color: theme.colorScheme.primary,
                  size: 24,
                ),
              ],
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
            border: Border.all(color: isSelected ? primary : theme.dividerColor.withOpacity(0.5)),
            boxShadow: isSelected ? [
              BoxShadow(color: primary.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 2))
            ] : [],
          ),
          child: Icon(
            icon,
            color: isSelected ? Colors.white : theme.colorScheme.onBackground.withOpacity(0.6),
            size: 20,
          ),
        ),
      ),
    );
  }


  Widget _buildUpdateBanner(ThemeData theme) {
    return FadeInDown(
      duration: const Duration(milliseconds: 600),
      child: Container(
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
              color: Colors.orange.withOpacity(0.1),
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
                color: Colors.orange.withOpacity(0.2),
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
      ),
    );
  }

  Widget _buildStatsSummary(BuildContext context, DataService dataService, ThemeData theme) {
    if (dataService.isLoading) return const SizedBox.shrink();

    return FadeInUp(
      duration: const Duration(milliseconds: 600),
      delay: const Duration(milliseconds: 200),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildStat('Total', dataService.filteredRows, theme),
            Container(width: 1, height: 40, color: theme.dividerColor),
            _buildStat('Specialities', dataService.displayedSpecialityCount, theme),
            Container(width: 1, height: 40, color: theme.dividerColor),
            _buildStat('Categories', dataService.displayedCategoryCount, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String label, int value, ThemeData theme) {
    return Column(
      children: [
        TweenAnimationBuilder<int>(
          key: ValueKey(value), // Ensure animation runs when value changes
          tween: IntTween(begin: 0, end: value),
          duration: const Duration(milliseconds: 1500),
          curve: Curves.easeOutExpo,
          builder: (context, val, child) {
            return Text(
              '$val',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.primary,
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: theme.disabledColor,
            letterSpacing: 0.5,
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
                 selectedColor: theme.colorScheme.primary.withOpacity(0.1),
                 labelStyle: TextStyle(
                   color: isActive ? theme.colorScheme.primary : theme.colorScheme.onSurface,
                   fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                   fontSize: 13,
                 ),
                 checkmarkColor: theme.colorScheme.primary,
                 side: BorderSide(
                   color: isActive ? theme.colorScheme.primary : theme.dividerColor.withOpacity(0.5)
                 ),
                 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                 padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
               ),
             );
          }).toList(),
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
    final color = isDestructive ? Colors.red : theme.colorScheme.onBackground;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isDestructive ? Colors.red.withOpacity(0.3) : theme.dividerColor),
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

  Widget _buildCleanPackageCard(BuildContext context, MedicalPackage pkg, ThemeData theme, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark ? [] : [
          BoxShadow(
            color: Colors.grey.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          )
        ],
        border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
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
                      '₹${pkg.rate}',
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
                    final nameParts = pkg.packageName.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                    if (nameParts.isEmpty) return const SizedBox.shrink();
                    
                    final title = nameParts.first;
                    
                    // Check if the last item is a bracketed property like "[REGULAR PROCEDURE]"
                    String? footerText;
                    if (nameParts.length > 1 && nameParts.last.startsWith('[') && nameParts.last.endsWith(']')) {
                       footerText = nameParts.removeLast();
                    }
                    
                    // Prepend bullets to the remaining description items
                    final desc = nameParts.length > 1 
                      ? nameParts.sublist(1).map((e) => '• $e').join('\n') 
                      : '';

                    // Extra info rows from structured fields (always show)
                    final infoRows = <String>[];
                    if (pkg.packageList == 'Robotic') {
                      // For robotic packages: show speciality name as info row
                      final label = pkg.specialityName.isNotEmpty ? pkg.specialityName : pkg.speciality;
                      if (label.isNotEmpty) infoRows.add('🧬 $label');
                      // Procedure Type shown as footer (like [REGULAR PROCEDURE] in standard)
                      if (footerText == null && pkg.packageStratification.isNotEmpty) {
                        footerText = '[${pkg.packageStratification.toUpperCase()}]';
                      }
                    } else {
                      // For standard packages: show category if not generic
                      if (pkg.packageCategory.isNotEmpty && pkg.packageCategory.toUpperCase() != 'PACKAGE') {
                        infoRows.add('📦 ${pkg.packageCategory}');
                      }
                      if (pkg.packageStratification.isNotEmpty &&
                          pkg.packageStratification.toUpperCase() != 'NO STRATIFICATION' &&
                          pkg.packageStratification.toUpperCase() != 'REGULAR PKG') {
                        infoRows.add('📊 ${pkg.packageStratification}');
                      }
                    }
                      
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700, 
                            height: 1.3,
                            fontSize: 18,
                          ),
                        ),
                        if (desc.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            desc,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w400,
                              height: 1.4,
                              fontSize: 16,
                              color: theme.colorScheme.onBackground.withOpacity(0.8),
                            ),
                          ),
                        ],
                        if (infoRows.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          ...infoRows.map((row) => Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text(
                              row,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 13,
                                color: theme.colorScheme.onBackground.withOpacity(0.6),
                              ),
                            ),
                          )).toList(),
                        ],
                        if (footerText != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            footerText,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.primary,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ]
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Divider(height: 1, color: theme.dividerColor.withOpacity(0.5)),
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
                                color: Colors.red.withOpacity(0.1),
                                border: Border.all(color: Colors.red.withOpacity(0.3)),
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
                    if (pkg.implant.isNotEmpty && pkg.implant != 'No') ...[
                      const SizedBox(width: 8),
                       _buildMiniBadge('Implant', Colors.purple, theme),
                    ]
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
        color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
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
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  Widget _buildPaginationBar(BuildContext context, DataService dataService, ThemeData theme) {
    return Container(
       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
       decoration: BoxDecoration(
         color: theme.scaffoldBackgroundColor,
         border: Border(top: BorderSide(color: theme.dividerColor)),
       ),
       child: Row(
         mainAxisAlignment: MainAxisAlignment.spaceBetween,
         children: [
           // Page Info Text - Flexible to avoid pushing other widgets
           Flexible(
             child: Text(
               dataService.pageInfo,
               style: TextStyle(fontSize: 12, color: theme.disabledColor, fontWeight: FontWeight.w500),
               overflow: TextOverflow.ellipsis,
             ),
           ),
           // Controls Row
           Row(
             mainAxisSize: MainAxisSize.min,
             children: [
               IconButton(
                 icon: const Icon(Icons.first_page),
                 tooltip: 'First Page',
                 onPressed: dataService.currentPage > 1 
                   ? () => dataService.setPage(1) 
                   : null,
                 splashRadius: 20,
                 padding: EdgeInsets.zero,
                 constraints: const BoxConstraints(),
               ),
               const SizedBox(width: 12),
               IconButton(
                 icon: const Icon(Icons.chevron_left),
                 onPressed: dataService.currentPage > 1 
                   ? () => dataService.setPage(dataService.currentPage - 1) 
                   : null,
                 splashRadius: 20,
                 padding: EdgeInsets.zero,
                 constraints: const BoxConstraints(),
               ),
               const SizedBox(width: 8),
               Container(
                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                 decoration: BoxDecoration(
                   color: theme.cardTheme.color,
                   borderRadius: BorderRadius.circular(8),
                   border: Border.all(color: theme.dividerColor),
                 ),
                 child: Text(
                   '${dataService.currentPage}/${dataService.totalPages}',
                   style: TextStyle(color: theme.colorScheme.onBackground, fontWeight: FontWeight.bold, fontSize: 13),
                 ),
               ),
               const SizedBox(width: 8),
               IconButton(
                 icon: const Icon(Icons.chevron_right),
                 onPressed: dataService.currentPage < dataService.totalPages
                   ? () => dataService.setPage(dataService.currentPage + 1)
                   : null,
                 splashRadius: 20,
                 padding: EdgeInsets.zero,
                 constraints: const BoxConstraints(),
               ),
               const SizedBox(width: 12),
               IconButton(
                 icon: const Icon(Icons.last_page),
                 tooltip: 'Last Page',
                 onPressed: dataService.currentPage < dataService.totalPages
                   ? () => dataService.setPage(dataService.totalPages)
                   : null,
                 splashRadius: 20,
                 padding: EdgeInsets.zero,
                 constraints: const BoxConstraints(),
               ),
             ],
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
              Text('Sort Packages By', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: theme.colorScheme.onBackground)),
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
                  title: Text(sort, style: TextStyle(color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onBackground, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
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
                          Text('Filter by $label', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: theme.colorScheme.onBackground)),
                          IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close, color: theme.disabledColor)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        controller: scrollController,
                        itemCount: uniqueValues.length,
                        separatorBuilder: (_, __) => Divider(height: 1, color: theme.dividerColor.withOpacity(0.5)),
                        itemBuilder: (context, index) {
                           final val = uniqueValues[index];
                           final isSelected = dataService.activeFilters[field]?.contains(val) ?? false;
                           return CheckboxListTile(
                             title: Text(val, style: TextStyle(color: theme.colorScheme.onBackground, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal)),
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
}
