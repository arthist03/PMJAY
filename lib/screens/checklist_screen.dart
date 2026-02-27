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

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton(
                onPressed: () {
                  cartService.markChecklistDone(cartId);
                  _showDonePopup(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 4,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.done_all, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'Mark as Done',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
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
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'dismiss',
      transitionDuration: const Duration(milliseconds: 500),
      transitionBuilder: (ctx, a1, a2, child) {
        return Transform.scale(
          scale: Curves.elasticOut.transform(a1.value),
          child: Opacity(opacity: a1.value, child: child),
        );
      },
      pageBuilder: (ctx, a1, a2) => Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 300,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.green.withOpacity(0.3),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ZoomIn(
                  child: const Text('🎉', style: TextStyle(fontSize: 56)),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Nice, Great Job!',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  'All documents have been verified.\nYou\'re all set!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).hintColor),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx); // close dialog
                    Navigator.pop(context); // go back to cart screen
                  },
                  child: const Text('🎊 Awesome!', style: TextStyle(fontSize: 15)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
