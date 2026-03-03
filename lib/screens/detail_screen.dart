import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:animate_do/animate_do.dart';
import '../models/medical_package.dart';
import '../utils/animations.dart';
import '../widgets/custom_snackbar.dart';
import 'package:provider/provider.dart';
import '../services/data_service.dart';
import '../services/cart_service.dart';

class DetailScreen extends StatelessWidget {
  final MedicalPackage package;

  const DetailScreen({super.key, required this.package});

  void _copyToClipboard(BuildContext context) {
    final text = _getPackageAsText();
    Clipboard.setData(ClipboardData(text: text));
    Clipboard.setData(ClipboardData(text: text));
    CustomSnackBar.show(context, 'Copied to clipboard'); // Correct call
  }

  void _sharePackage(BuildContext context) {
    final text = _getPackageAsText();
    Share.share(text, subject: 'MAA-YOJANA Package: ${package.packageCode}');
  }

  String _getPackageAsText() {
    return '''
MAA-YOJANA Package Details
--------------------------
Code: ${package.packageCode}
Name: ${package.packageName}
Rate: ₹${package.rate}
Category: ${package.packageCategory}
Speciality: ${package.speciality}
Govt Reserve: ${package.govtReserve}
Implant: ${package.implant}
Stratification: ${package.packageStratification}
--------------------------
Pre-Auth Docs:
${package.preAuthDocument}

Claim Docs:
${package.claimDocument}
''';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          package.packageCode,
          style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'monospace'),
        ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        foregroundColor: theme.appBarTheme.foregroundColor,
        actions: [
          Consumer<DataService>(
            builder: (context, dataService, _) {
              final isFav = dataService.isFavorite(package.packageCode);
              return IconButton(
                icon: Icon(
                  isFav ? Icons.favorite : Icons.favorite_border,
                  color: isFav ? Colors.red : null,
                ),
                tooltip: isFav ? 'Remove from favorites' : 'Add to favorites',
                onPressed: () {
                  dataService.toggleFavorite(package.packageCode);
                  CustomSnackBar.show(
                    context, 
                    isFav ? 'Removed from favorites' : 'Added to favorites'
                  );
                },
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.copy),
            tooltip: 'Copy details',
            onPressed: () => _copyToClipboard(context),
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share details',
            onPressed: () => _sharePackage(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),

        child: Column(
          children: [
            FadeInUp(duration: const Duration(milliseconds: 300), delay: const Duration(milliseconds: 0), child: _buildHeroHeader(context, theme)),
            const SizedBox(height: 12),
            FadeInUp(duration: const Duration(milliseconds: 300), delay: const Duration(milliseconds: 100), child: _buildInfoCard(context, theme)),
            const SizedBox(height: 12),
            if (package.implant.isNotEmpty && package.implant.toUpperCase() != 'NO IMPLANT' && package.implant.toUpperCase() != 'NO')
              FadeInUp(
                duration: const Duration(milliseconds: 300), 
                delay: const Duration(milliseconds: 150), 
                child: _buildPlainTextCard(context, '🔩 Implant Package', package.implant, theme)
              ),
            if (package.packageStratification.isNotEmpty && package.packageStratification.toUpperCase() != 'NO STRATIFICATION')
              ...[const SizedBox(height: 12),
              FadeInUp(
                duration: const Duration(milliseconds: 300), 
                delay: const Duration(milliseconds: 150), 
                child: _buildPlainTextCard(context, '📊 Stratification', package.packageStratification, theme)
              )],
            const SizedBox(height: 12),
            FadeInUp(
              duration: const Duration(milliseconds: 300), 
              delay: const Duration(milliseconds: 200), 
              child: _buildDocumentsCard(context, '📋 Pre-Authorization Documents', package.preAuthDocument, theme.cardColor, theme)
            ),
            const SizedBox(height: 12),
            FadeInUp(
              duration: const Duration(milliseconds: 300), 
              delay: const Duration(milliseconds: 300), 
              child: _buildDocumentsCard(context, '📋 Claim Documents', package.claimDocument, theme.cardColor, theme)
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
      floatingActionButton: Consumer<CartService>(
        builder: (context, cartService, _) {
          final activeCart = cartService.activeCart;
          final isAlreadyInList = activeCart != null &&
              activeCart.packages.any((p) => p.packageCode == package.packageCode);
          return FloatingActionButton.extended(
            heroTag: 'add_to_list',
            onPressed: isAlreadyInList
                ? null
                : () async {
                    final added = await cartService.addPackageToCart(package);
                    if (context.mounted) {
                      final cart = cartService.activeCart;
                      CustomSnackBar.show(
                        context,
                        added ? 'Added to ${cart?.number ?? "Package List"}' : 'Already in list',
                      );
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

  Widget _buildHeroHeader(BuildContext context, ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: theme.brightness == Brightness.dark ? [] : [
           BoxShadow(color: theme.shadowColor.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2)),
        ],
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Hero(
            tag: 'code_${package.packageCode}', // Must match tag in HomeScreen
            child: Material(
              color: Colors.transparent,
              child: Row(
                children: [
                  Text(
                    package.packageCode,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.copy, size: 18),
                    color: theme.colorScheme.primary.withOpacity(0.6),
                    tooltip: 'Copy Code',
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: package.packageCode));
                      CustomSnackBar.show(context, 'Package code copied');
                    },
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Builder(
            builder: (context) {
              final nameParts = package.packageName.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
              if (nameParts.isEmpty) return const SizedBox.shrink();
              
              final title = nameParts.first;
              String? footerText;
              if (nameParts.length > 1 && nameParts.last.startsWith('[') && nameParts.last.endsWith(']')) {
                 footerText = nameParts.removeLast();
              }
              
              final descLines = nameParts.length > 1 ? nameParts.sublist(1) : <String>[];
                
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (descLines.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ...descLines.asMap().entries.map((entry) {
                      final isLast = entry.key == descLines.length - 1;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4.0),
                        child: Text(
                          '• ${entry.value}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 15,
                            height: 1.5,
                            fontWeight: isLast ? FontWeight.bold : FontWeight.normal,
                            color: theme.colorScheme.onBackground.withOpacity(isLast ? 1.0 : 0.8),
                          ),
                        ),
                      );
                    }),
                  ],
                  if (footerText != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      footerText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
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
          Divider(color: theme.dividerColor),
          const SizedBox(height: 16),
          Text(
            '₹ ${package.rate}',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 16),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ZoomIn(duration: const Duration(milliseconds: 400), delay: const Duration(milliseconds: 400), child: _buildBadge('CATEGORY', package.packageCategory, Colors.blueGrey, theme)),
              ZoomIn(
                  duration: const Duration(milliseconds: 400), 
                  delay: const Duration(milliseconds: 500), 
                  child: _buildBadge(
                    'GOVT RESERVE: ${package.govtReserve}', 
                    package.govtReserve, 
                    package.govtReserve == 'YES' ? const Color(0xFF009C46) : const Color(0xFFD90000),
                    theme
                  )
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context, ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: theme.brightness == Brightness.dark ? [] : [
          BoxShadow(color: theme.shadowColor.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2)),
        ],
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        children: [
          _buildInfoRow(context, 'Speciality', package.speciality, theme),
          Divider(height: 24, color: theme.dividerColor),
          _buildInfoRow(context, 'SR No', package.srNo, theme),
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value, ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label.toUpperCase(),
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: theme.textTheme.bodySmall?.color),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyLarge,
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentsCard(BuildContext context, String title, String content, Color bgColor, ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: theme.brightness == Brightness.dark ? [] : [
          BoxShadow(color: theme.shadowColor.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2)),
        ],
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color),
              ),
              IconButton(
                icon: Icon(Icons.copy, size: 16, color: theme.disabledColor),
                onPressed: () {
                  if (content.trim().isNotEmpty) {
                    final numberedText = content.split('\n')
                      .where((e) => e.trim().isNotEmpty)
                      .toList()
                      .asMap()
                      .entries
                      .map((e) => '${e.key + 1}. ${e.value.trim()}')
                      .join('\n');
                    Clipboard.setData(ClipboardData(text: numberedText));
                    CustomSnackBar.show(context, 'Documents copied');
                  }
                },
                tooltip: 'Copy documents',
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (content.trim().isEmpty)
            Text(
              'No documents specified',
              style: TextStyle(fontSize: 14, color: theme.textTheme.bodySmall?.color, fontStyle: FontStyle.italic),
            )
          else
            _buildBeautifulNumberedList(content.trim(), theme),
        ],
      ),
    );
  }

  Widget _buildBeautifulNumberedList(String content, ThemeData theme) {
    final items = content.split('\n').map((e) {
      // Strip any leading bullet characters (•, -, *, etc.)
      var cleaned = e.trim();
      cleaned = cleaned.replaceFirst(RegExp(r'^[^a-zA-Z0-9\(\[\{\<"]+'), '').trim();
      return cleaned;
    }).where((e) => e.isNotEmpty).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items.asMap().entries.map((entry) {
        final index = entry.key + 1;
        final text = entry.value;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                margin: const EdgeInsets.only(top: 2, right: 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                  border: Border.all(color: theme.colorScheme.primary.withOpacity(0.3)),
                ),
                child: Center(
                  child: Text(
                    '$index',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 14, 
                    height: 1.5, 
                    color: theme.textTheme.bodyLarge?.color,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPlainTextCard(BuildContext context, String title, String content, ThemeData theme) {
    // Split by newlines and clean up
    final lines = content.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: theme.brightness == Brightness.dark ? [] : [
          BoxShadow(color: theme.shadowColor.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2)),
        ],
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color),
          ),
          const SizedBox(height: 12),
          if (lines.isEmpty)
            Text(
              'Not specified',
              style: TextStyle(fontSize: 14, color: theme.textTheme.bodySmall?.color, fontStyle: FontStyle.italic),
            )
          else
            ...lines.map((line) => Padding(
              padding: const EdgeInsets.only(bottom: 6.0),
              child: Text(
                line,
                style: TextStyle(fontSize: 13, height: 1.5, color: theme.textTheme.bodyLarge?.color),
              ),
            )),
        ],
      ),
    );
  }

  Widget _buildBadge(String label, String valueToCheck, Color color, ThemeData theme) {
    bool isOutlined = false;
    Color displayColor = color;
    
    // Adjust colors for dark mode if needed, effectively
    if (theme.brightness == Brightness.dark) {
       if (color == Colors.blueGrey) displayColor = Colors.blueGrey.shade200;
       // Keep Red and Green vibrant but maybe slightly pastel?
    }

    Color textColor = Colors.white;

    if (label.startsWith('GOVT RESERVE') || label.startsWith('IMPLANT')) {
       if (valueToCheck == 'NO' || valueToCheck == 'No') {
         displayColor = theme.colorScheme.error; // Red
         isOutlined = true;
         textColor = theme.colorScheme.error;
       } else {
         displayColor = theme.colorScheme.secondary; // Green
         textColor = Colors.white; 
       }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isOutlined ? Colors.transparent : displayColor,
        borderRadius: BorderRadius.circular(16),
        border: isOutlined ? Border.all(color: displayColor) : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11, 
          fontWeight: FontWeight.bold, 
          color: textColor
        ),
      ),
    );
  }
}
