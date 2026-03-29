import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import 'package:shimmer/shimmer.dart';
import '../services/cart_service.dart';
import '../services/data_service.dart';
import '../models/cart_item_model.dart';
import '../models/medical_package.dart';

class ChecklistScreen extends StatelessWidget {
  final String cartId;

  const ChecklistScreen({super.key, required this.cartId});

  /// Make a unique key per-package so same doc in different packages stays independent
  String _docKey(String packageCode, String doc) => '$packageCode::$doc';

  String _normalizeDoc(String doc) {
    return doc.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  bool _isAddonLikePackage(dynamic pkg) {
    final text = '${pkg.packageName ?? ''} ${pkg.packageCategory ?? ''}'
        .toString()
        .toLowerCase();
    return text.contains('add-on') ||
        text.contains('add on') ||
        text.contains('addon') ||
        text.contains('extended los') ||
        text.contains('extended length of stay');
  }

  bool _isImplantOrStratificationPackage(dynamic pkg) {
    final code = (pkg.packageCode ?? '').toString().toUpperCase();
    return code.contains('-IMP') || code.contains('-STR');
  }

  String _deriveParentMainCode(String code) {
    final upper = code.trim().toUpperCase();
    if (upper.isEmpty) return '';
    final normalized = upper.replaceAll(RegExp(r'\s+'), '');

    final stratMatch = RegExp(r'^(.*)-STR\d+$').firstMatch(normalized);
    if (stratMatch != null) return stratMatch.group(1) ?? '';

    final impMatch = RegExp(r'^(.*)-IMP\d+$').firstMatch(normalized);
    if (impMatch != null) return impMatch.group(1) ?? '';

    return normalized;
  }

  dynamic _pickChecklistBasePackage(List<dynamic> packages, DataService dataService) {
    if (packages.isEmpty) return null;
    for (final pkg in packages) {
      if (!_isImplantOrStratificationPackage(pkg) && !_isAddonLikePackage(pkg)) {
        return pkg;
      }
    }

    // If only STR/IMP entries exist in cart, map back to parent main package.
    for (final pkg in packages) {
      final rawCode = (pkg.packageCode ?? '').toString();
      final parentCode = _deriveParentMainCode(rawCode);
      if (parentCode.isEmpty || parentCode == rawCode.toUpperCase()) continue;
      for (final master in dataService.allData) {
        if (master.packageCode.trim().toUpperCase() == parentCode) {
          return master;
        }
      }
    }

    return packages.first;
  }

  /// Get doc lines for a single package
  List<String> _getDocLines(String rawDoc) {
    return rawDoc
        .split('\n')
        .map((l) => l.replaceFirst(RegExp(r'^[â€¢\-\*]\s*'), '').trim())
        .where((l) => l.isNotEmpty)
        .toList();
  }

  String _resolveDocFromMaster({
    required dynamic pkg,
    required DataService dataService,
    required bool preAuth,
  }) {
    final current = (preAuth ? pkg.preAuthDocument : pkg.claimDocument).toString();
    if (current.trim().isNotEmpty) return current;

    for (final master in dataService.allData) {
      if (master.packageCode == pkg.packageCode) {
        final candidate = (preAuth ? master.preAuthDocument : master.claimDocument).toString();
        if (candidate.trim().isNotEmpty) {
          return candidate;
        }
      }
    }
    return '';
  }

  List<String> _effectiveDocLines({
    required dynamic pkg,
    required DataService dataService,
    required bool preAuth,
  }) {
    final raw = _resolveDocFromMaster(pkg: pkg, dataService: dataService, preAuth: preAuth);
    return _getDocLines(raw);
  }

  Set<String> _matchingDocKeys({
    required List<dynamic> packages,
    required DataService dataService,
    required bool preAuth,
    required String doc,
  }) {
    final target = _normalizeDoc(doc);
    final out = <String>{};

    for (final pkg in packages) {
      final docs = _effectiveDocLines(pkg: pkg, dataService: dataService, preAuth: preAuth);
      for (final line in docs) {
        if (_normalizeDoc(line) == target) {
          out.add(_docKey(pkg.packageCode, line));
        }
      }
    }

    return out;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Document Checklist', style: TextStyle(fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface)),
        centerTitle: true,
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
      body: Consumer2<CartService, DataService>(
        builder: (context, cartService, dataService, _) {
          CartModel cartModel;
          try {
            cartModel = cartService.carts.firstWhere((c) => c.id == cartId);
          } catch (_) {
            return const Center(child: Text('Cart not found.'));
          }

          // Checklist docs are generated from the main/base package only.
          // Implant/stratification/add-on selections remain in cart for pricing,
          // but checklist follows the primary procedure package flow.
          final allPackages = cartModel.packages;
          final packages = allPackages;
          int overallTotal = 0;
          int overallChecked = 0;
          int completedPackages = 0;

          // Pre-calculate counts
          for (final pkg in packages) {
            final preAuth = _effectiveDocLines(pkg: pkg, dataService: dataService, preAuth: true);
            final claim = _effectiveDocLines(pkg: pkg, dataService: dataService, preAuth: false);
            final pkgTotal = preAuth.length + claim.length;
            int pkgChecked = 0;
            for (final d in preAuth) {
              if (cartModel.completedPreAuthDocs.contains(_docKey(pkg.packageCode, d))) pkgChecked++;
            }
            for (final d in claim) {
              if (cartModel.completedClaimDocs.contains(_docKey(pkg.packageCode, d))) pkgChecked++;
            }
            overallTotal += pkgTotal;
            overallChecked += pkgChecked;
            if (pkgTotal > 0 && pkgChecked >= pkgTotal) completedPackages++;
          }

          final allDone = overallTotal > 0 && overallChecked >= overallTotal;

          // Find first incomplete package index
          int firstIncompleteIdx = -1;
          for (int i = 0; i < packages.length; i++) {
            final pkg = packages[i];
            final preAuth = _effectiveDocLines(pkg: pkg, dataService: dataService, preAuth: true);
            final claim = _effectiveDocLines(pkg: pkg, dataService: dataService, preAuth: false);
            final pkgTotal = preAuth.length + claim.length;
            if (pkgTotal == 0) continue;
            int pkgChecked = 0;
            for (final d in preAuth) {
              if (cartModel.completedPreAuthDocs.contains(_docKey(pkg.packageCode, d))) pkgChecked++;
            }
            for (final d in claim) {
              if (cartModel.completedClaimDocs.contains(_docKey(pkg.packageCode, d))) pkgChecked++;
            }
            if (pkgChecked < pkgTotal) {
              firstIncompleteIdx = i;
              break;
            }
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Cart info header
                FadeIn(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          theme.colorScheme.primary.withOpacity(0.08),
                          theme.colorScheme.primary.withOpacity(0.02),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: theme.colorScheme.primary.withOpacity(0.2)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.description, color: theme.colorScheme.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                               Text(
                                 cartModel.number,
                                 style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                               ),
                               const SizedBox(height: 2),
                               Text(
                                 '${allPackages.length} selected â€¢ Comprehensive Checklist',
                                 style: TextStyle(fontSize: 12, color: theme.hintColor),
                               ),
                             ],
                           ),
                        ),
                        if (cartModel.isChecklistDone)
                          const Icon(Icons.lock, color: Colors.green, size: 20),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Per-package sections grouped by searchTerm
                ..._buildGroupedChecklistSections(
                  packages: packages,
                  cartModel: cartModel,
                  cartService: cartService,
                  dataService: dataService,
                  firstIncompleteIdx: firstIncompleteIdx,
                  theme: theme,
                  context: context,
                ),
    

                if (packages.every((pkg) =>
                  _effectiveDocLines(pkg: pkg, dataService: dataService, preAuth: true).isEmpty &&
                  _effectiveDocLines(pkg: pkg, dataService: dataService, preAuth: false).isEmpty))
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: Column(
                        children: [
                          Icon(Icons.info_outline, size: 48, color: theme.disabledColor),
                          const SizedBox(height: 12),
                          Text(
                            'No document requirements found for these packages.',
                            style: TextStyle(color: theme.hintColor),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: Consumer2<CartService, DataService>(
        builder: (context, cartService, dataService, _) {
          CartModel cartModel;
          try {
            cartModel = cartService.carts.firstWhere((c) => c.id == cartId);
          } catch (_) {
            return const SizedBox.shrink();
          }

          if (cartModel.isChecklistDone) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.green.shade300),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green),
                      const SizedBox(width: 8),
                      Text(
                        'Checklist Completed!',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Colors.green.shade700,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          // Count totals from the same checklist-source package used in the body.
          final checklistPackages = cartModel.packages;

          // Count totals
          int totalDocs = 0;
          int checkedDocs = 0;
          for (final pkg in checklistPackages) {
            final preAuth = _effectiveDocLines(pkg: pkg, dataService: dataService, preAuth: true);
            final claim = _effectiveDocLines(pkg: pkg, dataService: dataService, preAuth: false);
            totalDocs += preAuth.length + claim.length;
            for (final d in preAuth) {
              if (cartModel.completedPreAuthDocs.contains(_docKey(pkg.packageCode, d))) checkedDocs++;
            }
            for (final d in claim) {
              if (cartModel.completedClaimDocs.contains(_docKey(pkg.packageCode, d))) checkedDocs++;
            }
          }
          final allChecked = totalDocs > 0 && checkedDocs >= totalDocs;

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (totalDocs > 0) ...[
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: totalDocs > 0 ? checkedDocs / totalDocs : 0,
                              minHeight: 6,
                              backgroundColor: theme.dividerColor.withOpacity(0.3),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                allChecked ? Colors.green : theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '$checkedDocs / $totalDocs',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: allChecked ? Colors.green : theme.hintColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  ElevatedButton(
                    onPressed: allChecked
                        ? () {
                            cartService.markChecklistDone(cartId);
                            _showDonePopup(context);
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade400,
                      disabledForegroundColor: Colors.white70,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: allChecked ? 4 : 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(allChecked ? Icons.done_all : Icons.pending, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          allChecked ? 'Mark as Done' : 'Complete all packages first',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildChecklistTile({
    required BuildContext context,
    required String doc,
    required bool isChecked,
    required bool isDone,
    required bool isEnabled,
    required ValueChanged<bool?> onChanged,
    required ThemeData theme,
    required Color color,
  }) {
    final canInteract = isEnabled && !isDone;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: isChecked ? color.withOpacity(0.06) : theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isChecked ? color.withOpacity(0.3) : theme.dividerColor.withOpacity(0.3),
        ),
      ),
      child: CheckboxListTile(
        value: isChecked,
        onChanged: canInteract ? onChanged : null,
        title: Text(
          doc,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            decoration: isChecked ? TextDecoration.lineThrough : null,
            color: isChecked
                ? theme.hintColor
                : !isEnabled
                    ? theme.hintColor.withOpacity(0.5)
                    : theme.colorScheme.onSurface,
          ),
        ),
        controlAffinity: ListTileControlAffinity.leading,
        activeColor: color,
        checkColor: Colors.white,
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      ),
    );
  }

  void _showDonePopup(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'dismiss',
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 600),
      transitionBuilder: (ctx, a1, a2, child) {
        return FadeTransition(
          opacity: a1,
          child: ScaleTransition(
            scale: CurvedAnimation(parent: a1, curve: Curves.easeOutBack),
            child: child,
          ),
        );
      },
      pageBuilder: (ctx, a1, a2) => Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 340,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1a2332) : Colors.white,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00C853).withOpacity(0.3),
                  blurRadius: 60,
                  spreadRadius: 10,
                ),
                BoxShadow(
                  color: const Color(0xFF00E676).withOpacity(0.15),
                  blurRadius: 100,
                  spreadRadius: 20,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top gradient banner with trophy
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00897B), Color(0xFF00C853), Color(0xFF64FFDA)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00C853).withOpacity(0.35),
                        blurRadius: 25,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Decorative dots
                       // Fewer decorative dots for a cleaner look
                      Positioned(top: 8, left: 20, child: Container(width: 6, height: 6, decoration: BoxDecoration(color: Colors.white30, shape: BoxShape.circle))),
                      Positioned(bottom: 10, right: 25, child: Container(width: 7, height: 7, decoration: BoxDecoration(color: Colors.white24, shape: BoxShape.circle))),
                      Column(
                        children: [
                          ZoomIn(
                            duration: const Duration(milliseconds: 400),
                            child: Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white.withOpacity(0.6), width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.white.withOpacity(0.2),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(40),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                                  child: const Center(child: Text('\u{1F3C6}', style: TextStyle(fontSize: 40))),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          FadeInUp(
                            duration: const Duration(milliseconds: 400),
                            delay: const Duration(milliseconds: 100),
                            child: Shimmer.fromColors(
                              baseColor: Colors.white.withOpacity(0.85),
                              highlightColor: Colors.white,
                              period: const Duration(milliseconds: 2000),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
                                ),
                                child: const Text(
                                  '\u2728  ALL PACKAGES VERIFIED  \u2728',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.8,
                                    color: Colors.white,
                                    shadows: [Shadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                  child: Column(
                    children: [
                      FadeInUp(
                        duration: const Duration(milliseconds: 400),
                        delay: const Duration(milliseconds: 200),
                        child: Text(
                          'Perfect! Everything is Ready! \u{1F389}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: theme.colorScheme.onSurface,
                            letterSpacing: -0.4,
                            height: 1.1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FadeInUp(
                        duration: const Duration(milliseconds: 400),
                        delay: const Duration(milliseconds: 300),
                        child: Text(
                          'Every document for every package\nhas been verified successfully!',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, height: 1.5, color: theme.hintColor),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FadeInUp(
                        duration: const Duration(milliseconds: 400),
                        delay: const Duration(milliseconds: 400),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00C853).withOpacity(0.06),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFF00C853).withOpacity(0.15)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.verified, color: const Color(0xFF00C853), size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'Pre-Auth & Claim docs ready',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF00C853).withOpacity(0.9)),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      FadeInUp(
                        duration: const Duration(milliseconds: 400),
                        delay: const Duration(milliseconds: 500),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF00C853).withOpacity(0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00C853),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              elevation: 0,
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              Navigator.pop(context);
                            },
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('Continue', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                                SizedBox(width: 8),
                                Icon(Icons.arrow_forward_rounded, size: 22),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FadeIn(
                        delay: const Duration(milliseconds: 700),
                        child: Text(
                          'You can review this checklist anytime',
                          style: TextStyle(fontSize: 11.5, color: theme.hintColor),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Groups packages by searchTerm and builds the respective sections with headers
  List<Widget> _buildGroupedChecklistSections({
    required List<MedicalPackage> packages,
    required CartModel cartModel,
    required CartService cartService,
    required DataService dataService,
    required int firstIncompleteIdx,
    required ThemeData theme,
    required BuildContext context,
  }) {
    // Separate into grouped and ungrouped
    final grouped = <String, List<MapEntry<int, MedicalPackage>>>{};
    final ungrouped = <MapEntry<int, MedicalPackage>>[];
    for (int i = 0; i < packages.length; i++) {
      final pkg = packages[i];
      if (pkg.searchTerm.isNotEmpty) {
        grouped.putIfAbsent(pkg.searchTerm, () => []).add(MapEntry(i, pkg));
      } else {
        ungrouped.add(MapEntry(i, pkg));
      }
    }

    final widgets = <Widget>[];
    int termIndex = 0;

    for (final entry in grouped.entries) {
      termIndex++;
      // Add term header
      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primary.withOpacity(0.12),
                theme.colorScheme.primary.withOpacity(0.04),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.colorScheme.primary.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Term $termIndex',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  entry.key,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
      // Add packages for this term
      for (final item in entry.value) {
        final card = _buildPackageCard(
          pkgIndex: item.key,
          pkg: item.value,
          packages: packages,
          cartModel: cartModel,
          cartService: cartService,
          dataService: dataService,
          firstIncompleteIdx: firstIncompleteIdx,
          theme: theme,
          context: context,
        );
        if (card != null) widgets.add(card);
      }
    }

    for (final item in ungrouped) {
      final card = _buildPackageCard(
        pkgIndex: item.key,
        pkg: item.value,
        packages: packages,
        cartModel: cartModel,
        cartService: cartService,
        dataService: dataService,
        firstIncompleteIdx: firstIncompleteIdx,
        theme: theme,
        context: context,
      );
      if (card != null) widgets.add(card);
    }

    return widgets;
  }

  Widget? _buildPackageCard({
    required int pkgIndex,
    required MedicalPackage pkg,
    required List<MedicalPackage> packages,
    required CartModel cartModel,
    required CartService cartService,
    required DataService dataService,
    required int firstIncompleteIdx,
    required ThemeData theme,
    required BuildContext context,
  }) {
    final preAuthDocs = _effectiveDocLines(pkg: pkg, dataService: dataService, preAuth: true);
    final claimDocs = _effectiveDocLines(pkg: pkg, dataService: dataService, preAuth: false);
    final pkgTotal = preAuthDocs.length + claimDocs.length;

    if (pkgTotal == 0) return null;

    int pkgChecked = 0;
    for (final d in preAuthDocs) {
      if (cartModel.completedPreAuthDocs.contains(_docKey(pkg.packageCode, d))) pkgChecked++;
    }
    for (final d in claimDocs) {
      if (cartModel.completedClaimDocs.contains(_docKey(pkg.packageCode, d))) pkgChecked++;
    }
    final pkgComplete = pkgChecked >= pkgTotal;

    // Show expanded if this is the first incomplete, or if it's completed (collapsed)
    final isCurrentPackage = pkgIndex == firstIncompleteIdx;
    final isLocked = !pkgComplete && !isCurrentPackage && !cartModel.isChecklistDone;

    return FadeInUp(
      duration: const Duration(milliseconds: 400),
      delay: Duration(milliseconds: pkgIndex * 80),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: pkgComplete
                ? Colors.green.withOpacity(0.4)
                : isCurrentPackage
                    ? theme.colorScheme.primary.withOpacity(0.4)
                    : theme.dividerColor.withOpacity(0.2),
            width: isCurrentPackage ? 1.5 : 1,
          ),
          boxShadow: [
            if (isCurrentPackage)
              BoxShadow(
                color: theme.colorScheme.primary.withOpacity(0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Package header â€” always visible
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: pkgComplete
                      ? [Colors.green.withOpacity(0.08), Colors.green.withOpacity(0.02)]
                      : isCurrentPackage
                          ? [theme.colorScheme.primary.withOpacity(0.06), theme.colorScheme.primary.withOpacity(0.01)]
                          : [Colors.grey.withOpacity(0.04), Colors.grey.withOpacity(0.01)],
                ),
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(20),
                  bottom: (pkgComplete || isLocked) ? const Radius.circular(20) : Radius.zero,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: pkgComplete
                          ? Colors.green.withOpacity(0.15)
                          : isLocked
                              ? Colors.grey.withOpacity(0.1)
                              : theme.colorScheme.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: pkgComplete
                          ? const Icon(Icons.check_circle, color: Colors.green, size: 22)
                          : isLocked
                              ? Icon(Icons.lock, color: Colors.grey.shade400, size: 18)
                              : Text(
                                  '${pkgIndex + 1}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pkg.packageName.split('\n').first,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: isLocked ? theme.hintColor : theme.colorScheme.onSurface,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          pkgComplete
                              ? '${pkg.packageCode} \u2022 \u2705 All done'
                              : isLocked
                                  ? '${pkg.packageCode} \u2022 \u{1F512} Complete previous first'
                                  : '${pkg.packageCode} \u2022 $pkgChecked/$pkgTotal docs',
                          style: TextStyle(
                            fontSize: 11,
                            color: pkgComplete ? Colors.green.shade600 : theme.hintColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isLocked)
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: pkgTotal > 0 ? pkgChecked / pkgTotal : 0,
                            strokeWidth: 3.5,
                            backgroundColor: theme.dividerColor.withOpacity(0.2),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              pkgComplete ? Colors.green : theme.colorScheme.primary,
                            ),
                          ),
                          Text(
                            '${((pkgChecked / (pkgTotal == 0 ? 1 : pkgTotal)) * 100).round()}%',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: pkgComplete ? Colors.green : theme.hintColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // Docs â€” always show so user can see what is needed
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isLocked)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 12),
                      child: Row(
                        children: [
                          Icon(Icons.lock_outline, size: 14, color: theme.hintColor),
                          const SizedBox(width: 6),
                          Text(
                            'COMPLETE PREVIOUS PACKAGE FIRST',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: theme.hintColor,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  // Pre-Auth docs
                  if (preAuthDocs.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 8),
                      child: Row(
                        children: [
                          Icon(Icons.verified_user, size: 14, color: Colors.blue.shade600),
                          const SizedBox(width: 6),
                          Text(
                            'Pre-Authorization',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.blue.shade700,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ...preAuthDocs.map((doc) {
                      final matchingKeys = _matchingDocKeys(
                        packages: packages,
                        dataService: dataService,
                        preAuth: true,
                        doc: doc,
                      );
                      final isChecked = matchingKeys.isNotEmpty &&
                          matchingKeys.every(cartModel.completedPreAuthDocs.contains);
                      return _buildChecklistTile(
                        context: context,
                        doc: doc,
                        isChecked: isChecked,
                        isDone: cartModel.isChecklistDone || (pkgComplete && !cartModel.isChecklistDone),
                        isEnabled: !isLocked,
                        onChanged: (val) {
                          cartService.togglePreAuthDocs(cartId, matchingKeys);
                        },
                        theme: theme,
                        color: Colors.blue,
                      );
                    }),
                    if (claimDocs.isNotEmpty) const SizedBox(height: 12),
                  ],

                  // Claim docs
                  if (claimDocs.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 8),
                      child: Row(
                        children: [
                          Icon(Icons.receipt_long, size: 14, color: Colors.orange.shade600),
                          const SizedBox(width: 6),
                          Text(
                            'Claim Documents',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.orange.shade700,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ...claimDocs.map((doc) {
                      final matchingKeys = _matchingDocKeys(
                        packages: packages,
                        dataService: dataService,
                        preAuth: false,
                        doc: doc,
                      );
                      final isChecked = matchingKeys.isNotEmpty &&
                          matchingKeys.every(cartModel.completedClaimDocs.contains);
                      return _buildChecklistTile(
                        context: context,
                        doc: doc,
                        isChecked: isChecked,
                        isDone: cartModel.isChecklistDone || (pkgComplete && !cartModel.isChecklistDone),
                        isEnabled: !isLocked,
                        onChanged: (val) {
                          cartService.toggleClaimDocs(cartId, matchingKeys);
                        },
                        theme: theme,
                        color: Colors.orange,
                      );
                    }),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
