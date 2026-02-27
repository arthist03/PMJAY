import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import '../services/cart_service.dart';
import '../models/cart_item_model.dart';

class ChecklistScreen extends StatelessWidget {
  final String cartId;

  const ChecklistScreen({super.key, required this.cartId});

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
      body: Consumer<CartService>(
        builder: (context, cartService, _) {
          CartModel? cart;
          try {
            cart = cartService.carts.firstWhere((c) => c.id == cartId);
          } catch (_) {
            return const Center(child: Text('Cart not found.'));
          }

          final preAuthDocs = cartService.getPreAuthDocs(cart);
          final claimDocs = cartService.getClaimDocs(cart);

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
                                cart.number,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${cart.packages.length} packages • ${cart.isChecklistDone ? "Completed ✅" : "In Progress"}',
                                style: TextStyle(fontSize: 12, color: theme.hintColor),
                              ),
                            ],
                          ),
                        ),
                        if (cart.isChecklistDone)
                          const Icon(Icons.lock, color: Colors.green, size: 20),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Pre-Auth Documents
                if (preAuthDocs.isNotEmpty) ...[
                  FadeInLeft(
                    child: Text(
                      'Pre-Authorization Documents',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.blue.shade700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...preAuthDocs.asMap().entries.map((entry) {
                    final doc = entry.value;
                    final isChecked = cart!.completedPreAuthDocs.contains(doc);
                    return FadeInUp(
                      duration: const Duration(milliseconds: 300),
                      delay: Duration(milliseconds: entry.key * 40),
                      child: _buildChecklistTile(
                        context: context,
                        doc: doc,
                        isChecked: isChecked,
                        isDone: cart.isChecklistDone,
                        onChanged: (val) {
                          cartService.togglePreAuthDoc(cartId, doc);
                        },
                        theme: theme,
                        color: Colors.blue,
                      ),
                    );
                  }),
                  const SizedBox(height: 24),
                ],

                // Claim Documents
                if (claimDocs.isNotEmpty) ...[
                  FadeInLeft(
                    child: Text(
                      'Claim Documents',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.orange.shade700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...claimDocs.asMap().entries.map((entry) {
                    final doc = entry.value;
                    final isChecked = cart!.completedClaimDocs.contains(doc);
                    return FadeInUp(
                      duration: const Duration(milliseconds: 300),
                      delay: Duration(milliseconds: entry.key * 40),
                      child: _buildChecklistTile(
                        context: context,
                        doc: doc,
                        isChecked: isChecked,
                        isDone: cart.isChecklistDone,
                        onChanged: (val) {
                          cartService.toggleClaimDoc(cartId, doc);
                        },
                        theme: theme,
                        color: Colors.orange,
                      ),
                    );
                  }),
                ],

                if (preAuthDocs.isEmpty && claimDocs.isEmpty)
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
      bottomNavigationBar: Consumer<CartService>(
        builder: (context, cartService, _) {
          CartModel? cart;
          try {
            cart = cartService.carts.firstWhere((c) => c.id == cartId);
          } catch (_) {
            return const SizedBox.shrink();
          }

          if (cart.isChecklistDone) {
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

          final preAuthDocs = cartService.getPreAuthDocs(cart);
          final claimDocs = cartService.getClaimDocs(cart);
          final totalDocs = preAuthDocs.length + claimDocs.length;
          final checkedDocs = cart.completedPreAuthDocs.length + cart.completedClaimDocs.length;
          final allChecked = totalDocs > 0 && checkedDocs >= totalDocs;

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Progress bar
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
                          allChecked ? 'Mark as Done' : 'Check all documents first',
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
    required ValueChanged<bool?> onChanged,
    required ThemeData theme,
    required Color color,
  }) {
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
        onChanged: isDone ? null : onChanged,
        title: Text(
          doc,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            decoration: isChecked ? TextDecoration.lineThrough : null,
            color: isChecked
                ? theme.hintColor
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
            width: 320,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1a2332) : Colors.white,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00C853).withOpacity(0.25),
                  blurRadius: 50,
                  spreadRadius: 8,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Gradient header with animated icon
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00C853), Color(0xFF00E676), Color(0xFF69F0AE)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00C853).withOpacity(0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Trophy with pulsing glow
                      ZoomIn(
                        duration: const Duration(milliseconds: 600),
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white.withOpacity(0.4), width: 3),
                          ),
                          child: const Center(
                            child: Text('🏆', style: TextStyle(fontSize: 40)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FadeInUp(
                        delay: const Duration(milliseconds: 200),
                        child: const Text(
                          'VERIFICATION COMPLETE',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Content
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                  child: Column(
                    children: [
                      FadeInUp(
                        delay: const Duration(milliseconds: 300),
                        child: Text(
                          'You Have All You Need! 🎉',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FadeInUp(
                        delay: const Duration(milliseconds: 400),
                        child: Text(
                          'All documents have been verified\nand you\'re ready to go!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.5,
                            color: theme.hintColor,
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Stat badges row
                      FadeInUp(
                        delay: const Duration(milliseconds: 500),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildStatBadge('📋', 'Pre-Auth', Colors.blue, isDark),
                            const SizedBox(width: 12),
                            _buildStatBadge('📄', 'Claim', Colors.orange, isDark),
                            const SizedBox(width: 12),
                            _buildStatBadge('✅', 'All Done', Colors.green, isDark),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Button
                      FadeInUp(
                        delay: const Duration(milliseconds: 600),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00C853),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              elevation: 6,
                              shadowColor: const Color(0xFF00C853).withOpacity(0.4),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              Navigator.pop(context);
                            },
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('Continue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                                SizedBox(width: 8),
                                Icon(Icons.arrow_forward_rounded, size: 20),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      FadeIn(
                        delay: const Duration(milliseconds: 700),
                        child: Text(
                          'You can review this checklist anytime',
                          style: TextStyle(fontSize: 11, color: theme.hintColor),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatBadge(String emoji, String label, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
