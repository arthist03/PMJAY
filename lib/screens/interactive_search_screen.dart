import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/interactive_search_service.dart';
import '../services/cart_service.dart';
import '../models/medical_package.dart';

enum _ManualSelectionMode { main, addon }

class InteractiveSearchScreen extends StatefulWidget {
  final String initialQuery;
  final String? procedure;
  final String? disease;
  final List<String>? symptoms;

  const InteractiveSearchScreen({
    Key? key,
    required this.initialQuery,
    this.procedure,
    this.disease,
    this.symptoms,
  }) : super(key: key);

  @override
  State<InteractiveSearchScreen> createState() => _InteractiveSearchScreenState();
}

class _InteractiveSearchScreenState extends State<InteractiveSearchScreen> {
  late InteractiveSearchService _service;
  bool _initialized = false;
  List<MedicalPackage> _manualSearchPool = [];
  bool _manualSearchLoaded = false;

  @override
  void initState() {
    super.initState();
    _service = InteractiveSearchService(
      apiBaseUrl: 'https://linked-stages-revision-demonstrate.trycloudflare.com',
    );
    _startSearch();
  }

  Future<void> _startSearch() async {
    final success = await _service.startSearch(
      query: widget.initialQuery,
      procedure: widget.procedure,
      disease: widget.disease,
      symptoms: widget.symptoms ?? [],
    );

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${_service.error}')),
      );
    }

    setState(() => _initialized = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return Scaffold(
        appBar: AppBar(title: const Text('Interactive Smart Search')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return ChangeNotifierProvider.value(
      value: _service,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Smart Package Selection'),
          elevation: 0,
        ),
        body: Consumer<InteractiveSearchService>(
          builder: (context, service, _) {
            if (service.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (service.finalRecommendation != null) {
              return _buildFinalRecommendation(context, service.finalRecommendation!);
            }

            if (service.currentStep == null) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Error: ${service.error ?? 'Unknown error'}'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Go Back'),
                    ),
                  ],
                ),
              );
            }

            return _buildStepFlow(context, service);
          },
        ),
      ),
    );
  }

  Widget _buildStepFlow(BuildContext context, InteractiveSearchService service) {
    final step = service.currentStep!;
    final progress = (step.stepNumber) / (service.parsedTerms.length + 3).toDouble();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Progress indicator
          if (progress > 0)
            LinearProgressIndicator(
              value: progress.clamp(0, 1),
              minHeight: 4,
            ),

          // Step header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Step counter
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Step ${step.stepNumber}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey,
                      ),
                    ),
                    Text(
                      '${step.stepNumber} of ${service.parsedTerms.length + 2}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Step title
                Text(
                  step.stepName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),

                // Step description
                Text(
                  step.description,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),

          // Options list
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                if (service.currentOptions.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'No options were returned for this step. Please go back and try a different selection.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  )
                else
                  for (int i = 0; i < service.currentOptions.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildOptionCard(context, service, service.currentOptions[i]),
                    ),
              ],
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildOptionCard(
    BuildContext context,
    InteractiveSearchService service,
    SearchOption option,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: service.isLoading
          ? null
          : () => _selectOption(context, service, option.id),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: isDark ? Colors.grey[900] : Colors.white,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
              width: 1,
            ),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Main label
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      option.label,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (option.rate != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.green, width: 0.5),
                      ),
                      child: Text(
                        '₹${option.rate!.toStringAsFixed(0)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.green,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 8),

              // Description
              Text(
                option.description,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                  height: 1.4,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              // Meta information
              if (option.specialty != null || option.reasoning != null) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (option.specialty != null)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            option.specialty!,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Colors.blue,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    if (option.reasoning != null)
                      SizedBox(
                        width: MediaQuery.of(context).size.width - 96,
                        child: Text(
                          option.reasoning!,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.amber,
                            fontStyle: FontStyle.italic,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFinalRecommendation(
    BuildContext context,
    FinalPackageRecommendation recommendation,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with approval status
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.green[700]!, Colors.green[500]!],
              ),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '✓ Recommendations Ready',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Main package
          if (recommendation.mainPackage != null) ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: _buildPackageCard(
                context,
                'PRIMARY PACKAGE',
                recommendation.mainPackage!,
                Colors.green,
              ),
            ),
          ],

          // Implant
          if (recommendation.implantPackage != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildPackageCard(
                context,
                'IMPLANT',
                recommendation.implantPackage!,
                Colors.orange,
              ),
            ),
            const SizedBox(height: 8),
          ],

          // Add-ons
          if (recommendation.addonPackages.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add-On Packages (${recommendation.addonPackages.length})',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (var addon in recommendation.addonPackages)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _buildPackageCard(
                        context,
                        'ADD-ON',
                        addon,
                        Colors.blue,
                      ),
                    ),
                ],
              ),
            ),
          ],

          // Violations
          if (recommendation.blockedRules.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.red, width: 2),
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.red.withOpacity(0.05),
                ),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.warning, color: Colors.red, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Rule Violations',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (var violation in recommendation.blockedRules)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '• $violation',
                          style: TextStyle(
                            color: Colors.red[700],
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],

          // Total cost summary
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[900] : Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'Total Package Cost',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '₹${recommendation.totalCost.toStringAsFixed(0)}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Action buttons
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      _service.reset();
                      Navigator.pop(context);
                    },
                    child: const Text('Start Over'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _useSelection(context, recommendation),
                    child: const Text('Use This Selection'),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildPackageCard(
    BuildContext context,
    String label,
    Map<String, dynamic> package,
    Color accentColor,
  ) {
    num packageRate = 0;
    final rawRate = package['rate'] ?? package['RATE'] ?? package['Rate'];
    if (rawRate is num) {
      packageRate = rawRate;
    } else if (rawRate is String) {
      packageRate = num.tryParse(rawRate.replaceAll(',', '').trim()) ?? 0;
    }

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '₹$packageRate',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              package['name'] ?? package['code'] ?? 'Unknown',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (package['specialty'] != null) ...[
              const SizedBox(height: 6),
              Text(
                'Specialty: ${package['specialty']}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.grey,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _selectOption(
    BuildContext context,
    InteractiveSearchService service,
    String optionId,
  ) async {
    Map<String, dynamic>? manualPackagePayload;
    if (optionId.startsWith('manual_add')) {
      final manualMode = optionId.contains('addon')
          ? _ManualSelectionMode.addon
          : _ManualSelectionMode.main;
      final selected = await _pickPackageManually(context, mode: manualMode);
      if (selected == null) {
        return;
      }
      if (!_isValidManualPackage(selected)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please select a valid package with code and name.'),
            ),
          );
        }
        return;
      }
      manualPackagePayload = {
        'code': selected.packageCode,
        'name': selected.packageName,
        'rate': selected.rate,
        'specialty': selected.speciality,
      };
    }

    final success = await service.submitSelection(
      optionId,
      manualPackage: manualPackagePayload,
    );

    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${service.error}')),
      );
    }
  }

  bool _isAddonPackage(MedicalPackage pkg) {
    final category = pkg.packageCategory.toLowerCase();
    final name = pkg.packageName.toLowerCase();
    return category.contains('add-on') ||
        category.contains('add on') ||
        name.contains('add-on') ||
        name.contains('add - on');
  }

  bool _isValidManualPackage(MedicalPackage pkg) {
    return pkg.packageCode.trim().isNotEmpty && pkg.packageName.trim().isNotEmpty;
  }

  List<MedicalPackage> _manualCandidatesForMode(_ManualSelectionMode mode) {
    final valid = _manualSearchPool.where(_isValidManualPackage).toList();
    final scoped = mode == _ManualSelectionMode.addon
        ? valid.where(_isAddonPackage).toList()
        : valid.where((pkg) => !_isAddonPackage(pkg)).toList();
    return scoped.isNotEmpty ? scoped : valid;
  }

  Future<void> _ensureManualSearchPoolLoaded() async {
    if (_manualSearchLoaded) return;

    Future<List<MedicalPackage>> parseAsset(String path) async {
      final raw = await rootBundle.loadString(path);
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final out = <MedicalPackage>[];
      for (final row in decoded) {
        if (row is Map<String, dynamic>) {
          try {
            out.add(MedicalPackage.fromJson(row));
          } catch (_) {
            // Ignore malformed rows.
          }
        }
      }
      return out;
    }

    final combined = <MedicalPackage>[];
    combined.addAll(await parseAsset('assets/maa_packages.json'));
    combined.addAll(await parseAsset('assets/maa_robotic_surgeries.json'));

    final dedup = <String, MedicalPackage>{};
    for (final pkg in combined) {
      final code = pkg.packageCode.trim();
      if (code.isNotEmpty) {
        dedup[code] = pkg;
      }
    }

    _manualSearchPool = dedup.values.toList();
    _manualSearchLoaded = true;
  }

  Future<MedicalPackage?> _pickPackageManually(
    BuildContext context, {
    required _ManualSelectionMode mode,
  }) async {
    await _ensureManualSearchPoolLoaded();
    if (!mounted) return null;

    final controller = TextEditingController();
    final allCandidates = _manualSearchPool.where(_isValidManualPackage).toList();
    final scopedCandidates = _manualCandidatesForMode(mode);
    bool showAll = false;
    List<MedicalPackage> filtered = scopedCandidates.take(80).toList();

    return showModalBottomSheet<MedicalPackage>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            void applyFilter(String query) {
              final q = query.trim().toLowerCase();
              final source = showAll ? allCandidates : scopedCandidates;
              if (q.isEmpty) {
                filtered = source.take(80).toList();
              } else {
                filtered = source.where((pkg) {
                  final hay = '${pkg.packageCode} ${pkg.packageName} ${pkg.speciality}'.toLowerCase();
                  return hay.contains(q);
                }).take(80).toList();
              }
              setDialogState(() {});
            }

            final title = mode == _ManualSelectionMode.addon
                ? 'Select Add-on Manually'
                : 'Select Main Package Manually';

            return SafeArea(
              child: Container(
                height: MediaQuery.of(dialogContext).size.height * 0.88,
                decoration: BoxDecoration(
                  color: Theme.of(dialogContext).scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: Theme.of(dialogContext).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Showing relevant results first. Use "Show all" if needed.',
                                  style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        controller: controller,
                        decoration: const InputDecoration(
                          hintText: 'Search code, name, specialty',
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(),
                        ),
                        onChanged: applyFilter,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text('Relevant only'),
                            selected: !showAll,
                            onSelected: (_) {
                              showAll = false;
                              applyFilter(controller.text);
                            },
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Show all'),
                            selected: showAll,
                            onSelected: (_) {
                              showAll = true;
                              applyFilter(controller.text);
                            },
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(child: Text('No matching packages found'))
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final pkg = filtered[index];
                                final isAddon = _isAddonPackage(pkg);
                                return Material(
                                  color: Theme.of(dialogContext).cardColor,
                                  borderRadius: BorderRadius.circular(12),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => Navigator.of(dialogContext).pop(pkg),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '[${pkg.packageCode}]',
                                                  style: Theme.of(dialogContext).textTheme.labelMedium?.copyWith(
                                                    color: Colors.blue,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  pkg.packageName,
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  pkg.speciality,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                                                    color: Colors.grey[600],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                '₹${pkg.rate.toStringAsFixed(0)}',
                                                style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                                                  color: Colors.green,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: (isAddon ? Colors.orange : Colors.blue).withOpacity(0.12),
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  isAddon ? 'ADD-ON' : 'MAIN',
                                                  style: Theme.of(dialogContext).textTheme.labelSmall?.copyWith(
                                                    color: isAddon ? Colors.orange[800] : Colors.blue[800],
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _useSelection(
    BuildContext context,
    FinalPackageRecommendation recommendation,
  ) async {
    final cartService = context.read<CartService>();

    final packagesToSave = <MedicalPackage>[];
    if (recommendation.mainPackage != null) {
      packagesToSave.add(_toMedicalPackage(recommendation.mainPackage!));
    }
    if (recommendation.implantPackage != null) {
      packagesToSave.add(_toMedicalPackage(recommendation.implantPackage!));
    }
    for (final addon in recommendation.addonPackages) {
      packagesToSave.add(_toMedicalPackage(addon));
    }

    int addedCount = 0;
    for (final pkg in packagesToSave) {
      final added = await cartService.addPackageToCart(pkg);
      if (added) addedCount++;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$addedCount package(s) saved to Package List')),
    );

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  MedicalPackage _toMedicalPackage(Map<String, dynamic> pkg) {
    num parseRate(dynamic value) {
      if (value is num) return value;
      if (value is String) {
        return num.tryParse(value.replaceAll(',', '').trim()) ?? 0;
      }
      return 0;
    }

    return MedicalPackage.fromJson({
      'SR NO': '',
      'PACKAGE CATEGORY': (pkg['package_category'] ?? 'Interactive Selection').toString(),
      'SPECIALITY': (pkg['specialty'] ?? '').toString(),
      'PACKAGE CODE': (pkg['code'] ?? '').toString(),
      'PACKAGE NAME': (pkg['name'] ?? pkg['label'] ?? 'Selected Package').toString(),
      'RATE': parseRate(pkg['rate'] ?? pkg['RATE']),
      'GOVT RESERVE': 'NO',
      'IMPLANT': 'NO IMPLANT',
      'STRATIFICATION PACKAGE': '',
      'PRE AUTH DOCUMENT': (pkg['pre_auth_document'] ?? pkg['preAuthDocument'] ?? '').toString(),
      'CLAIM DOCUMENT': (pkg['claim_document'] ?? pkg['claimDocument'] ?? '').toString(),
    });
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }
}
