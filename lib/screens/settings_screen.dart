import '../utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/auth_service.dart';
import '../services/data_service.dart';
import 'auth/login_screen.dart';
import '../utils/page_transitions.dart';
import 'edit_profile_screen.dart';
import '../widgets/custom_snackbar.dart';
import '../services/update_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../providers/theme_provider.dart';
import '../services/ai_usage_tracker_service.dart';
import '../services/smart_search_service.dart';
import '../services/funnel_analytics_service.dart';
import '../services/streak_service.dart';
import '../services/subscription_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _usageRangeDays = 1;
  bool _tracked = false;
  final Future<bool> _aiAccessFuture = AiUsageTrackerService.checkAiAccess();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_tracked) {
      _tracked = true;
      FunnelAnalyticsService.trackScreenView('settings');
    }
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Settings', style: TextStyle(color: theme.appBarTheme.foregroundColor, fontWeight: FontWeight.bold)),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        iconTheme: theme.appBarTheme.iconTheme,
      ),
      body: Consumer<AuthService>(
        builder: (context, auth, _) {
          return ResponsiveContent(
            child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 1. Profile Card
              _buildProfileCard(context, auth, theme, isDark),
              const SizedBox(height: 16),

              // 1b. Subscription Status Card
              _buildSubscriptionCard(context, auth, theme, isDark),
              const SizedBox(height: 24),

              // 2. AI Usage & Rewards
              _buildSectionHeader('AI Usage & Rewards', theme),
              _buildListTile(
                context,
                icon: Icons.workspace_premium_rounded,
                title: 'AI Usage & Daily Streak',
                subtitle: 'Track your AI limits and bonus tokens',
                theme: theme,
                onTap: () => _showAiUsageBottomSheet(context, auth, theme, isDark),
              ),
              const SizedBox(height: 24),

              // 3. Data Management
              // 3. Feedback Note
              _buildSectionHeader('Packages', theme),
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? theme.primaryColor.withValues(alpha: 0.1) : Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isDark ? theme.primaryColor.withValues(alpha: 0.3) : Colors.blue.shade100),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                     Row(
                       children: [
                         Icon(Icons.info_outline, color: isDark ? theme.primaryColor : Colors.blue.shade700, size: 20),
                         const SizedBox(width: 8),
                         Text('More Packages Coming Soon', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? theme.primaryColor : Colors.blue.shade900)),
                       ],
                     ),
                     const SizedBox(height: 8),
                     Text(
                       'Please be patient, we will soon upload more packages. Whatever packages you need you can give us in feedback, your feedback will help us to improve your experience.',
                       style: TextStyle(fontSize: 13, height: 1.4, color: isDark ? theme.textTheme.bodyMedium?.color : Colors.blue.shade800),
                     ),
                  ],
                ),
              ),
              const Divider(height: 32),
              


              // 4. Preferences & Account
              _buildSectionHeader('Preferences', theme),
              Consumer<ThemeProvider>(
                builder: (context, themeProvider, _) {
                  String displayMode = 'System Default';
                  if (themeProvider.themeMode == ThemeMode.light) displayMode = 'Light Mode';
                  if (themeProvider.themeMode == ThemeMode.dark) displayMode = 'Dark Mode';
                  
                  return _buildListTile(
                    context,
                    icon: Icons.brightness_medium_outlined,
                    title: 'App Theme',
                    subtitle: displayMode,
                    theme: theme,
                    onTap: () => _showThemeSelectionDialog(context, themeProvider),
                  );
                },
              ),
              const Divider(height: 32),

              _buildSectionHeader('Account', theme),
              _buildListTile(
                context,
                icon: Icons.lock_outline,
                title: 'Change Password',
                subtitle: 'Update your login password',
                theme: theme,
                onTap: () => _showChangePasswordDialog(context, auth),
              ),
              _buildListTile(
                context,
                icon: Icons.edit_outlined,
                title: 'Edit Profile',
                subtitle: 'Update name, role, etc.',
                theme: theme,
                onTap: () {
                   Navigator.push(context, SlideUpRoute(page: const EditProfileScreen()));
                },
              ),
              const Divider(height: 32),

              // 5. About
              _buildSectionHeader('About', theme),
                FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (context, snapshot) {
                    final version = snapshot.data?.version ?? '...';
                    return _buildListTile(
                      context,
                      icon: Icons.info_outline,
                      title: 'App Version',
                      subtitle: 'MediPackages v$version (Tap to check)',
                      theme: theme,
                      onTap: () async {
                        CustomSnackBar.show(context, 'Checking for updates...', isError: false);
                        try {
                          final info = await UpdateService.checkForUpdate();
                          if (context.mounted) {
                            if (info != null) {
                              showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Update Available'),
                                  content: Text('Version ${info['latestVersion']} is available.\n\n${info['releaseNotes']}'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                                    ElevatedButton(
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        UpdateService.launchUpdateUrl(info['apkUrl']);
                                      },
                                      child: const Text('Update'),
                                    ),
                                  ],
                                ),
                              );
                            } else {
                              CustomSnackBar.show(context, 'App is up to date', isError: false);
                            }
                          }
                        } catch (e) {
                          if (context.mounted) {
                            CustomSnackBar.show(context, 'Update check failed: $e', isError: true);
                          }
                        }
                      },
                    );
                  }
                ),
               _buildListTile(
                context,
                icon: Icons.gavel_outlined,
                title: 'Disclaimer & Security Info',
                subtitle: 'Read our terms and privacy details',
                theme: theme,
                onTap: () => _showDisclaimerAndSecurityDialog(context),
              ),
              _buildListTile(
                 context,
                 icon: Icons.explore_outlined,
                 title: 'About Developers',
                 subtitle: 'Discover the creators',
                 theme: theme,
                 onTap: () async {
                   final url = Uri.parse('https://medipackages.app/about');
                   if (await canLaunchUrl(url)) {
                     await launchUrl(url);
                   } else {
                     if (context.mounted) {
                       CustomSnackBar.show(context, 'Could not open link', isError: true);
                     }
                   }
                 },
              ),
              _buildListTile(
                 context,
                 icon: Icons.no_accounts_outlined,
                 title: 'Deactivate Account',
                 subtitle: 'Temporarily disable your account',
                 theme: theme,
                 onTap: () => _showDeactivationDialog(context, auth),
              ),
              _buildListTile(
                 context,
                 icon: Icons.delete_forever,
                 title: 'Delete Account',
                 subtitle: 'Permanently delete your account & data',
                 theme: theme,
                 onTap: () => _showDeleteAccountDialog(context, auth),
              ),
              // 6. Sign Out
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark ? [Colors.red.shade900.withValues(alpha: 0.3), Colors.red.shade800.withValues(alpha: 0.1)] : [const Color(0xFFFEF2F2), const Color(0xFFFEE2E2)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _showLogoutDialog(context, auth),
                    borderRadius: BorderRadius.circular(16),
                    splashColor: Colors.red.withValues(alpha: 0.1),
                    highlightColor: Colors.red.withValues(alpha: 0.05),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.logout_rounded, color: isDark ? Colors.red.shade300 : Colors.red.shade700, size: 22),
                          const SizedBox(width: 8),
                          Text('Secure Sign Out', style: TextStyle(color: isDark ? Colors.red.shade300 : Colors.red.shade700, fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.3)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 48),
            ],
          ),
          );
        },
      ),
    );
  }

  Widget _buildSubscriptionCard(BuildContext context, AuthService auth, ThemeData theme, bool isDark) {
    final sub = auth.subscriptionStatus;
    final isPro = sub.isPro;
    final planName = sub.planDisplayName;

    if (isPro) {
      // ── Active Pro Card ──
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [const Color(0xFF4F46E5).withValues(alpha: 0.2), const Color(0xFF7C3AED).withValues(alpha: 0.15)]
                : [const Color(0xFFEEF2FF), const Color(0xFFF3E8FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF6366F1).withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.workspace_premium_rounded, color: Color(0xFF6366F1), size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pro Subscription', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: isDark ? Colors.white54 : const Color(0xFF94A3B8), letterSpacing: 0.5)),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            width: 8, height: 8,
                            decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                          Text('Active', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFF10B981))),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)]),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(planName.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.5)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _buildSubDetailItem('Daily AI Quota', '${NumberFormat('#,###').format(sub.dailyTokenLimit)} tokens', isDark)),
                const SizedBox(width: 12),
                Expanded(child: _buildSubDetailItem(sub.isTrialing ? 'Trial Ends' : 'Renews On', sub.endDate != null ? DateFormat('dd MMM yyyy').format(sub.endDate!) : 'Active', isDark)),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () async {
                  final url = Uri.parse('https://medipackages.app/subscribe');
                  if (await canLaunchUrl(url)) await launchUrl(url, mode: LaunchMode.externalApplication);
                },
                style: TextButton.styleFrom(
                  backgroundColor: isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFF1F5F9),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                child: Text('Manage Subscription', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isDark ? Colors.white60 : const Color(0xFF64748B))),
              ),
            ),
          ],
        ),
      );
    }

    // ── Free User — Step-by-Step Activation Guide ──
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF1A1D2E), const Color(0xFF1E2235)]
              : [Colors.white, const Color(0xFFF8F9FF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFE2E8F0)),
        boxShadow: isDark ? [] : [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [const Color(0xFF6366F1).withValues(alpha: 0.15), const Color(0xFF8B5CF6).withValues(alpha: 0.15)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.rocket_launch_rounded, color: Color(0xFF6366F1), size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Unlock Pro Features',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: theme.textTheme.titleMedium?.color),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'AI Search • Unlimited Access • Priority Support',
                      style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : const Color(0xFF94A3B8), fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // ── Step-by-Step Guide ──
          _buildActivationStep(
            stepNumber: '1',
            title: 'Visit medipackages.app',
            subtitle: 'Open our website in any browser',
            icon: Icons.language_rounded,
            color: const Color(0xFF3B82F6),
            isDark: isDark,
          ),
          _buildStepConnector(isDark),
          _buildActivationStep(
            stepNumber: '2',
            title: 'Choose your plan',
            subtitle: 'Pick a plan that works for you',
            icon: Icons.card_membership_rounded,
            color: const Color(0xFF8B5CF6),
            isDark: isDark,
          ),
          _buildStepConnector(isDark),
          _buildActivationStep(
            stepNumber: '3',
            title: 'Login with same account',
            subtitle: 'Use the same email here — Pro activates instantly!',
            icon: Icons.check_circle_rounded,
            color: const Color(0xFF10B981),
            isDark: isDark,
          ),

          const SizedBox(height: 20),

          // Current Status Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: isDark ? Colors.white38 : const Color(0xFF94A3B8)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Current plan: Free  •  AI Quota: ${NumberFormat('#,###').format(sub.dailyTokenLimit)} tokens/day',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isDark ? Colors.white54 : const Color(0xFF64748B)),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // CTA Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () async {
                final url = Uri.parse('https://medipackages.app/subscribe');
                if (await canLaunchUrl(url)) {
                  await launchUrl(url, mode: LaunchMode.externalApplication);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.open_in_new_rounded, size: 18),
                  SizedBox(width: 8),
                  Text('Go to medipackages.app', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 0.2)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivationStep({
    required String stepNumber,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return Row(
      children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              stepNumber,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: isDark ? Colors.white : const Color(0xFF0F172A)),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : const Color(0xFF94A3B8), fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
        Icon(icon, size: 20, color: color.withValues(alpha: 0.6)),
      ],
    );
  }

  Widget _buildStepConnector(bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 17, top: 2, bottom: 2),
      child: Container(
        width: 2, height: 20,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              isDark ? Colors.white12 : const Color(0xFFE2E8F0),
              isDark ? Colors.white24 : const Color(0xFFCBD5E1),
            ],
          ),
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }

  Widget _buildSubDetailItem(String label, String value, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  void _showAiUsageBottomSheet(BuildContext context, AuthService auth, ThemeData theme, bool isDark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (_, scrollController) => Container(
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _buildAiUsageContent(ctx, auth, theme, isDark),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStreakCard(ThemeData theme, bool isDark, StreakStatus streak) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark 
            ? [const Color(0xFF4F46E5).withValues(alpha: 0.2), const Color(0xFF7C3AED).withValues(alpha: 0.2)]
            : [const Color(0xFFEEF2FF), const Color(0xFFF3E8FF)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF4F46E5).withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
             children: [
               Icon(Icons.local_fire_department_rounded, color: isDark ? Colors.orange.shade400 : Colors.orange.shade700),
               const SizedBox(width: 8),
               Expanded(
                 child: Text('Daily Streak Rewards', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: theme.textTheme.titleMedium?.color)),
               ),
               if (streak.bonusTokens > 0)
                 Container(
                   padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                   decoration: BoxDecoration(
                     color: isDark ? Colors.orange.withValues(alpha: 0.2) : Colors.amber.shade100,
                     borderRadius: BorderRadius.circular(12),
                   ),
                   child: Text('+${streak.bonusTokens} Bonus', style: TextStyle(color: isDark ? Colors.orange.shade300 : Colors.amber.shade900, fontWeight: FontWeight.bold, fontSize: 12)),
                 )
             ],
          ),
          const SizedBox(height: 12),
          Text(
            streak.canClaimMore 
                ? 'Open the app ${streak.streakRequired} days in a row to earn +${streak.bonusPerStreak} bonus AI tokens!'
                : 'Max claims reached for this week (${streak.maxWeeklyBonus} tokens).',
            style: TextStyle(fontSize: 13, color: theme.textTheme.bodyMedium?.color),
          ),
          const SizedBox(height: 16),
          Row(
             mainAxisAlignment: MainAxisAlignment.spaceBetween,
             children: List.generate(7, (index) {
                // Determine day name using current week
                final baseDate = DateTime.parse(StreakService.currentWeekStart());
                final dayDate = baseDate.add(Duration(days: index));
                final dayName = DateFormat('E').format(dayDate)[0]; // S, M, T, W...
                final dayKey = StreakService.todayKey(dayDate);
                
                final isPassed = dayDate.isBefore(DateTime.parse(StreakService.todayKey()));
                final isToday = dayKey == StreakService.todayKey();
                final isActive = streak.activeDaysThisWeek.contains(dayKey);
                
                Color bgColor;
                Color textColor;
                if (isActive) {
                  bgColor = const Color(0xFF10B981);
                  textColor = Colors.white;
                } else if (isToday) {
                  bgColor = isDark ? Colors.white12 : Colors.black12;
                  textColor = theme.textTheme.bodyMedium?.color ?? Colors.black;
                } else {
                  bgColor = Colors.transparent;
                  textColor = isDark ? Colors.white38 : Colors.black38;
                }
                
                return Column(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: bgColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: isActive ? Colors.transparent : (isDark ? Colors.white24 : Colors.black12)),
                      ),
                      child: Center(
                        child: isActive 
                            ? const Icon(Icons.check, color: Colors.white, size: 18)
                            : Text(dayName, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ),
                  ],
                );
             }),
          ),
          const SizedBox(height: 16),
          if (streak.bonusTokens > 0)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark ? Colors.amber.withValues(alpha: 0.1) : Colors.amber.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: isDark ? Colors.amber.withValues(alpha: 0.3) : Colors.amber.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: isDark ? Colors.amber.shade300 : Colors.amber.shade800),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Bonus tokens will be used only after your daily base limit is exhausted. Resets on Sunday 12:00 AM IST.',
                      style: TextStyle(fontSize: 11, color: isDark ? Colors.amber.shade100 : Colors.amber.shade900),
                    ),
                  ),
                ],
              ),
            ),
        ]
      )
    );
  }

  Widget _buildAiUsageContent(BuildContext context, AuthService auth, ThemeData theme, bool isDark) {
    final user = auth.currentUser;
    if (user == null) {
      return const SizedBox.shrink();
    }

    // Check AI access first
    return FutureBuilder<bool>(
      future: _aiAccessFuture,
      builder: (context, accessSnapshot) {
        if (accessSnapshot.connectionState == ConnectionState.waiting) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.cardTheme.color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFE2E8F0),
              ),
            ),
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        final hasAccess = accessSnapshot.data ?? true;
        if (!hasAccess) {
          return _buildNoAiAccessCard(context, auth, theme, isDark);
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
          builder: (context, snapshot) {
            final data = snapshot.data?.data() ?? const <String, dynamic>{};
            final usage = _extractUsage(data, _usageRangeDays);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StreamBuilder<StreakStatus>(
                  stream: StreakService.watchStreakStatus(),
                  builder: (context, streakSnapshot) {
                    if (streakSnapshot.hasData) {
                      return _buildStreakCard(theme, isDark, streakSnapshot.data!);
                    }
                    return const SizedBox.shrink();
                  },
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.cardTheme.color,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFE2E8F0),
                    ),
                    boxShadow: isDark
                        ? []
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.insights_rounded, color: theme.colorScheme.primary, size: 18),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Your AI Usage',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: theme.textTheme.titleMedium?.color,
                        ),
                      ),
                    ],
                  ),
                  if (usage.todayRequests >= usage.todayLimit) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF7F1D1D).withValues(alpha: 0.3) : const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.lock_clock_rounded, color: Colors.red, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ALL LIMIT UTILIZED',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B),
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Please wait until 12:00 AM IST for reset.',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: (isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B)).withValues(alpha: 0.8),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: const [
                                      Text(
                                        'Time Remaining: ',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.red,
                                          fontFamily: 'monospace',
                                        ),
                                      ),
                                      _MidnightCountdownText(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (usage.showThresholdWarning) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF4B3A11).withValues(alpha: 0.35) : const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.55)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B), size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'You have already used ${usage.todayRequests}/${usage.todayLimit} tokens today.',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark ? const Color(0xFFFDE68A) : const Color(0xFF7C2D12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _buildTodayUsageRing(theme, usage),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Daily limit: ${usage.todayLimit} tokens\nUsed today: ${usage.todayRequests}  •  Remaining: ${usage.todayRemaining}',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.45,
                            color: theme.textTheme.bodySmall?.color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildUsageMetricsGrid(theme, usage),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _usageRangeDays == 1
                              ? 'Time vs AI Tokens (Today)'
                              : 'Time vs Usage (Last $_usageRangeDays Days)',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                      ),
                      _buildRangeSwitch(theme),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _UsageLineChart(
                    points: usage.dailyPoints,
                    isTodayMode: _usageRangeDays == 1,
                    isDark: isDark,
                    primaryColor: theme.colorScheme.primary,
                    textColor: theme.textTheme.bodySmall?.color ?? (isDark ? Colors.white70 : Colors.black54),
                    gridColor: isDark ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFE2E8F0),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'AI usage limits reset automatically every day at 12:00 AM IST.',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.textTheme.bodySmall?.color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildNoAiAccessCard(BuildContext context, AuthService auth, ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFE2E8F0),
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.lock_rounded, color: Colors.amber.shade600, size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                'AI Access Required',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: theme.textTheme.titleMedium?.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.amber.withValues(alpha: 0.1)
                  : Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.amber.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Smart Search and OCR Scanner are premium AI features.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : Colors.amber.shade900,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'To activate AI on your account, please contact the MediPackages Team.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: (isDark ? Colors.white70 : Colors.amber.shade900).withValues(alpha: 0.8),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => _launchAiAccessEmailRequest(context, auth),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF4F46E5),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.mail_outline_rounded, size: 18),
                  const SizedBox(width: 8),
                  const Text(
                    'Send Mail to MediPackages',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _launchAiAccessEmailRequest(BuildContext ctx, AuthService auth) async {
    final name = auth.userName ?? 'Unknown User';
    final email = auth.currentUser?.email ?? 'Unknown Email';
    final hospital = auth.userMedicalCollege ?? 'Unknown Hospital';
    final position = auth.userPosition ?? 'Unknown Position';

    final subject = Uri.encodeComponent('AI Access Request – $name');
    final body = Uri.encodeComponent(
      'Dear MediPackages Team,\n\n'
      'I am requesting access to the AI features (Smart Search and OCR Scanner) in the MediPackages application.\n\n'
      'User Details:\n'
      'Name: $name\n'
      'Email: $email\n'
      'Hospital/Medical College: $hospital\n'
      'Position: $position\n\n'
      'I would appreciate if you could enable AI access on my account at your earliest convenience.\n\n'
      'Thank you for your support.\n\n'
      'Best regards,\n$name',
    );
    final cc = Uri.encodeComponent(
      'm25im1006@iitj.ac.in,m25im1004@iitj.ac.in,d25im1005@iitj.ac.in',
    );

    final mailtoUri = Uri.parse(
      'mailto:claimsure.packages@gmail.com?cc=$cc&subject=$subject&body=$body',
    );

    try {
      if (await canLaunchUrl(mailtoUri)) {
        await launchUrl(mailtoUri);
      } else {
        if (ctx.mounted) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            const SnackBar(
              content: Text('Could not open email client. Please email claimsure.packages@gmail.com directly.'),
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text('Error opening email: $e'),
            duration: const Duration(seconds: 3),
          ),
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
  }

  Widget _buildTodayUsageRing(ThemeData theme, _AiUsageView usage) {
    final progress = usage.todayLimit <= 0 ? 0.0 : (usage.todayRequests / usage.todayLimit).clamp(0.0, 1.0);
    final color = usage.todayRequests >= usage.todayLimit
        ? Colors.red
      : (usage.todayRequests >= usage.warningThreshold ? const Color(0xFFF59E0B) : theme.colorScheme.primary);

    return SizedBox(
      width: 64,
      height: 64,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 6,
              backgroundColor: color.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          Text(
            '${usage.todayRequests}',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildRangeSwitch(ThemeData theme) {
    Widget rangePill(int days) {
      final selected = _usageRangeDays == days;
      return GestureDetector(
        onTap: () => setState(() => _usageRangeDays = days),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? theme.colorScheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? theme.colorScheme.primary : theme.dividerColor,
            ),
          ),
          child: Text(
            '${days}D',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: selected ? theme.colorScheme.onPrimary : theme.textTheme.bodySmall?.color,
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        rangePill(1),
        const SizedBox(width: 6),
        rangePill(7),
        const SizedBox(width: 6),
        rangePill(14),
        const SizedBox(width: 6),
        rangePill(30),
      ],
    );
  }

  Widget _buildUsageMetricsGrid(ThemeData theme, _AiUsageView usage) {
    Widget metric(String label, String value, IconData icon) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.12)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 11, color: theme.textTheme.bodySmall?.color, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(value, style: TextStyle(fontSize: 14, color: theme.textTheme.bodyLarge?.color, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: metric('Smart Search Requests', usage.smartSearchRequests.toString(), Icons.auto_awesome)),
            const SizedBox(width: 10),
            Expanded(child: metric('Total AI Tokens', _fmt(usage.totalTokens), Icons.token_rounded)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: metric('Completion Tokens', _fmt(usage.completionTokens), Icons.text_snippet_outlined)),
            const SizedBox(width: 10),
            Expanded(child: metric('Last AI Activity', usage.lastAiActivityLabel, Icons.schedule_rounded)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: metric('Limit Resets', usage.resetCount.toString(), Icons.restart_alt_rounded)),
            const SizedBox(width: 10),
            Expanded(child: metric('Current Daily Limit', usage.todayLimit.toString(), Icons.shield_outlined)),
          ],
        ),
      ],
    );
  }

  _AiUsageView _extractUsage(Map<String, dynamic> rawData, int rangeDays) {
    // Safe deep conversion: Firestore returns Map<Object?, Object?>, not Map<String, dynamic>
    // A direct `is Map<String, dynamic>` check silently fails and returns an empty map.
    Map<String, dynamic> safeMap(dynamic raw) {
      if (raw == null) return {};
      if (raw is Map<String, dynamic>) return raw;
      if (raw is Map) return raw.map((k, v) => MapEntry(k.toString(), v));
      return {};
    }

    final userData = safeMap(rawData);
    final usage = safeMap(userData['aiUsage'] ?? userData['ai_usage']);

    int readInt(List<dynamic> values) {
      for (final value in values) {
        if (value == null) continue;
        final dStr = value.toString().trim();
        if (dStr.isEmpty) continue;
        // Robust parsing: first try as int, then as double then toInt.
        final i = int.tryParse(dStr);
        if (i != null) return i;
        final d = double.tryParse(dStr);
        if (d != null) return d.toInt();
      }
      return 0;
    }

    DateTime? readDate(List<dynamic> values) {
      for (final value in values) {
        if (value == null) continue;
        if (value is Timestamp) return value.toDate();
        if (value is DateTime) return value;
        final parsed = DateTime.tryParse(value.toString());
        if (parsed != null) return parsed;
      }
      return null;
    }

    int baseLimit = readInt([userData['aiLimit'], userData['baseLimit'], 10000]);
    if (baseLimit < 1000) baseLimit = 10000;
    final resetCount = readInt([usage['resetCount'], userData['aiResetCount']]);

    final dailyMap = safeMap(usage['daily']);
    final hourlyRoot = safeMap(usage['hourly']);
    
    // Calculate aggregate fallbacks across all historical days
    int sumDaily(String metric) {
      int sum = 0;
      dailyMap.forEach((k, v) {
        if (v is Map) sum += (int.tryParse((v[metric] ?? 0).toString()) ?? 0);
      });
      return sum;
    }

    int totalTokens = readInt([usage['totalTokens'], usage['total_tokens'], userData['aiTokensTotal'], userData['ai_tokens_total']]);
    if (totalTokens <= 0) totalTokens = sumDaily('tokens');

    int totalRequests = readInt([
      usage['totalRequests'],
      usage['total_requests'],
      userData['aiRequestCount'],
      userData['ai_request_count'],
      userData['smartSearchCount'],
      userData['smart_search_count'],
    ]);
    if (totalRequests <= 0) totalRequests = sumDaily('requests');

    int completionTokens = readInt([usage['completionTokens'], usage['completion_tokens'], userData['aiCompletionTokens'], userData['ai_completion_tokens']]);
    if (completionTokens <= 0) completionTokens = sumDaily('completionTokens');

    int smartSearchRequests = readInt([usage['smartSearchRequests'], usage['smart_search_requests'], userData['aiSmartSearchCount'], userData['ai_smart_search_count']]);
    if (smartSearchRequests <= 0) smartSearchRequests = sumDaily('smartSearchRequests');

    int ocrRequests = readInt([usage['ocrRequests'], usage['ocr_requests'], userData['aiOcrCount'], userData['ai_ocr_count']]);
    if (ocrRequests <= 0) ocrRequests = sumDaily('ocrRequests');

    final lastAiActivity = readDate([usage['lastUsedAt'], usage['last_used_at'], userData['aiLastUsedAt'], userData['ai_last_used_at']]);

    final now = DateTime.now();
    final todayKey = AiUsageTrackerService.getUsageDayKey(now);
    final todayNode = safeMap(dailyMap[todayKey]);
    final bonusLimit = readInt([todayNode['bonusRequests']]);
    final points = <_UsagePoint>[];
    int todayRequests = 0;
    if (rangeDays == 1) {
      final hourlyMap = safeMap(hourlyRoot[todayKey]);
      int cumulative = 0;
      for (int hour = 0; hour < 24; hour++) {
        final hourKey = hour.toString().padLeft(2, '0');
        final hourNode = safeMap(hourlyMap[hourKey]);
        final requests = int.tryParse((hourNode['tokens'] ?? 0).toString()) ?? 0;
        cumulative += requests;
        points.add(_UsagePoint(
          day: DateTime(now.year, now.month, now.day, hour),
          tokens: cumulative,
        ));
      }
      todayRequests = cumulative;
      // Fallback when hourly buckets are missing but daily bucket exists.
      if (todayRequests == 0) {
        todayRequests = readInt([todayNode['tokens']]);
        if (todayRequests > 0) {
          for (int i = 0; i < points.length; i++) {
            points[i] = _UsagePoint(day: points[i].day, tokens: todayRequests);
          }
        }
      }
    } else {
      for (int i = rangeDays - 1; i >= 0; i--) {
        final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
        final key = AiUsageTrackerService.getUsageDayKey(day);
        final dayNode = safeMap(dailyMap[key]);
        final requests = int.tryParse((dayNode['tokens'] ?? 0).toString()) ?? 0;
        if (i == 0) {
          todayRequests = requests;
        }
        points.add(_UsagePoint(day: day, tokens: requests));
      }
    }

    // Final fallback for legacy records:
    // when daily/hourly buckets are absent, but totalRequests + last activity
    // indicate usage happened today, reflect that in today's counter.
    if (todayRequests == 0 &&
        totalRequests > 0 &&
        lastAiActivity != null &&
        AiUsageTrackerService.getUsageDayKey(lastAiActivity) == todayKey) {
      todayRequests = totalRequests;
      if (rangeDays == 1 && points.isNotEmpty) {
        for (int i = 0; i < points.length; i++) {
          points[i] = _UsagePoint(day: points[i].day, tokens: todayRequests);
        }
      }
    }

    // Daily bucket system handles daily resets automatically
    // Each new day gets a fresh counter starting at 0

    final todayLimit = baseLimit + bonusLimit;
    final todayRemaining = (todayLimit - todayRequests).clamp(0, 1 << 30);

    final result = _AiUsageView(
      smartSearchRequests: smartSearchRequests,
      totalTokens: totalTokens,
      completionTokens: completionTokens,
      lastAiActivity: lastAiActivity,
      dailyPoints: points,
      todayRequests: todayRequests,
      todayLimit: todayLimit,
      todayRemaining: todayRemaining,
      resetCount: resetCount,
    );

    // CRITICAL: Diagnostic log for the USER
    // debugPrint('📊 AI Dashboard — Smart Search: $smartSearchRequests, Tokens: $totalTokens, Used Today: $todayRequests');
    
    return result;
  }

  String _fmt(int value) => NumberFormat.decimalPattern().format(value);

  // ... (keep existing methods up to _showDeactivationDialog) 

  Widget _buildProfileCard(BuildContext context, AuthService auth, ThemeData theme, bool isDark) {
    final initials = (auth.userName?.isNotEmpty ?? false) ? auth.userName![0].toUpperCase() : 'U';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: isDark ? [] : [BoxShadow(color: Colors.blueGrey.withValues(alpha: 0.08), blurRadius: 24, offset: const Offset(0, 8))],
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.02)),
        gradient: LinearGradient(
          colors: isDark 
            ? [const Color(0xFF1E293B), const Color(0xFF0F172A)] 
            : [Colors.white, const Color(0xFFF8FAFC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [theme.colorScheme.primary, theme.colorScheme.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                )
              ]
            ),
            child: CircleAvatar(
              radius: 30,
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              child: CircleAvatar(
                radius: 27,
                backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.15),
                child: Text(initials, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: theme.colorScheme.primary)),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(auth.userName ?? 'User', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: theme.textTheme.titleLarge?.color, letterSpacing: 0.3)),
                if (auth.userDepartment != null || auth.userPosition != null) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (auth.userDepartment != null && auth.userDepartment!.isNotEmpty)
                        _buildChip(auth.userDepartment!, theme, isDark),
                      if (auth.userPosition != null && auth.userPosition!.isNotEmpty)
                        _buildChip(auth.userPosition!, theme, isDark),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.email_outlined, size: 14, color: theme.textTheme.bodySmall?.color),
                    const SizedBox(width: 6),
                    Expanded(child: Text(auth.currentUser?.email ?? '', style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 13, fontWeight: FontWeight.w500))),
                  ],
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
               color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade100,
               borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: Icon(Icons.edit_rounded, color: theme.colorScheme.primary, size: 20),
              tooltip: 'Edit Profile',
              onPressed: () {
                 Navigator.push(context, SlideUpRoute(page: const EditProfileScreen()));
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? theme.colorScheme.primary.withValues(alpha: 0.15) : theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.2)),
      ),
      child: Text(
        label.toUpperCase(), 
        style: TextStyle(
          fontSize: 9, 
          letterSpacing: 0.5,
          color: isDark ? theme.colorScheme.primary : theme.colorScheme.primary.withValues(alpha: 0.9), 
          fontWeight: FontWeight.w700
        )
      ),
    );
  }

  Widget _buildSectionHeader(String title, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12, top: 16),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(4),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withValues(alpha: 0.4),
                  blurRadius: 4,
                  offset: const Offset(1, 1),
                )
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(title.toUpperCase(), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: theme.textTheme.titleSmall?.color?.withValues(alpha: 0.8) ?? theme.disabledColor, letterSpacing: 1.2)),
        ],
      ),
    );
  }

  Widget _buildListTile(BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    required ThemeData theme,
    Widget? trailing,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? (isDark ? const Color(0xFF1E293B) : Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.blueGrey.withValues(alpha: 0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                )
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: theme.colorScheme.primary.withValues(alpha: 0.05),
          highlightColor: theme.colorScheme.primary.withValues(alpha: 0.02),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary.withValues(alpha: 0.15),
                        theme.colorScheme.primary.withValues(alpha: 0.05),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.1)),
                  ),
                  child: Icon(icon, color: theme.colorScheme.primary, size: 22),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: theme.textTheme.bodyLarge?.color, letterSpacing: 0.2)),
                      const SizedBox(height: 3),
                      Text(subtitle, style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color, height: 1.2)),
                    ],
                  ),
                ),
                trailing ?? Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.chevron_right_rounded, color: theme.disabledColor, size: 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showThemeSelectionDialog(BuildContext context, ThemeProvider themeProvider) {
    showDialog(
      context: context,
      builder: (ctx) {
         return AlertDialog(
           title: const Text('App Theme'),
           content: Column(
             mainAxisSize: MainAxisSize.min,
             children: [
               RadioListTile<ThemeMode>(
                 title: const Text('System Default'),
                 value: ThemeMode.system,
                 groupValue: themeProvider.themeMode,
                 onChanged: (val) {
                   if (val != null) themeProvider.setThemeMode(val);
                   Navigator.pop(ctx);
                 },
               ),
               RadioListTile<ThemeMode>(
                 title: const Text('Light Mode'),
                 value: ThemeMode.light,
                 groupValue: themeProvider.themeMode,
                 onChanged: (val) {
                   if (val != null) themeProvider.setThemeMode(val);
                   Navigator.pop(ctx);
                 },
               ),
               RadioListTile<ThemeMode>(
                 title: const Text('Dark Mode'),
                 value: ThemeMode.dark,
                 groupValue: themeProvider.themeMode,
                 onChanged: (val) {
                   if (val != null) themeProvider.setThemeMode(val);
                   Navigator.pop(ctx);
                 },
               ),
             ],
           ),
         );
      }
    );
  }

  // _showUploadManagementDialog removed as per request


  void _showChangePasswordDialog(BuildContext context, AuthService auth) {
    final currentPassController = TextEditingController();
    final newPassController = TextEditingController();
    final confirmPassController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final password = newPassController.text;
          final hasMinLength = password.length >= 8;
          final hasUppercase = password.contains(RegExp(r'[A-Z]'));
          final hasLowercase = password.contains(RegExp(r'[a-z]'));
          final hasNumber = password.contains(RegExp(r'[0-9]'));
          final hasSpecialChar = password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));
          final isStrong = hasMinLength && hasUppercase && hasLowercase && hasNumber && hasSpecialChar;
          final showRules = password.isNotEmpty;

          Widget ruleRow(String text, bool met) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                children: [
                  Icon(met ? Icons.check_circle : Icons.cancel_outlined, size: 14, color: met ? Colors.green : Colors.red.shade300),
                  const SizedBox(width: 6),
                  Text(text, style: TextStyle(fontSize: 11, color: met ? Colors.green : Colors.grey, fontWeight: met ? FontWeight.w600 : FontWeight.normal)),
                ],
              ),
            );
          }

          return AlertDialog(
            title: const Text('Change Password'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   const Text('In order to set a new password, you must verify your current one.'),
                   const SizedBox(height: 16),
                   TextField(
                     controller: currentPassController,
                     obscureText: true,
                     decoration: const InputDecoration(
                       labelText: 'Current Password',
                       border: OutlineInputBorder(),
                       contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                     ),
                   ),
                   const SizedBox(height: 12),
                   TextField(
                     controller: newPassController,
                     obscureText: true,
                     onChanged: (_) => setDialogState(() {}),
                     decoration: const InputDecoration(
                       labelText: 'New Password',
                       border: OutlineInputBorder(),
                       contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                     ),
                   ),
                   if (showRules) ...[
                     const SizedBox(height: 10),
                     Container(
                       padding: const EdgeInsets.all(10),
                       decoration: BoxDecoration(
                         color: isStrong ? Colors.green.withValues(alpha: 0.05) : Colors.red.withValues(alpha: 0.03),
                         borderRadius: BorderRadius.circular(8),
                         border: Border.all(color: isStrong ? Colors.green.withValues(alpha: 0.3) : Colors.grey.withValues(alpha: 0.2)),
                       ),
                       child: Column(
                         crossAxisAlignment: CrossAxisAlignment.start,
                         children: [
                           ruleRow('At least 8 characters', hasMinLength),
                           ruleRow('One uppercase letter (A-Z)', hasUppercase),
                           ruleRow('One lowercase letter (a-z)', hasLowercase),
                           ruleRow('One number (0-9)', hasNumber),
                           ruleRow('One special character (!@#\$%^&*)', hasSpecialChar),
                         ],
                       ),
                     ),
                   ],
                   const SizedBox(height: 12),
                   TextField(
                     controller: confirmPassController,
                     obscureText: true,
                     decoration: const InputDecoration(
                       labelText: 'Confirm New Password',
                       border: OutlineInputBorder(),
                       contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                     ),
                   ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              TextButton(
                onPressed: () async {
                   final current = currentPassController.text;
                   final newPass = newPassController.text;
                   final confirm = confirmPassController.text;

                   if (current.isEmpty) {
                     CustomSnackBar.show(context, 'Please enter your current password', isError: true);
                     return;
                   }
                   if (!isStrong) {
                     CustomSnackBar.show(context, 'Please meet all password requirements', isError: true);
                     return;
                   }
                   if (newPass != confirm) {
                     CustomSnackBar.show(context, 'New passwords do not match', isError: true);
                     return;
                   }
                   
                   Navigator.pop(ctx); // Close dialog

                   // Call auth service
                   final success = await auth.changePassword(current, newPass);
                   if (success && context.mounted) {
                     CustomSnackBar.show(context, 'Password updated successfully', isError: false);
                   }
                },
                child: const Text('Update'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDisclaimerAndSecurityDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Disclaimer & Security'),
         content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Non-Government Disclaimer ──
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.orange.withValues(alpha: 0.25)),
                ),
                child: const Text(
                  '⚠️ This app is NOT affiliated with, endorsed by, or representative of any government entity including the National Health Authority (NHA), PMJAY, or any State Health Agency. This is an independent reference tool. It does not provide any healthcare services.',
                  style: TextStyle(fontSize: 13, height: 1.5, fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Disclaimer\n',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const Text(
                'This application is intended for reference and educational purposes only. '
                'It is designed to assist users in identifying potential scheme packages '
                'but does NOT guarantee pre-authorization or claim approval.\n\n'
                'The final decision regarding package eligibility, coding, and claims rests with the '
                'relevant authorities. Users are advised to verify all information '
                'against official guidelines.\n',
                style: TextStyle(fontSize: 14, height: 1.5),
              ),
              const Divider(),
              // ── Official Data Sources ──
              const Text(
                '\nOfficial Data Sources\n',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const Text(
                'Package data is sourced from publicly available government datasets:',
                style: TextStyle(fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 8),
              _buildDialogSourceLink(context, 'PMJAY (Ayushman Bharat)', 'https://pmjay.gov.in'),
              _buildDialogSourceLink(context, 'National Health Authority', 'https://nha.gov.in'),
              _buildDialogSourceLink(context, 'Ayushman Bharat Digital Mission', 'https://abdm.gov.in'),
              const Divider(),
              const Text(
                '\nSecurity Info\n',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const Text(
                'Your data privacy is important to us.\n\n'
                '• Dataset uploads are processed locally on your device.\n'
                '• Profile information is stored securely in the cloud.\n'
                '• No personal data is collected or transmitted by this app.',
                style: TextStyle(fontSize: 14, height: 1.5),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _buildDialogSourceLink(BuildContext context, String label, String url) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: () async {
          final uri = Uri.parse(url);
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
        child: Row(
          children: [
            const Icon(Icons.open_in_new_rounded, size: 14, color: Color(0xFF0080FF)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$label ($url)',
                style: const TextStyle(fontSize: 13, color: Color(0xFF0080FF), fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context, AuthService auth) {
    // ... (keep existing)
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx); // Close dialog
              auth.signOut();
              Navigator.of(context).pushAndRemoveUntil(
                SlideUpRoute(page: const LoginScreen()),
                (route) => false,
              );
            },
            child: const Text('Sign Out', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
  void _showDeactivationDialog(BuildContext context, AuthService auth) {
    // ... (keep existing)
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Deactivate Account?'),
        content: const Text(
          'Your account will be disabled but your data will be kept safe. '
          'You will be logged out immediately.\n\n'
          'To reactivate, simply log in again with your credentials.',
          style: TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await auth.deactivateAccount();
              if (success && context.mounted) {
                 Navigator.of(context).pushAndRemoveUntil(
                   SlideUpRoute(page: const LoginScreen()),
                   (route) => false,
                 );
                 CustomSnackBar.show(context, 'Account deactivated. See you soon!', isError: false);
              }
            },
            child: const Text('Deactivate', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context, AuthService auth) {
    final confirmController = TextEditingController();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final isConfirmed = confirmController.text.trim() == 'DELETE';
            return AlertDialog(
              backgroundColor: theme.cardColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              titlePadding: EdgeInsets.zero,
              title: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.red.shade700, Colors.red.shade400],
                  ),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.white, size: 28),
                    SizedBox(width: 10),
                    Text('Delete Account', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white, fontSize: 20)),
                  ],
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: isDark ? 0.15 : 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      '⚠️ This action is PERMANENT and cannot be undone.',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: isDark ? Colors.red.shade300 : Colors.red.shade700),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '• Your profile data will be deleted\n'
                    '• Your Firebase account will be removed\n'
                    '• You will NOT be able to recover this account\n'
                    '• You must create a brand new account',
                    style: TextStyle(fontSize: 13, height: 1.7, color: theme.textTheme.bodyMedium?.color),
                  ),
                  const SizedBox(height: 20),
                  Text('Type DELETE to confirm:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: theme.textTheme.bodyLarge?.color)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: confirmController,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Type DELETE here',
                      hintStyle: TextStyle(color: theme.hintColor),
                      filled: true,
                      fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: theme.dividerColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: theme.dividerColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: isConfirmed ? Colors.red : theme.colorScheme.primary, width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: isConfirmed ? Colors.red : theme.textTheme.bodyLarge?.color,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
              actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: theme.dividerColor),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          foregroundColor: theme.textTheme.bodyLarge?.color,
                        ),
                        child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isConfirmed
                            ? () async {
                                Navigator.pop(ctx);
                                final success = await auth.deleteAccountPermanently();
                                if (context.mounted) {
                                  if (success) {
                                    Navigator.of(context).pushAndRemoveUntil(
                                      SlideUpRoute(page: const LoginScreen()),
                                      (route) => false,
                                    );
                                    CustomSnackBar.show(context, 'Account permanently deleted.', isError: false);
                                  } else {
                                    CustomSnackBar.show(
                                      context,
                                      auth.error ?? 'Failed to delete account. Try signing out and back in first.',
                                      isError: true,
                                    );
                                  }
                                }
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
                          disabledForegroundColor: isDark ? Colors.grey.shade500 : Colors.grey.shade500,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: isConfirmed ? 3 : 0,
                        ),
                        child: Text(
                          isConfirmed ? 'Delete Forever' : 'Type DELETE',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _AiUsageView {
  final int smartSearchRequests;
  final int totalTokens;
  final int completionTokens;
  final DateTime? lastAiActivity;
  final List<_UsagePoint> dailyPoints;
  final int todayRequests;
  final int todayLimit;
  final int todayRemaining;
  final int resetCount;

  _AiUsageView({
    required this.smartSearchRequests,
    required this.totalTokens,
    required this.completionTokens,
    required this.lastAiActivity,
    required this.dailyPoints,
    required this.todayRequests,
    required this.todayLimit,
    required this.todayRemaining,
    required this.resetCount,
  });

  String get lastAiActivityLabel {
    if (lastAiActivity == null) return 'Never';
    return DateFormat('dd MMM, hh:mm a').format(lastAiActivity!);
  }

  int get warningThreshold => todayLimit >= 80000 ? 85000 : (todayLimit * 0.85).toInt();

  bool get showThresholdWarning => todayRequests >= warningThreshold && todayRequests < todayLimit;
}

class _MidnightCountdownText extends StatefulWidget {
  const _MidnightCountdownText();

  @override
  State<_MidnightCountdownText> createState() => _MidnightCountdownTextState();
}

class _MidnightCountdownTextState extends State<_MidnightCountdownText> {
  late Timer _timer;
  String _value = '';

  @override
  void initState() {
    super.initState();
    _value = _remainingTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _value = _remainingTime();
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _remainingTime() {
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    final diff = midnight.difference(now);
    final h = diff.inHours;
    final m = diff.inMinutes % 60;
    final s = diff.inSeconds % 60;
    return '${h.toString().padLeft(2, '0')}h ${m.toString().padLeft(2, '0')}m ${s.toString().padLeft(2, '0')}s';
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _value,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        color: Colors.red,
        fontFamily: 'monospace',
      ),
    );
  }
}

class _UsagePoint {
  final DateTime day;
  final int tokens;

  _UsagePoint({required this.day, required this.tokens});
}

class _UsageLineChart extends StatelessWidget {
  final List<_UsagePoint> points;
  final bool isTodayMode;
  final bool isDark;
  final Color primaryColor;
  final Color textColor;
  final Color gridColor;

  const _UsageLineChart({
    required this.points,
    required this.isTodayMode,
    required this.isDark,
    required this.primaryColor,
    required this.textColor,
    required this.gridColor,
  });

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return Container(
        height: 180,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: gridColor),
        ),
        child: Text('No usage data yet', style: TextStyle(color: textColor)),
      );
    }

    final maxY = points.map((e) => e.tokens).fold<int>(0, (a, b) => a > b ? a : b);
    double chartMax = maxY <= 0 ? 10.0 : (maxY * 1.2).toDouble();
    if (chartMax < 10.0) chartMax = 10.0;

    return Container(
      height: 190,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: isDark ? Colors.black.withValues(alpha: 0.15) : Colors.white,
        border: Border.all(color: gridColor),
      ),
      child: Column(
        children: [
          Expanded(
            child: CustomPaint(
              painter: _UsageChartPainter(
                points: points,
                maxY: chartMax,
                lineColor: primaryColor,
                gridColor: gridColor,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(isTodayMode ? DateFormat('hh a').format(points.first.day) : DateFormat('dd MMM').format(points.first.day), style: TextStyle(fontSize: 10, color: textColor)),
              Text(isTodayMode ? 'AI tokens by time' : 'Usage trend', style: TextStyle(fontSize: 10, color: textColor.withValues(alpha: 0.85), fontWeight: FontWeight.w600)),
              Text(isTodayMode ? DateFormat('hh a').format(points.last.day) : 'Today', style: TextStyle(fontSize: 10, color: textColor, fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}

class _UsageChartPainter extends CustomPainter {
  final List<_UsagePoint> points;
  final double maxY;
  final Color lineColor;
  final Color gridColor;

  _UsageChartPainter({
    required this.points,
    required this.maxY,
    required this.lineColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (int i = 1; i <= 3; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (points.length < 2) return;

    final path = Path();
    final fillPath = Path();
    final stepX = size.width / (points.length - 1);

    Offset toPoint(int idx) {
      final x = idx * stepX;
      final y = size.height - ((points[idx].tokens / maxY) * size.height).clamp(0, size.height);
      return Offset(x, y);
    }

    final first = toPoint(0);
    path.moveTo(first.dx, first.dy);
    fillPath.moveTo(first.dx, size.height);
    fillPath.lineTo(first.dx, first.dy);

    for (int i = 1; i < points.length; i++) {
      final p = toPoint(i);
      path.lineTo(p.dx, p.dy);
      fillPath.lineTo(p.dx, p.dy);
    }

    final last = toPoint(points.length - 1);
    fillPath.lineTo(last.dx, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [lineColor.withValues(alpha: 0.35), lineColor.withValues(alpha: 0.02)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, linePaint);

    final pointPaint = Paint()..color = lineColor;
    for (int i = 0; i < points.length; i++) {
      final p = toPoint(i);
      canvas.drawCircle(p, i == points.length - 1 ? 3.2 : 2.2, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _UsageChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.maxY != maxY ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.gridColor != gridColor;
  }
}
