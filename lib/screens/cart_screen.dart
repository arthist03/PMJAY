import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import '../services/cart_service.dart';
import '../models/cart_item_model.dart';
import 'checklist_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  @override
  void initState() {
    super.initState();
    final cartService = context.read<CartService>();
    if (!cartService.isLoaded) {
      cartService.loadCarts();
    }
  }

  void _createNewCart(CartService cartService) async {
    await cartService.createCart();
    if (mounted) {
      _showAnimatedPopup(
        title: '🛒 Cart Created!',
        message: 'Start adding packages from the home screen.',
        color: Colors.green,
      );
    }
  }

  void _confirmDeleteCart(CartService cartService, CartModel cart) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Cart?'),
        content: Text('Are you sure you want to delete cart "${cart.number}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              cartService.deleteCart(cart.id);
              Navigator.pop(ctx);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showAnimatedPopup({
    required String title,
    required String message,
    required Color color,
  }) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'dismiss',
      transitionDuration: const Duration(milliseconds: 400),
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
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.3),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle, color: color, size: 64),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: TextStyle(color: Theme.of(context).hintColor),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Awesome!'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Document Carts', style: TextStyle(fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface)),
        centerTitle: true,
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
      body: Consumer<CartService>(
        builder: (context, cartService, _) {
          if (!cartService.isLoaded) {
            return const Center(child: CircularProgressIndicator());
          }

          final carts = cartService.todayCarts;

          if (carts.isEmpty) {
            return Center(
              child: FadeIn(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.description_outlined, size: 80, color: theme.disabledColor),
                    const SizedBox(height: 16),
                    Text(
                      'No carts for today',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Create a cart to start your checklist workflow',
                      style: TextStyle(color: theme.hintColor),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => _createNewCart(cartService),
                      icon: const Icon(Icons.add),
                      label: const Text('Create Cart'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return Column(
            children: [
              // Header Info
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Today's Carts (${carts.length})",
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (cartService.activeCart == null)
                      TextButton.icon(
                        onPressed: () => _createNewCart(cartService),
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text('New Cart'),
                      ),
                  ],
                ),
              ),

              // Cart List
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: carts.length,
                  itemBuilder: (context, index) {
                    final cart = carts[carts.length - 1 - index]; // newest first
                    return FadeInUp(
                      duration: const Duration(milliseconds: 400),
                      delay: Duration(milliseconds: index * 80),
                      child: _buildCartCard(context, cart, cartService, theme),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: Consumer<CartService>(
        builder: (context, cartService, _) {
          if (cartService.activeCart != null) {
            return const SizedBox.shrink();
          }
          return FloatingActionButton.extended(
            heroTag: 'create_cart',
            onPressed: () => _createNewCart(cartService),
            icon: const Icon(Icons.add),
            label: const Text('New Cart'),
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: Colors.white,
          );
        },
      ),
    );
  }

  void _showRenameDialog(CartService cartService, CartModel cart) {
    final controller = TextEditingController(text: cart.number);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Rename Cart'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Enter cart name',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                cartService.renameCart(cart.id, name);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget _buildCartCard(
    BuildContext context,
    CartModel cart,
    CartService cartService,
    ThemeData theme,
  ) {
    final statusColor = cart.status == CartStatus.done
        ? Colors.green
        : cart.status == CartStatus.checklistGenerated
            ? Colors.orange
            : theme.colorScheme.primary;

    final statusLabel = cart.status == CartStatus.done
        ? 'Completed'
        : cart.status == CartStatus.checklistGenerated
            ? 'Checklist In Progress'
            : 'Adding Packages';

    final statusIcon = cart.status == CartStatus.done
        ? Icons.check_circle
        : cart.status == CartStatus.checklistGenerated
            ? Icons.fact_check
            : Icons.shopping_cart_outlined;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          if (cart.isChecklistGenerated) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ChecklistScreen(cartId: cart.id)),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   GestureDetector(
                    onTap: () => _showRenameDialog(cartService, cart),
                    child: Row(
                      children: [
                        Icon(statusIcon, color: statusColor, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          cart.number,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(Icons.edit, size: 14, color: theme.hintColor),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                        onPressed: () => _confirmDeleteCart(cartService, cart),
                        tooltip: 'Delete Cart',
                        splashRadius: 18,
                      ),
                    ],
                  ),
                ],
              ),

              const Divider(height: 20),

              // Package Count
              Text(
                '${cart.packages.length} package(s)',
                style: TextStyle(color: theme.hintColor, fontSize: 13),
              ),
              const SizedBox(height: 8),

              // Package details list
              if (cart.packages.isNotEmpty)
                ...cart.packages.map((pkg) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.colorScheme.primary.withOpacity(0.1)),
                    ),
                    child: Row(
                      children: [
                        // Package code badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            pkg.packageCode,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              fontFamily: 'monospace',
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Package name & speciality
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pkg.packageName,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.onSurface,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (pkg.speciality.isNotEmpty)
                                Text(
                                  pkg.speciality,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: theme.hintColor,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // Remove button
                        if (cart.status == CartStatus.creating)
                          InkWell(
                            onTap: () => cartService.removePackageFromCart(cart.id, pkg.packageCode),
                            borderRadius: BorderRadius.circular(20),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(Icons.close, size: 16, color: Colors.red.shade300),
                            ),
                          ),
                      ],
                    ),
                  );
                }),

              const SizedBox(height: 12),

              // Action Button
              if (cart.status == CartStatus.creating && cart.packages.isNotEmpty)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      cartService.generateChecklist(cart.id);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ChecklistScreen(cartId: cart.id)),
                      );
                    },
                    icon: const Icon(Icons.checklist, size: 18),
                    label: const Text('Generate Checklist'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),

              if (cart.status == CartStatus.checklistGenerated)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ChecklistScreen(cartId: cart.id)),
                      );
                    },
                    icon: const Icon(Icons.visibility, size: 18),
                    label: const Text('View Checklist'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),

              if (cart.status == CartStatus.done)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ChecklistScreen(cartId: cart.id)),
                      );
                    },
                    icon: Icon(Icons.check_circle, size: 18, color: Colors.green.shade700),
                    label: Text('View Completed', style: TextStyle(color: Colors.green.shade700)),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.green.shade300),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
