import 'package:flutter/material.dart';
import '../models/smart_search_result.dart';

/// A dialog that allows users to select implants and stratifications
/// for a main package before adding to cart.
class ImplantStratificationSelector extends StatefulWidget {
  final PackageResult mainPackage;
  final List<PackageResult> implantOptions;
  final List<PackageResult> stratificationOptions;
  final Function(
    PackageResult mainPackage,
    List<PackageResult> selectedImplants,
    List<PackageResult> selectedStratifications,
  ) onConfirm;
  final VoidCallback? onCancel;

  const ImplantStratificationSelector({
    Key? key,
    required this.mainPackage,
    required this.implantOptions,
    required this.stratificationOptions,
    required this.onConfirm,
    this.onCancel,
  }) : super(key: key);

  /// Show the selector as a full screen route
  static Future<void> show({
    required BuildContext context,
    required PackageResult mainPackage,
    required List<PackageResult> implantOptions,
    required List<PackageResult> stratificationOptions,
    required Function(
      PackageResult mainPackage,
      List<PackageResult> selectedImplants,
      List<PackageResult> selectedStratifications,
    ) onConfirm,
    VoidCallback? onCancel,
  }) async {
    final hasOptions = implantOptions.isNotEmpty || stratificationOptions.isNotEmpty;

    if (!hasOptions) {
      // No options available, just confirm with main package
      onConfirm(mainPackage, [], []);
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => ImplantStratificationSelector(
          mainPackage: mainPackage,
          implantOptions: implantOptions,
          stratificationOptions: stratificationOptions,
          onConfirm: onConfirm,
          onCancel: onCancel,
        ),
      ),
    );
  }

  @override
  State<ImplantStratificationSelector> createState() =>
      _ImplantStratificationSelectorState();
}

class _ImplantStratificationSelectorState
    extends State<ImplantStratificationSelector> {
  final Set<String> _selectedImplantCodes = {};
  final Set<String> _selectedStratificationCodes = {};
  final Map<String, int> _stratificationDays = {};
  final Set<String> _expandedDescriptions = {};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasImplants = widget.implantOptions.isNotEmpty;
    final hasStratifications = widget.stratificationOptions.isNotEmpty;

    return WillPopScope(
      onWillPop: () async {
        widget.onCancel?.call();
        return true;
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          leading: IconButton(
            onPressed: () {
              Navigator.pop(context);
              widget.onCancel?.call();
            },
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
          ),
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Package Options',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                'Select implants and stratifications',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: _buildMainPackageSummary(theme, isDark),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasImplants) ...[
                      const SizedBox(height: 10),
                      _buildSectionHeader(
                        theme,
                        isDark,
                        'Implant Options',
                        Icons.hardware,
                        Colors.orange,
                        widget.implantOptions.length,
                      ),
                      const SizedBox(height: 8),
                      ..._buildSelectionCards(
                        widget.implantOptions,
                        _selectedImplantCodes,
                        Colors.orange,
                        isImplant: true,
                      ),
                    ],
                    if (hasStratifications) ...[
                      const SizedBox(height: 12),
                      _buildSectionHeader(
                        theme,
                        isDark,
                        'Add On Stratification (If Any)',
                        Icons.layers,
                        const Color(0xFF7C3AED),
                        widget.stratificationOptions.length,
                      ),
                      const SizedBox(height: 8),
                      ..._buildSelectionCards(
                        widget.stratificationOptions,
                        _selectedStratificationCodes,
                        const Color(0xFF7C3AED),
                        isImplant: false,
                      ),
                    ],
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            _buildBottomActionBar(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildMainPackageSummary(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.green.withValues(alpha: 0.12) : Colors.green.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.green.withValues(alpha: 0.25) : Colors.green.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'PRIMARY',
              style: TextStyle(
                color: isDark ? const Color(0xFF4ADE80) : Colors.green,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.mainPackage.packageCode,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  widget.mainPackage.packageName.split('\n').first,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Text(
            widget.mainPackage.rate == 0 ? '₹____' : '₹${widget.mainPackage.rate.toStringAsFixed(0)}',
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.green,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    ThemeData theme,
    bool isDark,
    String title,
    IconData icon,
    Color color,
    int count,
  ) {
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : theme.textTheme.titleMedium?.color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count options',
                  style: TextStyle(
                    fontSize: 11,
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () {
            setState(() {
              if (icon == Icons.hardware) {
                _selectedImplantCodes.clear();
              } else {
                _selectedStratificationCodes.clear();
                _stratificationDays.clear();
              }
            });
          },
          child: const Text('Clear'),
        ),
      ],
    );
  }

  List<Widget> _buildSelectionCards(
    List<PackageResult> options,
    Set<String> selectedCodes,
    Color accentColor, {
    required bool isImplant,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return options.map((option) {
      final isSelected = selectedCodes.contains(option.packageCode);

      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: InkWell(
          onTap: isSelected ? null : () {
            setState(() {
              selectedCodes.clear(); // Enforce single selection
              if (!isImplant) _stratificationDays.clear();
              selectedCodes.add(option.packageCode);
              if (!isImplant) _stratificationDays[option.packageCode] = 1;
            });
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected
                  ? accentColor.withValues(alpha: 0.12)
                  : Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? accentColor
                    : Colors.grey.withValues(alpha: 0.3),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                // Radio Button
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.transparent,
                    border: Border.all(
                      color: isSelected ? accentColor : Colors.grey.shade500,
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? Center(
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: accentColor,
                            ),
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),

                // Package details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              option.packageCode,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Builder(
                        builder: (context) {
                          final isExpanded = _expandedDescriptions.contains(option.packageCode);
                          final hasImplantType = option.implantType != null && option.implantType!.isNotEmpty;
                          final bool isLongName = option.packageName.length > 50;
                          final bool isLongType = hasImplantType && option.implantType!.length > 60;
                          final bool isLong = isLongName || isLongType;
                          
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                option.packageName.split('\n').first,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: isExpanded ? null : 2,
                                overflow: isExpanded ? null : TextOverflow.ellipsis,
                              ),
                              if (hasImplantType) ...[
                                const SizedBox(height: 4),
                                Text(
                                  option.implantType!,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: isSelected 
                                        ? (isDark ? Colors.white.withValues(alpha: 0.9) : Colors.black.withValues(alpha: 0.7))
                                        : (isDark ? Colors.white.withValues(alpha: 0.7) : Colors.grey[700]),
                                    fontStyle: FontStyle.italic,
                                    height: 1.3,
                                  ),
                                  maxLines: isExpanded ? null : 2,
                                  overflow: isExpanded ? null : TextOverflow.ellipsis,
                                ),
                              ],
                              if (isLong)
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      if (isExpanded) {
                                        _expandedDescriptions.remove(option.packageCode);
                                      } else {
                                        _expandedDescriptions.add(option.packageCode);
                                      }
                                    });
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 6, bottom: 2, right: 8),
                                    child: Text(
                                      isExpanded ? 'Show less' : 'Read more',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: accentColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        }
                      ),
                      if (option.maxQuantity != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Max quantity: ${option.maxQuantity}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                      if (!isImplant && isSelected) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text(
                              'Number of days:',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.grey[700],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              height: 28,
                              decoration: BoxDecoration(
                                color: Theme.of(context).scaffoldBackgroundColor,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.grey.withValues(alpha: 0.4)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  InkWell(
                                    onTap: () {
                                      final current = _stratificationDays[option.packageCode] ?? 1;
                                      if (current > 1) {
                                        setState(() {
                                          _stratificationDays[option.packageCode] = current - 1;
                                        });
                                      }
                                    },
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 10),
                                      child: Icon(Icons.remove, size: 14),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    constraints: const BoxConstraints(minWidth: 20),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '${_stratificationDays[option.packageCode] ?? 1}',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () {
                                      final current = _stratificationDays[option.packageCode] ?? 1;
                                      setState(() {
                                        _stratificationDays[option.packageCode] = current + 1;
                                      });
                                    },
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 10),
                                      child: Icon(Icons.add, size: 14),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(width: 8),
                // Rate
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 64, maxWidth: 86),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        option.rate == 0
                            ? '₹____'
                            : '₹${(option.rate * (!isImplant && isSelected ? (_stratificationDays[option.packageCode] ?? 1) : 1)).toStringAsFixed(0)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (!isImplant && isSelected && (_stratificationDays[option.packageCode] ?? 1) > 1)
                        Text(
                          '₹${option.rate.toStringAsFixed(0)} / day',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.grey[500],
                            fontSize: 9,
                          ),
                        )
                      else if (option.maxQuantity != null && option.maxQuantity! > 1)
                        Text(
                          'per unit',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.grey[500],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }).toList();
  }

  Widget _buildBottomActionBar(ThemeData theme) {
    final selectedImplants = widget.implantOptions
        .where((o) => _selectedImplantCodes.contains(o.packageCode))
        .toList();
    final selectedStratifications = widget.stratificationOptions
        .where((o) => _selectedStratificationCodes.contains(o.packageCode))
        .toList();

    final implantTotal = selectedImplants.fold<double>(
      0,
      (sum, item) => sum + item.rate,
    );
    final stratTotal = selectedStratifications.fold<double>(
      0,
      (sum, item) => sum + (item.rate * (_stratificationDays[item.packageCode] ?? 1)),
    );
    final grandTotal = widget.mainPackage.rate + implantTotal + stratTotal;

    final totalSelections = selectedImplants.length + selectedStratifications.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Selection summary
            if (totalSelections > 0) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$totalSelections option${totalSelections == 1 ? '' : 's'} selected',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                  if (implantTotal > 0 || stratTotal > 0)
                    Text(
                      '+₹${(implantTotal + stratTotal).toStringAsFixed(0)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
            ],

            // Total and action buttons
            Row(
              children: [
                // Total cost
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Package Cost',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                      Text(
                        grandTotal == 0 ? '₹____' : '₹${grandTotal.toStringAsFixed(0)}',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // Confirm button
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    
                    // Adjust stratification rates and names based on selected days
                    final adjustedStratifications = selectedStratifications.map((s) {
                      final days = _stratificationDays[s.packageCode] ?? 1;
                      if (days > 1) {
                        return s.copyWith(
                          rate: s.rate * days,
                          packageName: '${s.packageName} ($days Days)',
                        );
                      }
                      return s;
                    }).toList();

                    widget.onConfirm(
                      widget.mainPackage,
                      selectedImplants,
                      adjustedStratifications,
                    );
                  },
                  icon: Icon(
                    (selectedImplants.isNotEmpty || selectedStratifications.isNotEmpty) 
                        ? Icons.check_circle 
                        : Icons.keyboard_double_arrow_right_rounded, 
                    size: 20
                  ),
                  label: Text(
                    (selectedImplants.isNotEmpty || selectedStratifications.isNotEmpty) 
                        ? 'Confirm Selection' 
                        : 'Skip / No Add-ons'
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: (selectedImplants.isNotEmpty || selectedStratifications.isNotEmpty) 
                        ? theme.colorScheme.primary
                        : Colors.grey[700],
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.withValues(alpha: 0.12),
                    disabledForegroundColor: Colors.grey.withValues(alpha: 0.38),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
