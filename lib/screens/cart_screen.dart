import '../utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import '../services/cart_service.dart';
import '../services/funnel_analytics_service.dart';
import '../models/cart_item_model.dart';
import '../models/medical_package.dart';
import 'checklist_screen.dart';
import 'home_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  @override
  void initState() {
    super.initState();
    FunnelAnalyticsService.trackScreenView('cart');
    final cartService = context.read<CartService>();
    if (!cartService.isLoaded) {
      cartService.loadCarts();
    }
  }

  void _confirmDeleteCart(CartService cartService, CartModel cart) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Package List?'),
        content: Text('Are you sure you want to delete "${cart.number}"?'),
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

  void _showRenameDialog(CartService cartService, CartModel cart) {
    final controller = TextEditingController(text: cart.number);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Rename Package List'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Enter list name',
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const HomeScreen()),
                (route) => false,
              );
            }
          },
        ),
        title: Text('My Package Lists', style: TextStyle(fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface)),
        centerTitle: true,
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
      body: ResponsiveContent(
        child: Consumer<CartService>(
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
                      'No package lists for today',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Add a package from the home screen\nand a list will be created automatically!',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: 200,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          } else {
                            Navigator.of(context).pushAndRemoveUntil(
                              MaterialPageRoute(builder: (_) => const HomeScreen()),
                              (route) => false,
                            );
                          }
                        },
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: const Text('Go Back', style: TextStyle(fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Today's Lists (${carts.length})",
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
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
            : Icons.playlist_add;

    final totalPrice = cartService.getTotalPrice(cart);
    final hasZeroPrice = cartService.hasZeroPricePackage(cart);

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
              // Top Row — Name + Status + Delete
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _showRenameDialog(cartService, cart),
                      child: Row(
                        children: [
                          Icon(statusIcon, color: statusColor, size: 22),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              cart.number,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: theme.colorScheme.onSurface,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.edit, size: 14, color: theme.hintColor),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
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
                        tooltip: 'Delete',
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

              // Package details — grouped by searchTerm when available
              if (cart.packages.isNotEmpty)
                ..._buildGroupedPackageWidgets(cart, cartService, theme),

              // Zero price warning
              if (hasZeroPrice && cart.packages.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 4),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, size: 16, color: Colors.amber.shade700),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Some packages show ₹____ — please check Package Stratification for actual rates.',
                          style: TextStyle(fontSize: 11, color: Colors.amber.shade700, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),

              // Total price
              if (cart.packages.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Package Value',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        totalPrice == 0 ? '₹____' : '₹${totalPrice.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 12),

              // Actions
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

  /// Groups packages by searchTerm and builds widgets with term headers.
  List<Widget> _buildGroupedPackageWidgets(
    CartModel cart,
    CartService cartService,
    ThemeData theme,
  ) {
    // Separate packages into term-grouped and ungrouped
    final grouped = <String, List<MedicalPackage>>{};
    final ungrouped = <MedicalPackage>[];
    for (final pkg in cart.packages) {
      if (pkg.searchTerm.isNotEmpty) {
        grouped.putIfAbsent(pkg.searchTerm, () => []).add(pkg);
      } else {
        ungrouped.add(pkg);
      }
    }

    final widgets = <Widget>[];

    // Render term-grouped packages with headers
    int termIndex = 0;
    for (final entry in grouped.entries) {
      termIndex++;
      widgets.add(
        Container(
          margin: EdgeInsets.only(top: termIndex > 1 ? 10.0 : 0.0, bottom: 6.0),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primary.withValues(alpha: 0.10),
                theme.colorScheme.primary.withValues(alpha: 0.03),
              ],
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.15)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Term $termIndex',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  entry.key,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${entry.value.length} pkg',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: theme.hintColor,
                ),
              ),
            ],
          ),
        ),
      );
      for (final pkg in entry.value) {
        widgets.add(_buildPackageRow(pkg, cart, cartService, theme));
      }
    }

    // Render ungrouped packages normally
    for (final pkg in ungrouped) {
      widgets.add(_buildPackageRow(pkg, cart, cartService, theme));
    }

    return widgets;
  }

  /// Builds a single package row (reused from original flat list).
  Widget _buildPackageRow(
    MedicalPackage pkg,
    CartModel cart,
    CartService cartService,
    ThemeData theme,
  ) {
    final isZero = pkg.rate == 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isZero
            ? Colors.amber.withValues(alpha: 0.08)
            : theme.colorScheme.primary.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isZero
              ? Colors.amber.withValues(alpha: 0.3)
              : theme.colorScheme.primary.withValues(alpha: 0.1),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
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
                    style: TextStyle(fontSize: 10, color: theme.hintColor),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            isZero ? '₹____' : '₹${pkg.rate.toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isZero ? Colors.amber.shade700 : Colors.green.shade700,
            ),
          ),
          if (cart.status == CartStatus.creating) ...[
            const SizedBox(width: 6),
            InkWell(
              onTap: () => cartService.removePackageFromCart(cart.id, pkg.packageCode),
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(Icons.close, size: 16, color: Colors.red.shade300),
              ),
            ),
          ],
        ],
      ),
    );
  }
} 