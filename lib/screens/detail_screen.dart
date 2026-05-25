import '../utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:animate_do/animate_do.dart';
import '../models/medical_package.dart';
import '../models/smart_search_result.dart';
import '../utils/animations.dart';
import '../widgets/custom_snackbar.dart';
import '../widgets/implant_stratification_selector.dart';
import 'package:provider/provider.dart';
import '../services/data_service.dart';
import '../services/cart_service.dart';
import '../services/smart_search_service.dart';
import '../services/funnel_analytics_service.dart';

class DetailScreen extends StatelessWidget {
  final MedicalPackage package;

  const DetailScreen({super.key, required this.package});

  void _copyToClipboard(BuildContext context) {
    final text = _getPackageAsText();
    Clipboard.setData(ClipboardData(text: text));
    CustomSnackBar.show(context, 'Copied to clipboard');
  }

  void _sharePackage(BuildContext context) {
    final text = _getPackageAsText();
    Share.share(text, subject: 'MAA YOJANA Package: ${package.packageCode}');
  }

  String _getPackageAsText() {
    final isRobotic = package.packageList == 'Robotic';
    return '''
MAA YOJANA Package Details
--------------------------
Code: ${package.packageCode}
Name: ${package.packageName}
Rate: ${package.rate == 0 ? '₹____' : '₹${package.rate}'}
${isRobotic ? 'Speciality Name' : 'Speciality'}: ${isRobotic ? package.specialityName : package.speciality}
${isRobotic ? 'Package Type' : 'Package Category'}: ${package.packageCategory}
SR NO: ${package.srNo}
${package.packageStratification.isNotEmpty && package.packageStratification.toUpperCase() != 'NO STRATIFICATION' ? '${isRobotic ? 'Procedure Type' : 'Stratification'}: ${package.packageStratification}\n' : ''}--------------------------
${isRobotic ? 'Mandatory Documents' : 'Pre-Auth Documents'}:
${package.preAuthDocument}

${isRobotic ? 'Mandatory Documents - Claim Processing' : 'Claim Documents'}:
${package.claimDocument}
''';
  }

  Future<bool> _confirmRuleViolation(
    BuildContext context,
    String reason,
  ) async {
    final decision = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Rule Violation'),
          content: Text('You are violating a booking rule.\n\nReason: $reason\n\nDo you want to continue anyway?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Select Something Else'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Continue Anyway'),
            ),
          ],
        );
      },
    );
    return decision ?? false;
  }

  /// Convert a PackageResult to MedicalPackage by looking up full details
  MedicalPackage? _packageResultToMedicalPackage(
    PackageResult result,
    SmartSearchService smartSearchService,
  ) {
    // Try to get full package data from the service
    final fullPkgData = smartSearchService.getPackageByCode(result.packageCode);

    if (fullPkgData != null) {
      return MedicalPackage.fromJson(fullPkgData);
    }

    // Fallback: create a minimal MedicalPackage from PackageResult
    return MedicalPackage(
      srNo: '',
      packageCategory: result.category,
      speciality: result.speciality,
      packageCode: result.packageCode,
      packageName: result.packageName,
      rate: result.rate,
      govtReserve: '',
      implant: result.isImplant ? 'YES' : 'NO IMPLANT',
      packageStratification: result.isStratification
          ? (result.implantType ?? 'STRATIFICATION')
          : 'NO STRATIFICATION',
      preAuthDocument: '',
      claimDocument: '',
    );
  }

  @override
  Widget build(BuildContext context) {
    FunnelAnalyticsService.trackPackageView(package.packageCode, package.packageName);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          package.packageCode,
          style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 15),
        ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        foregroundColor: theme.appBarTheme.foregroundColor,
        elevation: 0,
        actions: [
          Consumer<DataService>(
            builder: (context, dataService, _) {
              final isFav = dataService.isFavorite(package.packageCode);
              return IconButton(
                icon: Icon(isFav ? Icons.favorite : Icons.favorite_border, color: isFav ? Colors.red : null),
                tooltip: isFav ? 'Remove from favorites' : 'Add to favorites',
                onPressed: () {
                  dataService.toggleFavorite(package.packageCode);
                  CustomSnackBar.show(context, isFav ? 'Removed from favorites' : 'Added to favorites');
                },
              );
            },
          ),
          IconButton(icon: const Icon(Icons.copy), tooltip: 'Copy details', onPressed: () => _copyToClipboard(context)),
          IconButton(icon: const Icon(Icons.share), tooltip: 'Share details', onPressed: () => _sharePackage(context)),
        ],
      ),
      body: ResponsiveContent(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          child: Consumer<SmartSearchService>(
          builder: (context, smartSearchService, _) {
            final resolved = smartSearchService.resolveImplantsAndStratifications(
              package.packageCode,
            );
            final implantPackages = resolved['implants'] ?? const <PackageResult>[];
            final stratificationPackages =
                resolved['stratifications'] ?? const <PackageResult>[];

            return Column(
              children: [
            FadeInUp(duration: const Duration(milliseconds: 300), child: RepaintBoundary(child: _buildHeroHeader(context, theme, isDark))),
            const SizedBox(height: 12),
            FadeInUp(duration: const Duration(milliseconds: 300), delay: const Duration(milliseconds: 80), child: RepaintBoundary(child: _buildInfoCard(context, theme, isDark))),
            const SizedBox(height: 12),
            if (implantPackages.isNotEmpty) ...[
              FadeInUp(
                duration: const Duration(milliseconds: 300),
                delay: const Duration(milliseconds: 120),
                child: RepaintBoundary(child: _buildSectionCard(
                  context, theme, isDark,
                  icon: Icons.settings_suggest_outlined,
                  iconColor: Colors.purple,
                  title: 'IMPLANT PACKAGE',
                  child: _buildResolvedPackageList(implantPackages, theme, Colors.purple),
                )),
              ),
              const SizedBox(height: 12),
            ] else if (package.implant.isNotEmpty &&
                package.implant.toUpperCase() != 'NO IMPLANT' &&
                package.implant.toUpperCase() != 'NO') ...[
              FadeInUp(
                duration: const Duration(milliseconds: 300),
                delay: const Duration(milliseconds: 120),
                child: RepaintBoundary(child: _buildSectionCard(
                  context, theme, isDark,
                  icon: Icons.settings_suggest_outlined,
                  iconColor: Colors.purple,
                  title: 'IMPLANT PACKAGE',
                  child: _buildPillText(package.implant, theme),
                )),
              ),
              const SizedBox(height: 12),
            ],
            if (stratificationPackages.isNotEmpty) ...[
              FadeInUp(
                duration: const Duration(milliseconds: 300),
                delay: const Duration(milliseconds: 140),
                child: RepaintBoundary(child: _buildSectionCard(
                  context, theme, isDark,
                  icon: Icons.layers_outlined,
                  iconColor: Colors.blue,
                  title: package.packageList == 'Robotic' ? 'Procedure Type' : 'STRATIFICATION PACKAGE',
                  child: _buildResolvedPackageList(stratificationPackages, theme, Colors.blue),
                )),
              ),
              const SizedBox(height: 12),
            ] else if (package.packageStratification.isNotEmpty &&
                package.packageStratification.toUpperCase() != 'NO STRATIFICATION') ...[
              FadeInUp(
                duration: const Duration(milliseconds: 300),
                delay: const Duration(milliseconds: 140),
                child: RepaintBoundary(child: _buildSectionCard(
                  context, theme, isDark,
                  icon: Icons.layers_outlined,
                  iconColor: Colors.blue,
                  title: package.packageList == 'Robotic' ? 'Procedure Type' : 'STRATIFICATION PACKAGE',
                  child: _buildPillText(package.packageStratification, theme),
                )),
              ),
              const SizedBox(height: 12),
            ],
            FadeInUp(
              duration: const Duration(milliseconds: 300),
              delay: const Duration(milliseconds: 160),
              child: RepaintBoundary(child: _buildDocumentCard(
                context, theme, isDark,
                title: package.packageList == 'Robotic' ? 'Mandatory Documents' : 'PRE AUTH DOCUMENT',
                content: package.preAuthDocument,
                accentColor: const Color(0xFF5C6BC0),
              )),
            ),
            const SizedBox(height: 12),
            FadeInUp(
              duration: const Duration(milliseconds: 300),
              delay: const Duration(milliseconds: 200),
              child: RepaintBoundary(child: _buildDocumentCard(
                context, theme, isDark,
                title: package.packageList == 'Robotic' ? 'Mandatory Documents - Claim Processing' : 'CLAIM DOCUMENT',
                content: package.claimDocument,
                accentColor: const Color(0xFF00897B),
              )),
            ),
              ],
            );
          },
        ),
      )),
      floatingActionButton: Consumer2<CartService, SmartSearchService>(
        builder: (context, cartService, smartSearchService, _) {
          final activeCart = cartService.activeCart;
          final isAlreadyInList = activeCart != null &&
              activeCart.packages.any((p) => p.packageCode == package.packageCode);
          return FloatingActionButton.extended(
            heroTag: 'add_to_list',
            onPressed: isAlreadyInList
                ? null
                : () async {
                    // Check for implants and stratifications
                    await smartSearchService.loadPackages();
                    final resolved = smartSearchService.resolveImplantsAndStratifications(package.packageCode);
                    final implantOptions = resolved['implants'] ?? [];
                    final stratificationOptions = resolved['stratifications'] ?? [];
                    final hasOptions = implantOptions.isNotEmpty || stratificationOptions.isNotEmpty;

                    if (hasOptions && context.mounted) {
                      // Show the implant/stratification selector
                      final mainPkgResult = PackageResult(
                        packageCode: package.packageCode,
                        packageName: package.packageName,
                        rate: package.rate.toDouble(),
                        speciality: package.speciality.isNotEmpty ? package.speciality : package.specialityName,
                        category: package.packageCategory,
                        isMain: true,
                      );

                      await ImplantStratificationSelector.show(
                        context: context,
                        mainPackage: mainPkgResult,
                        implantOptions: implantOptions,
                        stratificationOptions: stratificationOptions,
                        onConfirm: (main, selectedImplants, selectedStratifications) async {
                          // Add main package first
                          bool addedMain = await cartService.addPackageToCart(package);
                          if (!addedMain && cartService.lastAddWasRuleViolation) {
                            if (!context.mounted) return;
                            final proceed = await _confirmRuleViolation(context, cartService.lastAddError ?? 'Rule violation');
                            if (proceed && context.mounted) {
                              addedMain = await cartService.forceAddPackageToCart(package);
                            }
                          }

                          if (!addedMain) {
                            if (context.mounted) {
                              CustomSnackBar.show(context, cartService.lastAddError ?? 'Unable to add package');
                            }
                            return;
                          }

                          // Add selected implants
                          int implantCount = 0;
                          for (final implant in selectedImplants) {
                            final implantPkg = _packageResultToMedicalPackage(implant, smartSearchService);
                            if (implantPkg != null) {
                              final addedImplant = await cartService.addPackageToCart(implantPkg);
                              if (addedImplant) implantCount++;
                            }
                          }

                          // Add selected stratifications
                          int stratCount = 0;
                          for (final strat in selectedStratifications) {
                            final stratPkg = _packageResultToMedicalPackage(strat, smartSearchService);
                            if (stratPkg != null) {
                              final addedStrat = await cartService.addPackageToCart(stratPkg);
                              if (addedStrat) stratCount++;
                            }
                          }

                          if (context.mounted) {
                            final cart = cartService.activeCart;
                            final totalAdded = 1 + implantCount + stratCount;
                            CustomSnackBar.show(
                              context,
                              'Added $totalAdded package${totalAdded > 1 ? 's' : ''} to ${cart?.number ?? "Package List"}',
                            );
                          }
                        },
                      );
                    } else {
                      // No implant/stratification options, add directly
                      final added = await cartService.addPackageToCart(package);
                      if (context.mounted) {
                        final cart = cartService.activeCart;
                        final failureMessage = cartService.lastAddError ?? 'Unable to add package';

                        if (!added && cartService.lastAddWasRuleViolation) {
                          final proceed = await _confirmRuleViolation(context, failureMessage);
                          if (!context.mounted) return;
                          if (proceed) {
                            final forced = await cartService.forceAddPackageToCart(package);
                            if (!context.mounted) return;
                            CustomSnackBar.show(
                              context,
                              forced ? 'Added to ${cart?.number ?? "Package List"}' : (cartService.lastAddError ?? failureMessage),
                            );
                            return;
                          }
                        }

                        CustomSnackBar.show(context, added ? 'Added to ${cart?.number ?? "Package List"}' : failureMessage);
                      }
                    }
                  },
            icon: Icon(isAlreadyInList ? Icons.check : Icons.playlist_add),
            label: Text(isAlreadyInList ? 'In List' : 'Add to List'),
            backgroundColor: isAlreadyInList ? Colors.grey : theme.colorScheme.primary,
            foregroundColor: Colors.white,
          );
        },
      ),
    );
  }

  // ─── Hero Header ────────────────────────────────────────────────────────────
  Widget _buildHeroHeader(BuildContext context, ThemeData theme, bool isDark) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF1A2035), const Color(0xFF1E2D40)]
              : [theme.colorScheme.primary.withValues(alpha: 0.06), theme.colorScheme.primary.withValues(alpha: 0.02)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: code + rate
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Hero(
                  tag: 'code_${package.packageCode}',
                  child: Material(
                    color: Colors.transparent,
                    child: GestureDetector(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: package.packageCode));
                        CustomSnackBar.show(context, 'Code copied');
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              package.packageCode,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                                fontFamily: 'monospace',
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(Icons.copy, size: 12, color: theme.colorScheme.primary.withValues(alpha: 0.7)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Rate
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.colorScheme.secondary.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    package.rate == 0 ? '₹____' : '₹${package.rate}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.secondary,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Package name section
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Builder(
              builder: (context) {
                final nameParts = package.packageName.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                if (nameParts.isEmpty) return const SizedBox.shrink();

                final title = nameParts.first;
                String? footerText;
                if (nameParts.length > 1 && nameParts.last.startsWith('[') && nameParts.last.endsWith(']')) {
                  footerText = nameParts.removeLast();
                }
                final descLines = nameParts.length > 1 ? nameParts.sublist(1) : <String>[];

                // For robotic: use procedure type as footer
                if (footerText == null && package.packageList == 'Robotic' && package.packageStratification.isNotEmpty) {
                  footerText = '[${package.packageStratification.toUpperCase()}]';
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                        letterSpacing: -0.3,
                      ),
                    ),
                    if (descLines.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ...descLines.map((line) => Padding(
                        padding: const EdgeInsets.only(bottom: 5.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              margin: const EdgeInsets.only(top: 7, right: 8),
                              width: 5, height: 5,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withValues(alpha: 0.5),
                                shape: BoxShape.circle,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                line,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontSize: 14,
                                  height: 1.5,
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )).toList(),
                    ],
                    if (footerText != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        footerText,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.primary,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          // Divider + badges
          const SizedBox(height: 16),
          Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.5)),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildChip(
                  label: package.packageList == 'Robotic' ? 'MAA YOJANA Robotic' : package.packageCategory,
                  icon: package.packageList == 'Robotic' ? Icons.precision_manufacturing_outlined : Icons.category_outlined,
                  color: package.packageList == 'Robotic' ? Colors.deepPurple : Colors.blueGrey,
                  theme: theme,
                ),
                if (package.govtReserve.isNotEmpty)
                  _buildChip(
                    label: 'Govt Reserve: ${package.govtReserve}',
                    icon: package.govtReserve == 'YES' ? Icons.verified_outlined : Icons.do_not_disturb_outlined,
                    color: package.govtReserve == 'YES' ? Colors.green : Colors.red,
                    theme: theme,
                  ),
                if (package.packageList != 'Robotic' && package.implant.isNotEmpty && package.implant.toUpperCase() != 'NO IMPLANT' && package.implant.toUpperCase() != 'NO')
                  _buildChip(label: 'Implant', icon: Icons.settings_suggest_outlined, color: Colors.purple, theme: theme),
                if (package.preauthRequired.isNotEmpty)
                  _buildChip(
                    label: 'Preauth: ${package.preauthRequired}',
                    icon: package.preauthRequired.toUpperCase() == 'YES' ? Icons.check_circle_outline : Icons.cancel_outlined,
                    color: package.preauthRequired.toUpperCase() == 'YES' ? Colors.teal : Colors.orange,
                    theme: theme,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Info Card ──────────────────────────────────────────────────────────────
  Widget _buildInfoCard(BuildContext context, ThemeData theme, bool isDark) {
    final isRobotic = package.packageList == 'Robotic';
    final rows = <_InfoRowData>[];

    if (isRobotic) {
      rows.add(_InfoRowData('SPECIALITY NAME', package.specialityName.isNotEmpty ? package.specialityName : package.speciality, Icons.biotech_outlined));
      if (package.shortName.isNotEmpty) rows.add(_InfoRowData('SHORT NAME', package.shortName, Icons.label_outline));
      if (package.lityCode > 0) rows.add(_InfoRowData('LTIY CODE', package.lityCode.toString(), Icons.tag));
      rows.add(_InfoRowData('PACKAGE TYPE', package.packageCategory, Icons.inventory_2_outlined));
    } else {
      rows.add(_InfoRowData('SPECIALITY', package.speciality, Icons.medical_services_outlined));
      if (package.packageCategory.isNotEmpty) rows.add(_InfoRowData('PACKAGE CATEGORY', package.packageCategory, Icons.category_outlined));
    }
    rows.add(_InfoRowData('SR NO', package.srNo, Icons.numbers));

    // PMJAY-specific fields
    if (package.preauthRequired.isNotEmpty)
      rows.add(_InfoRowData('PREAUTH REQUIRED', package.preauthRequired, Icons.verified_user_outlined));
    if (package.isApplicableInState.isNotEmpty)
      rows.add(_InfoRowData('APPLICABLE IN STATE', package.isApplicableInState, Icons.location_on_outlined));
    if (package.rfPercentage > 0)
      rows.add(_InfoRowData('RF PERCENTAGE', '${package.rfPercentage}%', Icons.percent_outlined));

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor),
        boxShadow: isDark ? [] : [BoxShadow(color: theme.shadowColor.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: rows.asMap().entries.map((entry) {
          final i = entry.key;
          final row = entry.value;
          return Column(
            children: [
              if (i > 0) Divider(height: 1, indent: 20, endIndent: 20, color: theme.dividerColor.withValues(alpha: 0.6)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(row.icon, size: 18, color: theme.colorScheme.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7) ?? Colors.grey,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            row.value,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: theme.textTheme.bodyLarge?.color ?? Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ─── Generic Section Card ───────────────────────────────────────────────────
  Widget _buildSectionCard(
    BuildContext context, ThemeData theme, bool isDark, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor),
        boxShadow: isDark ? [] : [BoxShadow(color: theme.shadowColor.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: iconColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: theme.textTheme.bodyLarge?.color ?? Colors.black, letterSpacing: 0.3),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  // ─── Document Card ──────────────────────────────────────────────────────────
  Widget _buildDocumentCard(
    BuildContext context, ThemeData theme, bool isDark, {
    required String title,
    required String content,
    required Color accentColor,
  }) {
    final items = content.split('\n').map((e) {
      var c = e.trim();
      c = c.replaceFirst(RegExp(r'^[^a-zA-Z0-9\(\[\{<"' + "'" + r']+'), '').trim();
      return c;
    }).where((e) => e.isNotEmpty).toList();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor),
        boxShadow: isDark ? [] : [BoxShadow(color: theme.shadowColor.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.08),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              border: Border(bottom: BorderSide(color: accentColor.withValues(alpha: 0.15))),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(color: accentColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                  child: Icon(Icons.description_outlined, size: 16, color: accentColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: accentColor, letterSpacing: 0.2),
                  ),
                ),
                if (content.trim().isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      final numbered = items.asMap().entries.map((e) => '${e.key + 1}. ${e.value}').join('\n');
                      Clipboard.setData(ClipboardData(text: numbered));
                      CustomSnackBar.show(context, 'Documents copied');
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.copy, size: 12, color: accentColor),
                          const SizedBox(width: 4),
                          Text('Copy', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: accentColor)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Content
          Padding(
            padding: const EdgeInsets.all(20),
            child: items.isEmpty
                ? Text('No documents specified',
                    style: TextStyle(fontSize: 14, color: theme.textTheme.bodySmall?.color, fontStyle: FontStyle.italic))
                : Column(
                    children: items.asMap().entries.map((entry) {
                      final i = entry.key + 1;
                      final text = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 26, height: 26,
                              margin: const EdgeInsets.only(top: 1, right: 12),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  '$i',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: accentColor),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                text,
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.5,
                                  color: theme.textTheme.bodyLarge?.color ?? Colors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────────
  Widget _buildChip({required String label, required IconData icon, required Color color, required ThemeData theme}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }

  Widget _buildPillText(String value, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.2)),
      ),
      child: Text(
        value,
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: theme.colorScheme.primary),
      ),
    );
  }

  Widget _buildResolvedPackageList(
    List<PackageResult> packages,
    ThemeData theme,
    Color accentColor,
  ) {
    return Column(
      children: packages.map((pkg) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: accentColor.withValues(alpha: 0.22)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pkg.packageCode,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      pkg.packageName.split('\n').first,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (pkg.implantType != null && pkg.implantType!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        pkg.implantType!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                pkg.rate == 0 ? '₹____' : '₹${pkg.rate.toStringAsFixed(0)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _InfoRowData {
  final String label;
  final String value;
  final IconData icon;
  const _InfoRowData(this.label, this.value, this.icon);
}
