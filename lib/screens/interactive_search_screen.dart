import '../utils/responsive_utils.dart';
import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import '../utils/share_utils.dart';
import '../config/app_config.dart';
import '../services/interactive_search_service.dart';
import '../services/cart_service.dart';
import '../services/ai_usage_tracker_service.dart';
import '../services/auth_service.dart';
import '../services/funnel_analytics_service.dart';
import '../models/medical_package.dart';
import '../models/smart_search_result.dart';
import '../services/smart_search_service.dart';
import '../widgets/implant_stratification_selector.dart';
import '../widgets/lottie_loader.dart';
import '../widgets/smart_search_loading_widget.dart';
import '../widgets/custom_snackbar.dart';
import '../widgets/pro_locked_overlay.dart';
import 'cart_screen.dart';
import '../utils/app_logger.dart';
import '../services/interaction_intelligence_service.dart';

class _Debouncer {
  final Duration duration;
  Timer? _timer;
  _Debouncer({required this.duration});
  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(duration, action);
  }
}

/// BACKGROUND PARSING: This runs in a separate isolate via 'compute' to prevent UI freezing
List<MedicalPackage> _parseManualPackages(List<Map<String, String>> sources) {
  final out = <MedicalPackage>[];
  for (final source in sources) {
    final rawString = source['data'] ?? '';
    final listType = source['type'] ?? 'Standard';
    if (rawString.isEmpty) continue;
    
    final List<dynamic> decoded = json.decode(rawString);
    for (final row in decoded) {
      if (row is Map<String, dynamic>) {
        try {
          final parentPkg = MedicalPackage.fromJson(row, packageList: listType);
          out.add(parentPkg);
          
          if (listType == 'Standard') {
            final stratField = (row['PACKAGE STRATIFICATION'] ?? row['STRATIFICATION PACKAGE'] ?? '').toString();
            final implantField = (row['IMPLANT'] ?? row['IMPLANT PACKAGE'] ?? '').toString();
            
            void parseEmbedded(String fieldText, String type) {
              if (fieldText.isEmpty ||
                  fieldText.toUpperCase() == 'NO' ||
                  fieldText.toUpperCase() == 'NO IMPLANT' ||
                  fieldText.toUpperCase() == 'NO STRATIFICATION') return;
                  
              final items = fieldText.split(';');
              for (var item in items) {
                item = item.replaceAll('\r', ' ').replaceAll('\n', ' ').trim();
                if (item.isEmpty) continue;
                
                final parts = item.split('|').map((p) => p.trim()).toList();
                if (parts.isEmpty) continue;
                
                final firstPart = parts[0];
                final parentCode = parentPkg.packageCode.trim();
                
                final regExp = RegExp(
                  '(${RegExp.escape(parentCode)})\\s*-\\s*(STR\\d+|IMP\\d+|[A-Z0-9]+)',
                  caseSensitive: false,
                );
                final match = regExp.firstMatch(firstPart);
                String extractedCode;
                if (match != null) {
                  extractedCode = '${match.group(1)}-${match.group(2)}'.replaceAll(' ', '').toUpperCase();
                } else {
                  final matchAny = RegExp(r'([A-Z0-9\-]+(?:STR|IMP)\d+)', caseSensitive: false).firstMatch(firstPart);
                  if (matchAny != null) {
                    extractedCode = matchAny.group(1)!.toUpperCase();
                  } else {
                    extractedCode = firstPart.split(' ').first.trim();
                  }
                }
                extractedCode = extractedCode.replaceAll(RegExp(r'^[- ]+|[- ]+$'), '').replaceAll(' ', '');
                if (extractedCode.isEmpty) continue;
                
                var cleanFirst = firstPart;
                if (match != null) {
                  cleanFirst = firstPart.substring(match.end).replaceAll(RegExp(r'^[- ]+|[- ]+$'), '').trim();
                } else if (cleanFirst.contains(extractedCode)) {
                  cleanFirst = cleanFirst.replaceAll(extractedCode, '').replaceAll(RegExp(r'^[- ]+|[- ]+$'), '').trim();
                }
                
                final names = <String>[];
                if (cleanFirst.isNotEmpty) names.add(cleanFirst);
                if (parts.length > 1 && parts[1].isNotEmpty) names.add(parts[1]);
                final name = names.isNotEmpty ? names.join(' - ') : firstPart;
                
                double rate = 0.0;
                final rateMatch = RegExp(r'\(RATE\s*:\s*([\d\.]+)\)', caseSensitive: false).firstMatch(item);
                if (rateMatch != null) {
                  rate = double.tryParse(rateMatch.group(1) ?? '') ?? 0.0;
                } else {
                  final rateMatch2 = RegExp(r'RATE\s*:\s*([\d\.]+)', caseSensitive: false).firstMatch(item);
                  if (rateMatch2 != null) {
                    rate = double.tryParse(rateMatch2.group(1) ?? '') ?? 0.0;
                  }
                }
                
                var category = type == 'strat' ? 'Stratification' : 'Implant';
                for (final part in parts) {
                  if (part.startsWith('[') && part.endsWith(']')) {
                    final catName = part.substring(1, part.length - 1).trim().toUpperCase();
                    if (catName.contains('ADD')) {
                      category = 'Add On';
                    } else if (catName.contains('REGULAR')) {
                      category = 'Regular';
                    } else if (catName.contains('IMPLANT')) {
                      category = 'Implant';
                    } else if (catName.contains('STRATIFICATION')) {
                      category = 'Stratification';
                    }
                  }
                }
                
                if (extractedCode.contains('STR')) {
                  category = 'Stratification';
                } else if (extractedCode.contains('IMP')) {
                  category = 'Implant';
                }
                
                out.add(MedicalPackage(
                  srNo: parentPkg.srNo,
                  packageCategory: category,
                  speciality: parentPkg.speciality,
                  specialityName: parentPkg.specialityName,
                  packageCode: extractedCode,
                  packageName: name,
                  rate: rate,
                  govtReserve: 'NO',
                  implant: 'NO',
                  packageStratification: 'NO',
                  preAuthDocument: parentPkg.preAuthDocument,
                  claimDocument: parentPkg.claimDocument,
                  packageList: parentPkg.packageList,
                ));
              }
            }
            
            parseEmbedded(stratField, 'strat');
            parseEmbedded(implantField, 'implant');
          }
        } catch (_) {}
      }
    }
  }
  return out;
}

enum _ManualSelectionMode { main, addon }

class InteractiveSearchScreen extends StatefulWidget {
  final String initialQuery;
  final String? procedure;
  final String? disease;
  final List<String>? symptoms;
  final String? preSelectedScheme;
  final String? preSelectedPatientType;
  final String? preSelectedGender;
  final int? preSelectedAge;

  const InteractiveSearchScreen({
    super.key,
    required this.initialQuery,
    this.procedure,
    this.disease,
    this.symptoms,
    this.preSelectedScheme,
    this.preSelectedPatientType,
    this.preSelectedGender,
    this.preSelectedAge,
  });

  @override
  State<InteractiveSearchScreen> createState() => _InteractiveSearchScreenState();
}

class _InteractiveSearchScreenState extends State<InteractiveSearchScreen> {
  late InteractiveSearchService _service;
  bool _initialized = false;
  bool _aiAccessDenied = false;  // ← AI access gate flag
  List<MedicalPackage> _manualSearchPool = [];
  bool _manualSearchLoaded = false;
  final List<Map<String, dynamic>> _selectedImplantsInFlow = [];
  final List<Map<String, dynamic>> _selectedStratificationsInFlow = [];
  /// Maps main package CODE → its selected stratification packages.
  /// Used so each term group gets the right stratifications on the result screen.
  final Map<String, List<Map<String, dynamic>>> _stratificationsByMainCode = {};
  final Map<String, List<Map<String, dynamic>>> _implantsByMainCode = {};
  bool _standaloneSelectedInFlow = false;
  bool _primarySelectedInFlow = false;
  bool _isMainSurgicalInFlow = false;
  bool _autoPilotActive = false;
  List<String>? _autoPilotHighlightedOptionIds;
  bool _flowCompleted = false;
  final Set<String> _shownRuleViolationMessages = <String>{};
  final Set<String> _expandedOptionDescriptions = {};
  final Set<String> _expandedResultCards = {};
  final Set<String> _expandedManualSearchItems = {};
  int? _autoWarnedStepNumber;
  final TextEditingController _keywordController = TextEditingController();
  final TextEditingController _stepSearchController = TextEditingController();
  String _stepSearchQuery = '';
  final  Map<String, double> _customRates = {};
  final Map<String, String> _customPackageTypes = {};
  final bool _isDisposed = false;
  String? _selectedScheme;

  /// Detect patient type from free-text input (age mentions, pediatric/adult keywords)
  String _detectPatientTypeFromInput(String text) {
    final t = text.toLowerCase();

    // Check for explicit pediatric mentions
    const pedWords = ['pediatric', 'paediatric', 'child', 'infant', 'neonatal',
        'neonate', 'newborn', 'toddler', 'juvenile', 'baby'];
    for (final w in pedWords) {
      if (t.contains(w)) return 'Pediatric';
    }

    // Check for age mentions like "58-year-old", "5 year old", "3yr", "12 y/o"
    final ageMatch = RegExp(r'(\d{1,3})\s*[-–]?\s*(?:year|yr|y/?o|yrs)').firstMatch(t);
    if (ageMatch != null) {
      final age = int.tryParse(ageMatch.group(1) ?? '');
      if (age != null) {
        return age < 18 ? 'Pediatric' : 'Adult';
      }
    }

    // Check for explicit adult mentions
    const adultWords = ['adult', 'elderly', 'geriatric'];
    for (final w in adultWords) {
      if (t.contains(w)) return 'Adult';
    }

    return 'Adult'; // Default
  }


  bool _isAiLimitReachedMessage(String message) {
    final lower = message.toLowerCase();
    return lower.contains('ai limit reached') ||
        lower.contains("today's ai limit reached") ||
        lower.contains('usage limit reached') ||
        lower.contains('quota exceeded');
  }

  Future<void> _launchAiAccessEmailRequest(BuildContext ctx) async {
    final auth = Provider.of<AuthService>(ctx, listen: false);
    final name = auth.userName ?? 'Unknown User';
    final email = auth.currentUser?.email ?? 'Unknown Email';
    final hospital = auth.userMedicalCollege ?? 'Unknown Hospital';
    final position = auth.userPosition ?? 'Unknown Position';

    final subject = Uri.encodeComponent('AI Access Request - $name');
    final body = Uri.encodeComponent(
      'Dear MediPackages Team,\n\n'
      'I am requesting access to the AI features (Smart Search and OCR Scanner) in the MediPackages application.\n\n'
      'User Details:\n'
      'Name: $name\n'
      'Email: $email\n'
      'Hospital/Medical College: $hospital\n'
      'Position: $position\n\n'
      'Please enable AI access on my account at your earliest convenience.\n\n'
      'Thank you.\n\n'
      'Best regards,\n$name',
    );
    final cc = Uri.encodeComponent(
      'm25im1006@iitj.ac.in,m25im1004@iitj.ac.in,d25im1005@iitj.ac.in',
    );

    final mailtoUri = Uri.parse(
      'mailto:claimsure.packages@gmail.com?cc=$cc&subject=$subject&body=$body',
    );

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

    // Also log the request to Firestore so it shows in the admin panel
    AiUsageTrackerService.submitAiAccessRequest(
      userName: name,
      userEmail: email,
      hospital: hospital,
      position: position,
      department: auth.userDepartment,
    );
  }

  Future<void> _launchAiLimitExceededEmailRequest(BuildContext ctx) async {
    final auth = Provider.of<AuthService>(ctx, listen: false);
    final name = auth.userName ?? 'Unknown User';
    final email = auth.currentUser?.email ?? 'Unknown Email';

    final subject = Uri.encodeComponent('AI Token Limit Exhausted - Request for Additional Tokens ($name)');
    final body = Uri.encodeComponent(
      'Dear MediPackages Team,\n\n'
      'My daily AI token limit has been exhausted. I am requesting additional AI tokens to continue using Smart Search and OCR Scanner.\n\n'
      'User Details:\n'
      'Name: $name\n'
      'Email: $email\n\n'
      'Thank you.\n\n'
      'Best regards,\n$name',
    );
    final cc = Uri.encodeComponent(
      'm25im1006@iitj.ac.in,m25im1004@iitj.ac.in,d25im1005@iitj.ac.in',
    );

    final mailtoUri = Uri.parse(
      'mailto:claimsure.packages@gmail.com?cc=$cc&subject=$subject&body=$body',
    );

    if (await canLaunchUrl(mailtoUri)) {
      await launchUrl(mailtoUri);
      return;
    }

    if (ctx.mounted) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        const SnackBar(
          content: Text('Could not open email client. Please email claimsure.packages@gmail.com directly.'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  // AI Limit Dialog logic removed as it's handled by the integrated full-screen UI.


  Future<void> _showRuleViolationDialog(
    BuildContext context, {
    required String title,
    required String message,
    String? ruleLabel,
    bool goBackHome = false,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 22),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A), // Dark Navy
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon Header
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.gavel_rounded, color: Color(0xFFF59E0B), size: 32),
                ),
                const SizedBox(height: 20),
                
                // Title
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 16),
                
                // Message
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFFCBD5E1), // Slate 300
                    height: 1.5,
                  ),
                ),
                
                if (ruleLabel != null) ...[
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                    ),
                    child: Text(
                      ruleLabel,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFF59E0B),
                      ),
                    ),
                  ),
                ],
                
                const SizedBox(height: 28),
                
                // Action
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      if (goBackHome) {
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: const Color(0xFF0F172A),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Got it, I\'ll Check Package',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  bool _isSkipOption(SearchOption option) {
    final id = option.id.toLowerCase();
    final label = option.label.toLowerCase();
    return id.contains('skip') || label.contains('skip');
  }

  Future<bool> _confirmRuleViolation(
    BuildContext context,
    String reason,
  ) async {
    final decision = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final isDark = theme.brightness == Brightness.dark;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1B24) : Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withValues(alpha: 0.15),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 36),
                ),
                const SizedBox(height: 20),
                Text(
                  'Rule Violation',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'You are violating a booking rule.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.red[300] : Colors.red[700],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.black26 : Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    reason,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isDark ? Colors.white70 : Colors.black54,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Do you want to continue anyway?',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: isDark ? Colors.grey[700]! : Colors.grey[300]!),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(
                          'Select Else',
                          style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text('Continue', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    return decision ?? false;
  }

  bool _isManualOption(SearchOption option) {
    final id = option.id.toLowerCase();
    final label = option.label.toLowerCase();
    return id.contains('manual') || label.contains('manual');
  }

  bool _isAddonStep(SearchStep step) {
    final name = step.stepName.toLowerCase();
    final description = step.description.toLowerCase();
    final context = step.context;
    // Match backend context flag
    if (context != null && context['is_consolidated_addons'] == true) return true;
    return name.contains('add ons (if applicable)') ||
        (name.contains('supportive') && name.contains('suggest')) ||
        name.contains('add-on') ||
        name.contains('diagnostics') && name.contains('supportive') ||
        description.contains('add-on') ||
        description.contains('add ons') ||
        description.contains('diagnostics') && description.contains('supportive');
  }

  bool _isImplantStep(SearchStep step) {
    final name = step.stepName.toLowerCase();
    final description = step.description.toLowerCase();
    return name.contains('implant') ||
        description.contains('implant') ||
        name.contains('stratification') ||
        description.contains('stratification');
  }

  bool _isMainProcedureStep(SearchStep step) {
    final name = step.stepName.toLowerCase();
    final description = step.description.toLowerCase();
    return name.contains('main procedure') ||
        name.contains('approach') ||
        description.contains('main package') ||
        description.contains('main procedure');
  }

  String _normalizeCode(String value) {
    return value
        .toUpperCase()
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll(RegExp(r'[^A-Z0-9\-]'), '')
        .replaceAll(RegExp(r'-{2,}'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
  }

  Map<String, dynamic> _packageResultToSummaryMap(
    PackageResult result, {
    required String categoryLabel,
  }) {
    return {
      'code': result.packageCode,
      'name': result.packageName,
      'rate': result.rate,
      'category': categoryLabel,
      'specialty': result.speciality,
      'stratification': result.implantType ?? '',
    };
  }

  PackageResult _toPackageResult(SearchOption option, {required bool isMain}) {
    final optionCode = (option.code ?? '').trim().isNotEmpty
        ? (option.code ?? '').trim()
        : _codeFromOptionId(option.id);

    return PackageResult(
      packageCode: optionCode,
      packageName: option.label.trim().isEmpty ? 'Selected Package' : option.label.trim(),
      rate: option.rate ?? 0,
      speciality: option.specialty ?? '',
      category: option.description,
      isMain: isMain,
    );
  }

  Future<void> _openImplantStratificationSelectorIfNeeded(
    BuildContext context,
    SearchOption selectedOption,
  ) async {
    final mainCode = (selectedOption.code ?? '').trim().isNotEmpty
        ? (selectedOption.code ?? '').trim()
        : _codeFromOptionId(selectedOption.id);
    if (mainCode.isEmpty) return;

    final smartSearchService = context.read<SmartSearchService>();
    await smartSearchService.loadPackages();
    if (!mounted) return;

    final resolved = smartSearchService.resolveImplantsAndStratifications(mainCode);
    final implantOptions = resolved['implants'] ?? const <PackageResult>[];
    final stratificationOptions = resolved['stratifications'] ?? const <PackageResult>[];
    if (implantOptions.isEmpty && stratificationOptions.isEmpty) return;

    final selectedImplantIds = <String>{};
    final selectedStratificationIds = <String>{};
    final selectedImplantPackages = <PackageResult>[];
    final selectedStratificationPackages = <PackageResult>[];

    bool confirmed = false;
    await ImplantStratificationSelector.show(
      context: context,
      mainPackage: _toPackageResult(selectedOption, isMain: true),
      implantOptions: implantOptions,
      stratificationOptions: stratificationOptions,
      onConfirm: (_, selectedImplants, selectedStratifications) {
        confirmed = true;
        selectedImplantIds
          ..clear()
          ..addAll(selectedImplants.map((e) => _normalizeCode(e.packageCode)));
        selectedStratificationIds
          ..clear()
          ..addAll(selectedStratifications.map((e) => _normalizeCode(e.packageCode)));
        selectedImplantPackages
          ..clear()
          ..addAll(selectedImplants);
        selectedStratificationPackages
          ..clear()
          ..addAll(selectedStratifications);
      },
    );

    if (!mounted) return;

    if (!mounted) return;

    if (!confirmed) {
      // User canceled the sub-selection modal.
      // We must undo the main package selection on the backend to keep state in sync.
      await _service.undoLastSelection();
      _clearStepSearch();
      
      // If this was the primary package that got undone, reset the flag
      final selectedType = _resolvePackageTypeLabel(
        name: selectedOption.label,
        category: selectedOption.description,
        stratification: selectedOption.reasoning ?? '',
      );
      if (selectedType == 'Regular' || selectedType == 'Stand Alone' || selectedOption.id.startsWith('package_')) {
        _primarySelectedInFlow = false;
        _isMainSurgicalInFlow = false;
        if (selectedType == 'Stand Alone') {
          _standaloneSelectedInFlow = false;
        }
      }
      return;
    }

    if (!mounted) return;
    // Record per-main-code stratification/implant mapping for correct term distribution.
    final normalizedMainCode = _normalizeCode(mainCode);
    setState(() {
      // Implants: accumulate globally (deduped) + per-code map.
      final existingImplantCodes = _selectedImplantsInFlow
          .map((p) => (p['code'] ?? '').toString().trim().toUpperCase())
          .toSet();
      final newImplants = <Map<String, dynamic>>[];
      for (final p in selectedImplantPackages) {
        final map = _packageResultToSummaryMap(p, categoryLabel: 'Implant');
        final code = (map['code'] ?? '').toString().trim().toUpperCase();
        if (code.isEmpty || !existingImplantCodes.contains(code)) {
          _selectedImplantsInFlow.add(map);
          newImplants.add(map);
          if (code.isNotEmpty) existingImplantCodes.add(code);
        }
      }
      if (newImplants.isNotEmpty) {
        _implantsByMainCode[normalizedMainCode] =
            (_implantsByMainCode[normalizedMainCode] ?? [])..addAll(newImplants);
      }

      // Stratifications: accumulate globally (deduped) + per-code map.
      final existingStratCodes = _selectedStratificationsInFlow
          .map((p) => (p['code'] ?? '').toString().trim().toUpperCase())
          .toSet();
      final newStrats = <Map<String, dynamic>>[];
      for (final p in selectedStratificationPackages) {
        final map = _packageResultToSummaryMap(p, categoryLabel: 'Stratification');
        final code = (map['code'] ?? '').toString().trim().toUpperCase();
        if (code.isEmpty || !existingStratCodes.contains(code)) {
          _selectedStratificationsInFlow.add(map);
          newStrats.add(map);
          if (code.isNotEmpty) existingStratCodes.add(code);
        }
      }
      if (newStrats.isNotEmpty) {
        _stratificationsByMainCode[normalizedMainCode] =
            (_stratificationsByMainCode[normalizedMainCode] ?? [])..addAll(newStrats);
      }
    });

    // IF WE ARE ON THE ADD-ON STEP, there is no subsequent stratification step generated by the backend.
    // Instead, any sub-stratifications or implants chosen for this Add-on must be appended directly as Add-ons!
    final isAddonMode = _isAddonStep(_service.currentStep!);
    if (isAddonMode) {
      final subPackages = [...selectedImplantPackages, ...selectedStratificationPackages];
      for (final subPkg in subPackages) {
        if (!mounted) break;
        await _service.submitSelection(
          'manual_add_addon',
          manualPackage: {
            'code': subPkg.packageCode,
            'name': subPkg.packageName,
            'rate': subPkg.rate,
            'specialty': subPkg.speciality,
          },
        );
      }
      return; // We handled them, no need to let the automated step loop run.
    }

    bool canSelect(SearchOption option) {
      final code = (option.code ?? '').trim().isNotEmpty
          ? (option.code ?? '').trim()
          : _codeFromOptionId(option.id);
      if (code.isEmpty) return false;
      final normalizedCode = _normalizeCode(code);
      if (normalizedCode.isEmpty) return false;
      if (selectedImplantIds.contains(normalizedCode)) return true;
      if (selectedStratificationIds.contains(normalizedCode)) return true;
      return false;
    }

    // Continue while we keep getting matching implant/stratification steps.
    for (int hop = 0; hop < 8; hop++) {
      if (_service.currentStep == null || !_isImplantStep(_service.currentStep!)) {
        break;
      }

      final currentOptions = List<SearchOption>.from(_service.currentOptions);
      SearchOption? option = currentOptions.cast<SearchOption?>().firstWhere(
            (o) => o != null && canSelect(o),
            orElse: () => null,
          );
      
      // If the user's inline selection did not contain anything for this step, auto-skip it. 
      option ??= currentOptions.cast<SearchOption?>().firstWhere(
              (o) => o != null && _isSkipOption(o),
              orElse: () => null,
            );

      if (option == null) break;

      final ok = await _service.submitSelection(option.id);
      if (!ok || !mounted || _service.finalRecommendation != null) {
        break;
      }
    }
  }

  String _stepTitleWithCount(SearchStep step) {
    final base = _displayStepName(step);
    final count = step.options.where((o) => !_isSkipOption(o) && !_isManualOption(o)).length;
    if (count <= 0) return base;
    if (_isImplantStep(step)) return '$base ($count options)';
    if (_isAddonStep(step)) return '$base ($count options)';
    return base;
  }

  String _displayStepName(SearchStep step) {
    final name = step.stepName.trim().toLowerCase();
    if ((name.contains('supportive') && name.contains('suggest')) ||
        name == 'supportive suggestion for:' ||
        name == 'supportive suggestions for:') {
      return 'Add Ons (If Applicable):';
    }
    if (name.contains('stratification') || name.contains('implant')) {
      return 'Add on Stratification';
    }
    return step.stepName;
  }

  bool _isProcedureApproachStep(SearchStep? step) {
    if (step == null) return false;
    final name = step.stepName.toLowerCase();
    final description = step.description.toLowerCase();
    return name.contains('select main procedure/approach') ||
        (name.contains('main procedure') && name.contains('approach')) ||
        description.contains('most specific procedure approach');
  }

  SearchOption? _pickBestPrimaryOption(List<SearchOption> options) {
    final valid = options
        .where((o) => !_isSkipOption(o) && !_isManualOption(o))
        .where((o) => !o.id.startsWith('addon_'))
        .toList();

    if (valid.isEmpty) return null;

    SearchOption? regular;
    SearchOption? standalone;
    SearchOption? addOn;

    for (final option in valid) {
      final type = _resolvePackageTypeLabel(
        name: option.label,
        category: option.description,
        stratification: option.reasoning ?? '',
      );
      if (type == 'Regular') {
        regular ??= option;
      } else if (type == 'Stand Alone') {
        standalone ??= option;
      } else {
        addOn ??= option;
      }
    }

    return regular ?? standalone ?? addOn ?? valid.first;
  }

  Future<void> _autoSkipProcedureApproachStepIfNeeded() async {
    // Skip only the initial broad procedure-approach step and move users to meaningful package suggestions.
    for (int i = 0; i < 2; i++) {
      final step = _service.currentStep;
      if (!_isProcedureApproachStep(step)) return;

      final best = _pickBestPrimaryOption(_service.currentOptions);
      if (best == null) return;

      final moved = await _service.submitSelection(best.id);
      if (!moved) return;

      _primarySelectedInFlow = true;
      _isMainSurgicalInFlow = true; // Broad procedure/approach steps are treated as potential surgical starts

      if (_service.finalRecommendation != null) return;
    }
  }

  StreamSubscription<AiLimitStatus>? _aiStatusSubscription;

  void _clearStepSearch() {
    _stepSearchController.clear();
    _stepSearchQuery = '';
  }

  Future<void> _checkAndPromptResume() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final draftSessionId = prefs.getString('ssp_draft_session_id');
      final draftQuery = prefs.getString('ssp_draft_query');
      final draftStepJson = prefs.getString('ssp_draft_step');
      
      if (draftSessionId != null && draftSessionId.isNotEmpty && draftStepJson != null && draftQuery != null) {
        if (!mounted) return;
        final resume = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Resume Search?'),
            content: Text('We found a pending search session for "$draftQuery". Would you like to resume it?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Start Fresh'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Resume'),
              ),
            ],
          ),
        );

        if (resume == true) {
          final stepMap = jsonDecode(draftStepJson) as Map<String, dynamic>;
          final step = SearchStep.fromJson(stepMap);
          final parsedTerms = prefs.getStringList('ssp_draft_parsed_terms') ?? [];
          final isPro = prefs.getBool('ssp_draft_is_pro') ?? false;
          final patientType = prefs.getString('ssp_draft_patient_type');
          final currentScheme = prefs.getString('ssp_draft_current_scheme');

          _service.restoreSession(
            sessionId: draftSessionId,
            queryText: draftQuery,
            currentStep: step,
            currentOptions: step.options,
            parsedTerms: parsedTerms,
            patientType: (patientType == null || patientType.isEmpty) ? null : patientType,
            currentScheme: (currentScheme == null || currentScheme.isEmpty) ? null : currentScheme,
            isPro: isPro,
          );

          setState(() {
            _initialized = true;
            unawaited(_ensureManualSearchPoolLoaded());
          });
          return;
        } else {
          await _service.clearDraftFromPrefs();
        }
      }
    } catch (e) {
      // ignore
    }
    _startSearch();
  }

  @override
  void initState() {
    super.initState();
    _service = InteractiveSearchService(
      apiBaseUrl: AppConfig.baseUrl,
    );

    // Listen for real-time AI access changes to auto-unlock the screen
    _aiStatusSubscription = AiUsageTrackerService.watchLimitStatus().listen((status) {
      if (!mounted) return;
      if (status.aiEnabled && _aiAccessDenied) {
        setState(() => _aiAccessDenied = false);
        _startSearch(); // Auto-restart search when granted
      } else if (!status.aiEnabled && !_aiAccessDenied) {
        // Only set denied if we've already initialized once
        if (_initialized) {
          setState(() => _aiAccessDenied = true);
        }
      }
    });

    _checkAndPromptResume();
  }



  Future<void> _startSearch() async {
    _primarySelectedInFlow = false;
    _isMainSurgicalInFlow = false;
    _standaloneSelectedInFlow = false;
    _initialized = true;

    // ━━ AI Access Gate ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    final hasAccess = await AiUsageTrackerService.checkAiAccess();
    if (!hasAccess) {
      if (mounted) setState(() => _aiAccessDenied = true);
      return;
    }

    // Pre-load manual pool so we can show full package details (read more) in Step cards
    unawaited(_ensureManualSearchPoolLoaded());

    final isPro = context.read<AuthService>().isPro;
    String finalPatientType = widget.preSelectedPatientType ?? 'Adult';
    String finalScheme = widget.preSelectedScheme ?? 'maa';

    if (!isPro) {
      // AI Summary Interception
      final analysis = await _service.analyzeQuery(widget.initialQuery);
      if (analysis != null && mounted) {
      final summary = analysis['summary'] ?? '';
      final mssoInstructions = analysis['msso_instructions'] ?? '';
      final List<dynamic> kwList = analysis['keywords'] ?? [];
      
      // Auto-detect patient type from AI response or from user input text
      String detectedPatientType = (analysis['patient_type'] ?? '').toString().trim();
      if (detectedPatientType != 'Adult' && detectedPatientType != 'Pediatric') {
        detectedPatientType = _detectPatientTypeFromInput(widget.initialQuery);
      }
      String? selectedPatientType = detectedPatientType;
      String selectedScheme = 'maa'; // Default to MAA Yojana

      // Mutable keyword list for chip-input
      final List<String> editableKeywords = [];
      for (final kw in kwList) {
        final str = kw.toString().trim();
        if (str.isEmpty) continue;
        if (str.contains(',')) {
          editableKeywords.addAll(str.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty));
        } else {
          editableKeywords.add(str);
        }
      }
      final chipInputController = TextEditingController();

      final Map<String, dynamic>? result = await showDialog<Map<String, dynamic>>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (ctx, setDialogState) {
              final isDark = Theme.of(ctx).brightness == Brightness.dark;

              // Theme-aware color palette — Amber/Gold scheme
              final cardBg = isDark ? const Color(0xFF0F172A) : Colors.white;
              final cardBorder = isDark ? const Color(0xFFF59E0B).withValues(alpha: 0.3) : const Color(0xFFF59E0B).withValues(alpha: 0.2);
              const accentColor = Color(0xFFF59E0B); // Amber/Gold
              final accentLight = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
              final surfaceTint = isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFFFFBEB);
              final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
              final textSecondary = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF64748B);
              final chipBg = isDark ? accentColor.withValues(alpha: 0.12) : accentColor.withValues(alpha: 0.08);
              final chipBorder = isDark ? accentColor.withValues(alpha: 0.35) : accentColor.withValues(alpha: 0.25);
              final chipText = isDark ? const Color(0xFFFBBF24) : const Color(0xFF92400E);
              final inputBg = isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFFFFBEB);
              final inputBorder = isDark ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFFDE68A);

              void addKeyword(String value) {
                final trimmed = value.trim();
                if (trimmed.isNotEmpty && !editableKeywords.any((k) => k.toLowerCase() == trimmed.toLowerCase())) {
                  setDialogState(() => editableKeywords.add(trimmed));
                }
                chipInputController.clear();
              }

              return Dialog(
                backgroundColor: Colors.transparent,
                insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(ctx).size.height * 0.85,
                  ),
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: cardBorder),
                      boxShadow: [
                        BoxShadow(
                          color: isDark ? Colors.black.withValues(alpha: 0.6) : Colors.black.withValues(alpha: 0.08),
                          blurRadius: 40,
                          spreadRadius: isDark ? 8 : 0,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // ── Gradient Header ──
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isDark
                                    ? [const Color(0xFF1C1408), const Color(0xFF0F172A)]
                                    : [const Color(0xFFFFFBEB), const Color(0xFFFEF3C7)],
                              ),
                            ),
                            child: Column(
                              children: [
                                // AI Icon with glow
                                Container(
                                  width: 56, height: 56,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFFF59E0B), Color(0xFFEF8C00)],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                                        blurRadius: 20,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(Icons.psychology_alt, color: Colors.white, size: 28),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'AI Case Summary',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: textPrimary,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  summary,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: textSecondary,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // ── Body Content ──
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Beneficiary Type Section
                                Row(
                                  children: [
                                    Icon(Icons.person_outline_rounded, size: 15, color: accentLight),
                                    const SizedBox(width: 6),
                                    Text('Beneficiary Type', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accentLight, letterSpacing: 0.5)),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  decoration: BoxDecoration(
                                    color: surfaceTint,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: inputBorder),
                                  ),
                                  child: Row(
                                    children: [
                                      // Adult button
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => setDialogState(() => selectedPatientType = 'Adult'),
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 200),
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            decoration: BoxDecoration(
                                              color: selectedPatientType == 'Adult' ? accentColor : Colors.transparent,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons.person_rounded,
                                                  size: 16,
                                                  color: selectedPatientType == 'Adult' ? Colors.white : textSecondary,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  'Adult',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    color: selectedPatientType == 'Adult' ? Colors.white : textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Pediatric button
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => setDialogState(() => selectedPatientType = 'Pediatric'),
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 200),
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            decoration: BoxDecoration(
                                              color: selectedPatientType == 'Pediatric' ? accentColor : Colors.transparent,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons.child_care_rounded,
                                                  size: 16,
                                                  color: selectedPatientType == 'Pediatric' ? Colors.white : textSecondary,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  'Pediatric',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    color: selectedPatientType == 'Pediatric' ? Colors.white : textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 22),

                                // Package Scheme Selection
                                Row(
                                  children: [
                                    Icon(Icons.local_hospital_outlined, size: 15, color: accentLight),
                                    const SizedBox(width: 6),
                                    Text('Package Scheme', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accentLight, letterSpacing: 0.5)),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  decoration: BoxDecoration(
                                    color: surfaceTint,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: inputBorder),
                                  ),
                                  child: Row(
                                    children: [
                                      // MAA YOJANA button
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => setDialogState(() => selectedScheme = 'maa'),
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 200),
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            decoration: BoxDecoration(
                                              color: selectedScheme == 'maa' ? accentColor : Colors.transparent,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons.shield_outlined,
                                                  size: 14,
                                                  color: selectedScheme == 'maa' ? Colors.white : textSecondary,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  'MAA Yojana',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color: selectedScheme == 'maa' ? Colors.white : textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      // PMJAY button
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => setDialogState(() => selectedScheme = 'pmjay'),
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 200),
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            decoration: BoxDecoration(
                                              color: selectedScheme == 'pmjay' ? const Color(0xFF0EA5E9) : Colors.transparent,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons.health_and_safety_outlined,
                                                  size: 14,
                                                  color: selectedScheme == 'pmjay' ? Colors.white : textSecondary,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  'PMJAY',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color: selectedScheme == 'pmjay' ? Colors.white : textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 22),

                                // Keywords Section
                                Row(
                                  children: [
                                    Icon(Icons.label_outline_rounded, size: 15, color: accentLight),
                                    const SizedBox(width: 6),
                                    Text('Keywords', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accentLight, letterSpacing: 0.5)),
                                    const Spacer(),
                                    if (editableKeywords.isNotEmpty)
                                      GestureDetector(
                                        onTap: () {
                                          Clipboard.setData(ClipboardData(text: editableKeywords.join(', ')));
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text('Keywords copied to clipboard'),
                                              backgroundColor: accentColor,
                                              behavior: SnackBarBehavior.floating,
                                              duration: Duration(seconds: 2),
                                            ),
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          margin: const EdgeInsets.only(right: 8),
                                          decoration: BoxDecoration(
                                            color: accentColor.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: accentColor.withValues(alpha: 0.2)),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(Icons.copy_rounded, size: 12, color: accentLight),
                                              const SizedBox(width: 4),
                                              Text('Copy All', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: accentLight)),
                                            ],
                                          ),
                                        ),
                                      ),
                                    Text('${editableKeywords.length} tags', style: TextStyle(fontSize: 11, color: textSecondary)),
                                  ],
                                ),
                                const SizedBox(height: 10),

                                // Chip-input container
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: inputBg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: inputBorder),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Search input
                                      Row(
                                        children: [
                                          Icon(Icons.add_rounded, size: 18, color: accentLight.withValues(alpha: 0.6)),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: TextField(
                                              controller: chipInputController,
                                              style: TextStyle(color: textPrimary, fontSize: 13),
                                              textInputAction: TextInputAction.done,
                                              onSubmitted: (v) => addKeyword(v),
                                              onChanged: (v) {
                                                if (v.contains(',')) {
                                                  for (final part in v.split(',')) {
                                                    addKeyword(part);
                                                  }
                                                }
                                              },
                                              decoration: InputDecoration(
                                                border: InputBorder.none,
                                                hintText: 'Type to add keyword…',
                                                hintStyle: TextStyle(color: textSecondary.withValues(alpha: 0.5), fontSize: 13),
                                                isDense: true,
                                                contentPadding: const EdgeInsets.symmetric(vertical: 6),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      // Keyword chips
                                      if (editableKeywords.isNotEmpty) ...[
                                        Padding(
                                          padding: const EdgeInsets.only(top: 10),
                                          child: Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: editableKeywords.map((kw) => Container(
                                              padding: const EdgeInsets.only(left: 12, right: 6, top: 6, bottom: 6),
                                              decoration: BoxDecoration(
                                                color: chipBg,
                                                borderRadius: BorderRadius.circular(10),
                                                border: Border.all(color: chipBorder),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      kw,
                                                      style: TextStyle(color: chipText, fontSize: 12, fontWeight: FontWeight.w600),
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  GestureDetector(
                                                    onTap: () => setDialogState(() => editableKeywords.remove(kw)),
                                                    child: Container(
                                                      width: 20, height: 20,
                                                      decoration: BoxDecoration(
                                                        color: chipText.withValues(alpha: 0.12),
                                                        borderRadius: BorderRadius.circular(6),
                                                      ),
                                                      child: Icon(Icons.close_rounded, size: 13, color: chipText),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            )).toList(),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 24),

                                // Continue button with gradient
                                SizedBox(
                                  width: double.infinity,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFFF59E0B), Color(0xFFEF8C00)],
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: FilledButton(
                                      onPressed: () {
                                        final remaining = chipInputController.text.trim();
                                        if (remaining.isNotEmpty) {
                                          for (final part in remaining.split(',')) {
                                            final trimmed = part.trim();
                                            if (trimmed.isNotEmpty && !editableKeywords.any((k) => k.toLowerCase() == trimmed.toLowerCase())) {
                                              editableKeywords.add(trimmed);
                                            }
                                          }
                                        }
                                        _keywordController.text = editableKeywords.join(', ');
                                        Navigator.of(dialogContext).pop({'proceed': true, 'patientType': selectedPatientType, 'scheme': selectedScheme});
                                      },
                                      style: FilledButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                        foregroundColor: const Color(0xFF0F172A),
                                        padding: const EdgeInsets.symmetric(vertical: 16),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                        elevation: 0,
                                      ),
                                      child: const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.search_rounded, size: 18),
                                          SizedBox(width: 8),
                                          Text('Continue to Search', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Center(
                                  child: TextButton(
                                    onPressed: () => Navigator.of(dialogContext).pop({'proceed': false}),
                                    child: Text('Cancel', style: TextStyle(color: textSecondary, fontWeight: FontWeight.w600)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }
          );
        }
      );
      
      if (result?['proceed'] != true) {
        if (mounted) Navigator.of(context).pop();
        return;
      }
      finalPatientType = result?['patientType'] ?? 'Adult';
      finalScheme = result?['scheme'] ?? 'maa';
    }
    }

    try {
      await _service.startSearch(
        query: _keywordController.text.isNotEmpty ? _keywordController.text : widget.initialQuery,
        procedure: widget.procedure,
        disease: widget.disease,
        symptoms: widget.symptoms ?? [],
        patientType: finalPatientType,
        scheme: finalScheme,
        patientAge: widget.preSelectedAge ?? 0,
        patientGender: widget.preSelectedGender ?? '',
        isPro: context.read<AuthService>().isPro,
      );
      if (mounted) {
        await _autoSkipProcedureApproachStepIfNeeded();
        if (context.read<AuthService>().isPro) {
          _startAutoPilotLoop();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Search failed: $e')),
        );
      }
    }
  }

  Future<void> _startAutoPilotLoop() async {
    if (_autoPilotActive) return;
    _autoPilotActive = true;
    
    while (mounted && !_service.isComplete && !_service.hasError) {
      if (_service.currentStep == null) {
        await Future.delayed(const Duration(milliseconds: 500));
        continue;
      }
      
      // Let user read the prompt and options
      await Future.delayed(const Duration(milliseconds: 1200));
      
      final choices = await _service.getProStepChoice();
      if (choices != null && choices.isNotEmpty) {
        // Highlight AI's intended choice in the UI
        if (mounted) {
          setState(() {
            _autoPilotHighlightedOptionIds = choices;
          });
        }
        
        // Brief pause to visualize the click
        await Future.delayed(const Duration(milliseconds: 600));
        
        // Execute the click
        if (mounted) {
          await _service.submitSelection(choices.first); // Submit the primary choice
          setState(() {
            _autoPilotHighlightedOptionIds = null;
          });
        }
      } else {
        // Fallback if AI has no choices
        break;
      }
    }
    _autoPilotActive = false;
  }

  Future<void> _ensureManualSearchPoolLoaded() async {
    if (_manualSearchLoaded) return;
    try {
      // Performance: Load assets first in main thread
      final packagesRaw = await rootBundle.loadString('assets/maa_packages.json');
      final roboticRaw = await rootBundle.loadString('assets/maa_robotic_surgeries.json');
      final pmjayRaw = await rootBundle.loadString('assets/PMJAY_flattened.json');

      // Performance: Use compute to parse large JSON off-thread to prevent UI jank
      final results = await compute(_parseManualPackages, [
        {'data': packagesRaw, 'type': 'Standard'},
        {'data': roboticRaw, 'type': 'Robotic'},
        {'data': pmjayRaw, 'type': 'PMJAY'},
      ]);

      final dedup = <String, MedicalPackage>{};
      for (final pkg in results) {
        final code = pkg.packageCode.trim();
        if (code.isNotEmpty) {
          dedup[code] = pkg;
        }
      }

      if (mounted) {
        setState(() {
          _manualSearchPool = dedup.values.toList();
          _manualSearchLoaded = true;
        });
      }
    } catch (e) {
      AppLogger.log('Error loading manual search pool: $e');
    }
  }



  MedicalPackage? _getPackageByCode(String? code) {
    if (code == null || code.isEmpty || !_manualSearchLoaded) return null;
    final target = code.trim().toUpperCase();
    try {
      return _manualSearchPool.firstWhere(
        (p) => p.packageCode.trim().toUpperCase() == target,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return Scaffold(
        appBar: AppBar(title: const Text('Interactive Smart Search')),
        body: const Center(child: LottieLoader(size: 150)),
      );
    }

    // ━━ AI Access Denied ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    if (_aiAccessDenied) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Smart Package Selection'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: _buildAiAccessDeniedState(context),
      );
    }

    return ChangeNotifierProvider.value(
      value: _service,
      child: PopScope(
        canPop: (!_initialized || 
                (_service.currentStep == null && _service.error == null) || 
                (_service.currentStep != null && _service.currentStep!.stepNumber <= 1 && _service.finalRecommendation == null && _service.error == null)),
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          
          // If we have an error, back should just clear it
          if (_service.error != null) {
            _service.clearError();
            return;
          }

          // If we have a final recommendation, back should reset and exit
          if (_service.finalRecommendation != null) {
            _service.reset();
            if (!mounted) return;
            Navigator.of(context).pop();
            return;
          }

          // Otherwise, try to undo the last step
          if (_service.currentStep != null && _service.currentStep!.stepNumber > 1) {
            final success = await _service.undoLastSelection();
            if (!mounted) return;
            if (success) {
              _clearStepSearch();
              final step = _service.currentStep;
              if (step != null && _isMainProcedureStep(step)) {
                _primarySelectedInFlow = false;
                _isMainSurgicalInFlow = false;
                _standaloneSelectedInFlow = false;
              }
            }
          }
        },
        child: Scaffold(
        appBar: AppBar(
          title: const Text('Smart Package Selection'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              if (_service.error != null) {
                _service.clearError();
                return;
              }

              final canPop = !_initialized || 
                      (_service.currentStep == null && _service.finalRecommendation == null) || 
                      (_service.currentStep != null && _service.currentStep!.stepNumber <= 1 && _service.finalRecommendation == null);
              
              if (canPop) {
                _service.reset();
                if (!mounted) return;
                Navigator.of(context).pop();
              } else {
                if (_service.finalRecommendation != null) {
                  _service.reset();
                  if (!mounted) return;
                  Navigator.of(context).pop();
                } else if (_service.currentStep != null && _service.currentStep!.stepNumber > 1) {
                  await _service.undoLastSelection();
                  _clearStepSearch();
                  if (!mounted) return;
                  if (_service.currentStep != null && _isMainProcedureStep(_service.currentStep!)) {
                    _primarySelectedInFlow = false;
                    _isMainSurgicalInFlow = false;
                  }
                }
              }
            },
          ),
          elevation: 0,
        ),
        body: ResponsiveContent(
          child: Consumer<InteractiveSearchService>(
          builder: (context, service, _) {
            if (service.isLoading) {
              return SmartSearchLoadingWidget(size: 150, userQuery: widget.initialQuery);
            }

            if (service.finalRecommendation != null) {
              if (service.error != null && service.error!.isNotEmpty) {
                final err = service.error!;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  CustomSnackBar.show(context, err, isError: true);
                  service.clearError();
                });
              }
              return _buildFinalRecommendation(context, service.finalRecommendation!);
            }

            // PRIORITIZE Rule Violation screens even if step is not null, 
            // as long as there is an active error message.
            final hasError = service.error != null && service.error!.isNotEmpty;
            if (hasError && service.error!.toUpperCase().contains('VIOLATION')) {
              return _buildRuleViolationState(context, service.error!);
            }

            if (service.currentStep == null) {
              final errorMessage = (service.error ?? 'Unknown error').trim();
              if (_isAiLimitReachedMessage(errorMessage)) {
                return _buildAiLimitReachedState(context, errorMessage);
              }
              return _buildErrorState(context, errorMessage);
            }

            final step = service.currentStep!;
            if (!_isMainProcedureStep(step)) {
              _primarySelectedInFlow = true;
              _isMainSurgicalInFlow = true;
            } else {
              _primarySelectedInFlow = false;
              _isMainSurgicalInFlow = false;
            }
            final isPrimarySelection = !_primarySelectedInFlow;
            
            if (isPrimarySelection && _autoWarnedStepNumber != step.stepNumber) {
              final regularOptions = service.currentOptions
                  .where((o) => !_isSkipOption(o) && !_isManualOption(o))
                  .toList();
              final hasAddons = regularOptions.any((o) {
                final type = _resolvePackageTypeLabel(
                  name: o.label,
                  category: o.description,
                  stratification: o.reasoning ?? '',
                );
                return type == 'Add On' || o.id.startsWith('addon_');
              });

              if (hasAddons) {
                final allAreAddons = regularOptions.every((o) {
                  final type = _resolvePackageTypeLabel(
                    name: o.label,
                    category: o.description,
                    stratification: o.reasoning ?? '',
                  );
                  return type == 'Add On' || o.id.startsWith('addon_');
                });

                _autoWarnedStepNumber = step.stepNumber;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (allAreAddons) {
                    _showRuleViolationDialog(
                      context,
                      title: 'Primary Package Required',
                      message: 'The search results for this term only contain Add-on packages (like Extended LOS). Since add-ons cannot be selected as primary procedures, please start a new search.',
                      ruleLabel: 'RuleViolation: Add-on cannot be Primary',
                      goBackHome: true,
                    );
                  } else {
                    _showRuleViolationDialog(
                      context,
                      title: 'Add-on Packages Detected',
                      message: 'Some search results for this term are Add-on packages (which cannot be selected as the primary procedure). Please ensure you select a main procedure package.',
                      ruleLabel: 'Rule: Add-on cannot be Primary',
                      goBackHome: false,
                    );
                  }
                });
              }
            }

            return Align(
              alignment: Alignment.topCenter,
              child: _buildStepFlow(context, service),
            );
          },
        )),
      ),
    ),
   );
  }

  Widget _buildAiLimitReachedState(BuildContext context, String message) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final match = RegExp(r'\((\d+)\s*/\s*(\d+)\)').firstMatch(message);
    final used = int.tryParse(match?.group(1) ?? '');
    final limit = int.tryParse(match?.group(2) ?? '');
    final progress = (used != null && limit != null && limit > 0)
        ? (used / limit).clamp(0.0, 1.0)
        : 1.0;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [const Color(0xFF2E1B1B), const Color(0xFF1A1010)]
                  : [const Color(0xFFFFF4F3), const Color(0xFFFFFBFA)],
            ),
            border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.45)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(Icons.lock_clock_rounded, color: Color(0xFFEF4444)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'AI limit reached for today',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Smart package selection is paused until your daily quota resets.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isDark ? Colors.white70 : const Color(0xFF4B5563),
                  height: 1.35,
                ),
              ),
              if (used != null && limit != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Usage: $used/$limit',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    minHeight: 7,
                    value: progress,
                    backgroundColor: const Color(0xFFEF4444).withValues(alpha: 0.16),
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFEF4444)),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _launchAiLimitExceededEmailRequest(context),
                  icon: const Icon(Icons.mail_outline_rounded, size: 18),
                  label: const Text('Contact Team MediPackages'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFEF4444),
                    side: BorderSide(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.7),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('Go Back'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Full-screen widget shown when the user doesn't have aiEnabled permission.
  Widget _buildAiAccessDeniedState(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [const Color(0xFF1A1E2E), const Color(0xFF0F1320)]
                  : [const Color(0xFFFFFFFF), const Color(0xFFF6F8FF)],
            ),
            border: Border.all(
              color: const Color(0xFF4F46E5).withValues(alpha: isDark ? 0.3 : 0.2),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF4F46E5).withValues(alpha: isDark ? 0.3 : 0.15),
                blurRadius: 36,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4F46E5).withValues(alpha: 0.4),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.lock_outline_rounded, color: Colors.white, size: 34),
              ),
              const SizedBox(height: 24),

              Text(
                'AI Access Required',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.055)
                      : const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF4F46E5).withValues(alpha: isDark ? 0.25 : 0.18),
                  ),
                ),
                child: Text(
                  'Smart Search and OCR Scanner are premium AI features.\n\nTo activate AI on your account, please contact the MediPackages Team.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: isDark ? Colors.white70 : const Color(0xFF374151),
                    height: 1.6,
                  ),
                ),
              ),
              const SizedBox(height: 10),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.verified_rounded, size: 13,
                      color: const Color(0xFF4F46E5).withValues(alpha: 0.7)),
                  const SizedBox(width: 5),
                  Text(
                    'Access managed by your Super Admin',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: const Color(0xFF4F46E5).withValues(alpha: 0.7),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _launchAiAccessEmailRequest(context),
                  icon: const Icon(Icons.mail_outline_rounded, size: 18),
                  label: const Text('Send Mail for AI Access',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF4F46E5),
                    side: BorderSide(
                      color: const Color(0xFF4F46E5).withValues(alpha: 0.65),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('Go Back',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF4F46E5),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRuleViolationState(BuildContext context, String message) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final service = Provider.of<InteractiveSearchService>(context, listen: false);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.gavel_rounded, color: Color(0xFFF59E0B), size: 36),
              ),
              const SizedBox(height: 24),
              Text(
                'Rule Restriction Detected',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
                ),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.6,
                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lightbulb_outline_rounded, color: Colors.amber[700] ?? Colors.amber, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Suggested Actions / Alternatives',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ..._getAlternativesForViolation(message).map((alt) => Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
                          Expanded(
                            child: Text(
                              alt,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark ? Colors.grey[300] : Colors.grey[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                    )),
                  ],
                ),
              ),

              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst), // Send back to home screen
                  icon: const Icon(Icons.undo_rounded, size: 20),
                  label: const Text('Change Selection', style: TextStyle(fontWeight: FontWeight.w800)),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF00C853), // Green priority
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    // CLEAR ERROR but DON'T undo anything - user wants to proceed
                    service.clearError();
                  },
                  icon: const Icon(Icons.check_circle_outlined, size: 20),
                  label: const Text('Continue Anyway', style: TextStyle(fontWeight: FontWeight.w800)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    side: BorderSide(color: isDark ? Colors.white24 : Colors.grey[400]!),
                    foregroundColor: isDark ? Colors.white70 : Colors.grey[700],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<String> _getAlternativesForViolation(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('stand-alone') || lower.contains('standalone')) {
      return [
        'Remove other selections to keep this package as a stand-alone option.',
        'Select a compatible multi-package procedure instead.',
      ];
    } else if (lower.contains('add-on') || lower.contains('addon') || lower.contains('primary package required')) {
      return [
        'Select a main surgical or medical procedure from the primary list first, then append this add-on.',
        'Check if this package can be billed as a standalone procedure under a different code.',
      ];
    } else if (lower.contains('extended length of stay') || lower.contains('los') || lower.contains('length of stay')) {
      return [
        'Change the primary selection to a surgical procedure.',
        'Choose a regular conservative management package that doesn\'t violate LOS restrictions.',
      ];
    } else {
      return [
        'Review PMJAY guidelines for compatible packages under this specialty.',
        'Consider splitting the procedures into separate sessions if clinically appropriate.',
      ];
    }
  }

  Widget _buildErrorState(BuildContext context, String message) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.06),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.error_outline_rounded, color: Colors.grey[500], size: 32),
              ),
              const SizedBox(height: 20),
              Text(
                'Something went wrong',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey[600],
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Understood & Go Back', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepFlow(BuildContext context, InteractiveSearchService service) {
    final step = service.currentStep!;
    
    // Calculate accurate display step numbers using backend-provided term_index.
    // Each parsed term gets one display step, plus one final add-on step.
    final totalDisplaySteps = service.parsedTerms.isNotEmpty ? service.parsedTerms.length + 1 : 2;
    int displayStepNumber;
    if (_isAddonStep(step)) {
      // Add-on step is always the last display step
      displayStepNumber = totalDisplaySteps;
    } else if (step.context != null && step.context!['term_index'] != null) {
      // Term selection steps: use term_index directly (0-based → 1-based)
      displayStepNumber = (step.context!['term_index'] as int) + 1;
    } else if (_isImplantStep(step)) {
      // Dynamically inserted strat/implant steps: match intent_term to find parent term index
      final intentTerm = step.context?['intent_term'] as String?;
      if (intentTerm != null && service.parsedTerms.isNotEmpty) {
        final idx = service.parsedTerms.indexWhere(
          (t) => t.toLowerCase() == intentTerm.toLowerCase(),
        );
        displayStepNumber = idx >= 0 ? idx + 1 : 1;
      } else {
        displayStepNumber = 1;
      }
    } else {
      // Fallback for unknown steps
      displayStepNumber = (step.stepNumber).clamp(1, totalDisplaySteps);
    }
    
    final progress = displayStepNumber / totalDisplaySteps;
    final accentColor = _isAddonStep(step)
        ? const Color(0xFF0EA5E9)
        : Theme.of(context).colorScheme.primary;
    final isMainStep = !_isAddonStep(step) && !_isImplantStep(step);
    final hasMultipleTerms = service.parsedTerms.length > 1;

    final isAddon = _isAddonStep(step);
    final topActions = service.currentOptions
        .where((o) {
          // Always show skip on addon steps
          if (_isSkipOption(o) && isAddon) return true;
          // Hide skip on main single-term steps
          if (_isSkipOption(o) && isMainStep && !hasMultipleTerms) return false;
          return _isSkipOption(o) || _isManualOption(o);
        })
        .toList();

    // Ensure there is always a skip option available when there are multiple terms
    if (hasMultipleTerms && !topActions.any((o) => _isSkipOption(o))) {
      topActions.insert(0, SearchOption(
        id: 'skip_term',
        label: 'Skip this Term',
        description: 'Skip selecting a package for this term',
      ));
    }

    // Ensure addon steps always have a skip button even if backend didn't send one
    if (isAddon && !topActions.any((o) => _isSkipOption(o))) {
      topActions.insert(0, SearchOption(
        id: 'addon_skip',
        label: 'Skip Supportive Care',
        description: 'None of these are required. Advance to results.',
      ));
    }

    final regularOptions = service.currentOptions
        .where((o) => !_isSkipOption(o) && !_isManualOption(o))
        .toList();

    final filteredRegularOptions = regularOptions.where((o) {
      if (_stepSearchQuery.isEmpty) return true;
      final term = _stepSearchQuery.toLowerCase();
      return o.label.toLowerCase().contains(term) ||
          o.description.toLowerCase().contains(term) ||
          (o.code ?? '').toLowerCase().contains(term) ||
          (o.specialty ?? '').toLowerCase().contains(term);
    }).toList();

    // Inject manual add-on button if addon step has no manual option
    final hasManualAddonOption = topActions.any((o) => _isManualOption(o)) ||
        service.currentOptions.any((o) => _isManualOption(o));
    final showManualAddonButton = _isAddonStep(step) && !hasManualAddonOption;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (progress > 0)
            LinearProgressIndicator(
              value: progress.clamp(0, 1),
              minHeight: 4,
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (service.isProMode)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF3A82F7), Color(0xFF2456D5)],
                      ),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF3A82F7).withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome, color: Colors.white, size: 14),
                        SizedBox(width: 6),
                        Text(
                          'SmartSearch Pro AI',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Step $displayStepNumber',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$displayStepNumber of $totalDisplaySteps',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                const SizedBox(height: 6),
                Text(
                  _stepTitleWithCount(step),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: service.isProMode ? 24 : null,
                    color: service.isProMode ? Theme.of(context).colorScheme.primary : null,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  step.description,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[700],
                  ),
                ),
                if (!service.isProMode) ...[
                  const SizedBox(height: 12),
                  _buildInteractiveProPromo(context),
                ],
              ],
            ),
          ),

          if (topActions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: Row(
                children: [
                   ...topActions.asMap().entries.map((entry) {
                      final isLast = entry.key == topActions.length - 1 && !showManualAddonButton;
                      return Expanded(
                        child: Padding(
                           padding: EdgeInsets.only(right: isLast ? 0 : 8),
                           child: _buildQuickActionButton(context, service, entry.value),
                        ),
                      );
                   }),
                  if (showManualAddonButton)
                    Expanded(
                      child: _buildQuickActionButton(
                        context,
                        service,
                        SearchOption(
                          id: 'manual_add_addon',
                          label: 'Add Manually',
                          description: 'Pick add-on package manually',
                        ),
                      ),
                    ),
                ],
              ),
            ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                if (regularOptions.isNotEmpty && regularOptions.length > 3) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextField(
                      controller: _stepSearchController,
                      onChanged: (val) {
                        setState(() {
                          _stepSearchQuery = val;
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Search/filter options by name, code or specialty...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _stepSearchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _stepSearchController.clear();
                                  setState(() {
                                    _stepSearchQuery = '';
                                  });
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
                if (filteredRegularOptions.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        _stepSearchQuery.isNotEmpty
                            ? 'No options match your search.'
                            : (topActions.isNotEmpty
                                ? 'Use action buttons above to continue.'
                                : 'No options were returned for this step. Please go back and try a different selection.'),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  )
                else
                  for (int i = 0; i < filteredRegularOptions.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _buildOptionCard(context, service, filteredRegularOptions[i]),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSchemeToggle(BuildContext context, InteractiveSearchService service) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentScheme = _selectedScheme ?? 'maa';

    return Container(
      height: 34,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFE2E8F0),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildToggleOption(
            label: 'MAA Yojana',
            isSelected: currentScheme == 'maa',
            onTap: () => _updateActiveScheme(service, 'maa'),
          ),
          const SizedBox(width: 2),
          _buildToggleOption(
            label: 'PMJAY',
            isSelected: currentScheme == 'pmjay',
            onTap: () => _updateActiveScheme(service, 'pmjay'),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleOption({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? (const Color(0xFFF59E0B)) // Premium Gold
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey.shade500,
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.25,
          ),
        ),
      ),
    );
  }

  Future<void> _updateActiveScheme(InteractiveSearchService service, String scheme) async {
    if (_selectedScheme == scheme) return;
    setState(() {
      _selectedScheme = scheme;
    });
    
    // Restart search with the new scheme
    _startSearch();
  }

  Widget _buildQuickActionButton(
    BuildContext context,
    InteractiveSearchService service,
    SearchOption option,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSkip = _isSkipOption(option);
    final isAddonStep = service.currentStep != null && _isAddonStep(service.currentStep!);
    final buttonLabel = isSkip && isAddonStep ? 'Skip Add On Packages' : option.label;
    
    final baseColor = isSkip ? const Color(0xFFF59E0B) : const Color(0xFF3B82F6);
    final bgColor = isDark ? baseColor.withValues(alpha: 0.12) : baseColor.withValues(alpha: 0.08);
    final borderColor = isDark ? baseColor.withValues(alpha: 0.4) : baseColor.withValues(alpha: 0.25);
    final textColor = isDark 
        ? (isSkip ? const Color(0xFFFFD369) : const Color(0xFF93C5FD))
        : (isSkip ? const Color(0xFFC2410C) : const Color(0xFF1D4ED8)); 

    return Container(
      decoration: BoxDecoration(
        boxShadow: isDark ? [
          BoxShadow(
            color: baseColor.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ] : [],
        borderRadius: BorderRadius.circular(14),
      ),
      child: OutlinedButton(
        onPressed: service.isLoading ? null : () => _selectOption(context, service, option.id),
        style: OutlinedButton.styleFrom(
          backgroundColor: bgColor,
          foregroundColor: textColor,
          side: BorderSide(color: borderColor, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isSkip ? Icons.fast_forward_rounded : Icons.manage_search_rounded, size: 18),
            const SizedBox(width: 4),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  buttonLabel.contains('Manually') ? 'Add Manually' : (isSkip ? 'Skip Step' : buttonLabel),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: 0.3),
                  maxLines: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionCard(
    BuildContext context,
    InteractiveSearchService service,
    SearchOption option,
  ) {
    final theme = Theme.of(context);
    final optionCode = (option.code ?? '').trim().isNotEmpty
        ? (option.code ?? '').trim()
        : _codeFromOptionId(option.id);
    
    // Aggressive cleaning and deduplication
    final rawLabel = option.label.trim();
    final allPieces = <String>[];
    allPieces.addAll(rawLabel.split('|'));
    allPieces.addAll(option.description.split(RegExp(r'\||\n|•')));
    
    bool isGovtReserved = false;
    final uniqueDisplayPieces = <String>[];
    final seenNormalized = <String>{};
    
    // Robust Govt Reserve check
    final govtReserveRegex = RegExp(r'\s*-\s*\(?\s*Govt\.?\s*Reserv(?:e|ed)\s*\)?', caseSensitive: false);
    final govtReserveSimpleRegex = RegExp(r'\(?\s*Govt\.?\s*Reserv(?:e|ed)\s*\)?', caseSensitive: false);

    for (var piece in allPieces) {
      String clean = piece.trim().replaceFirst(RegExp(r'\[[^\]]+\]'), '').trim();
      
      if (clean.contains(RegExp(r'Govt\.?\s*Reserv', caseSensitive: false))) {
        isGovtReserved = true;
        clean = clean.replaceAll(govtReserveRegex, '').trim();
        clean = clean.replaceAll(govtReserveSimpleRegex, '').trim();
      }

      // Final cleanup to remove trailing hyphens or debris after stripping
      if (clean.endsWith('-')) clean = clean.substring(0, clean.length - 1).trim();

      if (clean.isNotEmpty && seenNormalized.add(clean.toLowerCase())) {
        uniqueDisplayPieces.add(clean);
      }
    }

    String cleanLabel = uniqueDisplayPieces.isNotEmpty ? uniqueDisplayPieces.first : rawLabel.replaceFirst(RegExp(r'\[[^\]]+\]'), '').trim();
    // Clean up leading hyphens, bullets, etc. from title
    cleanLabel = cleanLabel.replaceFirst(RegExp(r'^[-•.]\s*'), '').trim();
    
    final subDetails = uniqueDisplayPieces.length > 1 ? uniqueDisplayPieces.sublist(1) : <String>[];
    final cleanDescription = subDetails.isNotEmpty ? subDetails.join(' • ') : '';

    final packageType = _resolvePackageTypeLabel(
      name: option.label,
      category: option.description,
      stratification: option.reasoning ?? '',
    );
    final packageTypeColor = _packageTypeColor(packageType);
    final isDark = theme.brightness == Brightness.dark;

    final stepNum = service.currentStep?.stepNumber ?? 0;
    final isSelected = service.selections['step_$stepNum'] == option.id;
    final fullPkg = _getPackageByCode(_extractPackageCode({
      'code': option.code, 
      'id': option.id, 
      'name': option.label
    }));

    return Card(
      elevation: isSelected ? 2 : 0,
      clipBehavior: Clip.antiAlias, // Ensure ripple doesn't bleed out
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected 
              ? theme.colorScheme.primary 
              : theme.dividerColor.withValues(alpha: 0.08),
          width: isSelected ? 2 : 1,
        ),
      ),
      color: isSelected 
          ? (isDark ? theme.colorScheme.primary.withValues(alpha: 0.12) : theme.colorScheme.primary.withValues(alpha: 0.04))
          : null,
      child: InkWell(
        onTap: (service.isLoading || isSelected)
            ? null
            : () => _selectOption(context, service, option.id),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (optionCode.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              optionCode,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        Text(
                          cleanLabel,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: isDark ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.check_circle_rounded, color: theme.colorScheme.primary, size: 24),
                  ],
                  if (option.rate != null && option.rate! > 0) ...[
                    const SizedBox(width: 12),
                    Text(
                      '₹${option.rate!.toStringAsFixed(0)}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: const Color(0xFF10B981),
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                  ],
                ],
              ),
              if (cleanDescription.isNotEmpty) ...[
                const SizedBox(height: 10),
                Builder(
                  builder: (context) {
                    final key = option.code ?? option.id;
                    final isExpanded = _expandedOptionDescriptions.contains(key);
                    
                    final isLong = (fullPkg != null && fullPkg.packageName.length > 50) || cleanDescription.length > 70;
                    
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isExpanded && fullPkg != null ? fullPkg.packageName : cleanDescription,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isDark ? Colors.grey[200] : Colors.grey[800],
                                  height: 1.6,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: isExpanded ? null : 3,
                                overflow: isExpanded ? null : TextOverflow.ellipsis,
                              ),
                              if (isExpanded && fullPkg != null) ...[
                                const Divider(height: 16, thickness: 0.5),
                                Row(
                                  children: [
                                    Icon(Icons.medical_services_outlined, size: 14, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: RichText(
                                        text: TextSpan(
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                                            height: 1.4,
                                            fontFamily: 'Roboto',
                                          ),
                                          children: [
                                            const TextSpan(
                                              text: 'Specialty: ',
                                              style: TextStyle(fontWeight: FontWeight.bold),
                                            ),
                                            TextSpan(text: fullPkg.speciality),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (fullPkg.preAuthDocument.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(Icons.assignment_add, size: 14, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Pre-auth: ${fullPkg.preAuthDocument.replaceAll('\n', ', ')}',
                                          style: TextStyle(fontSize: 11.5, color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569)),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                if (fullPkg.claimDocument.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(Icons.assignment_turned_in, size: 14, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Claim: ${fullPkg.claimDocument.replaceAll('\n', ', ')}',
                                          style: TextStyle(fontSize: 11.5, color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569)),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
                      if (isLong || (fullPkg != null))
                        InkWell(
                          onTap: () {
                            setState(() {
                              if (isExpanded) {
                                _expandedOptionDescriptions.remove(key);
                              } else {
                                _expandedOptionDescriptions.add(key);
                              }
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 2),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isExpanded ? 'Show less' : 'Read more detail',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Icon(
                                  isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                  size: 16,
                                  color: theme.colorScheme.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                   Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: packageTypeColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: packageTypeColor.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      packageType,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isDark ? packageTypeColor : Color.lerp(packageTypeColor, Colors.black, 0.2),
                        fontWeight: FontWeight.w900,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  if (fullPkg != null)
                   Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      fullPkg.speciality,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isDark ? const Color(0xFF10B981) : const Color(0xFF065F46),
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  if (isGovtReserved)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.orange.withValues(alpha: 0.2)),
                      ),
                      child: Text(
                        'GOVT RESERVED',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isDark ? Colors.orange[400] : Colors.orange[900],
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  if (option.specialty != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondary.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        option.specialty!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isDark ? theme.colorScheme.secondary.withValues(alpha: 0.8) : theme.colorScheme.secondary,
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  if (option.reasoning != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text(
                        option.reasoning!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isDark ? Colors.orange[300] : Colors.orange[900],
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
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
    final appliedRules = _deriveAppliedRules(recommendation);
    final displayedTotal = _computeDisplayedSelectionTotal(recommendation);
    final hasTermGroups = recommendation.termGroups.isNotEmpty;

    // ── Merge locally-selected stratifications/implants into term groups ──
    List<TermGroup> mergedGroups = recommendation.termGroups;
    if (hasTermGroups) {
      mergedGroups = List<TermGroup>.from(recommendation.termGroups);
      final assignedStratCodes = <String>{};
      final assignedImplantCodes = <String>{};

      // First pass: match each group's main package code to local selections.
      for (int i = 0; i < mergedGroups.length; i++) {
        final group = mergedGroups[i];
        final mainCode = _normalizeCode((
          group.mainPackage?['code'] ??
          group.mainPackage?['PACKAGE CODE'] ?? ''
        ).toString().trim());

        final localStrats = mainCode.isNotEmpty
            ? (_stratificationsByMainCode[mainCode] ?? [])
            : <Map<String, dynamic>>[];
        final existingStratCodes = group.stratificationPackages
            .map((p) => (p['code'] ?? '').toString().trim().toUpperCase())
            .toSet();
        final toAddStrats = localStrats.where((p) {
          final c = (p['code'] ?? '').toString().trim().toUpperCase();
          return (c.isEmpty || !existingStratCodes.contains(c)) && !assignedStratCodes.contains(c);
        }).toList();

        final localImplants = mainCode.isNotEmpty
            ? (_implantsByMainCode[mainCode] ?? [])
            : <Map<String, dynamic>>[];
        final existingImplantCodes = group.implantPackages
            .map((p) => (p['code'] ?? '').toString().trim().toUpperCase())
            .toSet();
        final toAddImplants = localImplants.where((p) {
          final c = (p['code'] ?? '').toString().trim().toUpperCase();
          return (c.isEmpty || !existingImplantCodes.contains(c)) && !assignedImplantCodes.contains(c);
        }).toList();

        final allStrats = <Map<String, dynamic>>[...group.stratificationPackages, ...toAddStrats];
        final allImplants = <Map<String, dynamic>>[...group.implantPackages, ...toAddImplants];
        mergedGroups[i] = TermGroup(
          term: group.term,
          mainPackage: group.mainPackage,
          implantPackages: allImplants,
          stratificationPackages: allStrats,
          subtotal: _computeGroupSubtotal(group.mainPackage, allStrats, allImplants),
        );
        for (final p in toAddStrats) {
          final c = (p['code'] ?? '').toString().trim().toUpperCase();
          if (c.isNotEmpty) assignedStratCodes.add(c);
        }
        for (final p in toAddImplants) {
          final c = (p['code'] ?? '').toString().trim().toUpperCase();
          if (c.isNotEmpty) assignedImplantCodes.add(c);
        }
      }

      // Second pass: unmatched local strats go to the last group.
      final lastIdx = mergedGroups.length - 1;
      final lastGroup = mergedGroups[lastIdx];
      final lastStratCodes = lastGroup.stratificationPackages
          .map((p) => (p['code'] ?? '').toString().trim().toUpperCase())
          .toSet();
      final remaining = _selectedStratificationsInFlow.where((p) {
        final c = (p['code'] ?? '').toString().trim().toUpperCase();
        return !assignedStratCodes.contains(c) && (c.isEmpty || !lastStratCodes.contains(c));
      }).toList();
      if (remaining.isNotEmpty) {
        final allStrats = [...lastGroup.stratificationPackages, ...remaining];
        mergedGroups[lastIdx] = TermGroup(
          term: lastGroup.term,
          mainPackage: lastGroup.mainPackage,
          implantPackages: lastGroup.implantPackages,
          stratificationPackages: allStrats,
          subtotal: _computeGroupSubtotal(lastGroup.mainPackage, allStrats, lastGroup.implantPackages),
        );
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Premium header ─────────────────────────────────────────
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF059669), Color(0xFF10B981)],
              ),
            ),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.check_circle_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recommendations Ready',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Smart package selection complete',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                // Package count badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_countTotalPackages(recommendation, mergedGroups)} pkgs',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // ── TERM-GROUPED LAYOUT ─────────────────────────────────────
          if (hasTermGroups) ...[
            for (int gi = 0; gi < mergedGroups.length; gi++) ...[
              _buildTermGroupSection(context, mergedGroups[gi], gi + 1, isDark),
            ],
          ]

          // ── FLAT LAYOUT (fallback / single-term) ────────────────────
          else ...[
            if (recommendation.selectedPackages.isNotEmpty) ...[
              _buildSectionHeader(context, 'Primary Packages', Icons.medical_services_rounded, const Color(0xFF059669), isDark),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    for (int i = 0; i < recommendation.selectedPackages.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildPackageCard(
                          context,
                          'MAIN PACKAGE',
                          recommendation.selectedPackages[i],
                          const Color(0xFF059669),
                        ),
                      ),
                  ],
                ),
              ),
            ] else if (recommendation.mainPackage != null) ...[
              _buildSectionHeader(context, 'Main Package', Icons.medical_services_rounded, const Color(0xFF059669), isDark),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildPackageCard(
                  context,
                  'MAIN PACKAGE',
                  recommendation.mainPackage!,
                  const Color(0xFF059669),
                ),
              ),
            ],

            // Implant section
            if (recommendation.implantPackages.isNotEmpty) ...[
              const SizedBox(height: 4),
              _buildSectionHeader(context, 'Implant Packages (${recommendation.implantPackages.length})', Icons.settings_rounded, Colors.orange, isDark),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    for (final implant in recommendation.implantPackages)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildPackageCard(
                          context,
                          'IMPLANT',
                          implant,
                          Colors.orange,
                        ),
                      ),
                  ],
                ),
              ),
            ],

            // Stratification (merge backend packages + locally-selected)
            Builder(builder: (context) {
              final backendStrats = recommendation.stratificationPackages;
              final backendCodes = backendStrats
                  .map((p) => (p['code'] ?? p['PACKAGE CODE'] ?? '').toString().trim().toUpperCase())
                  .toSet();
              final extraStrats = _selectedStratificationsInFlow.where((p) {
                final code = (p['code'] ?? p['PACKAGE CODE'] ?? '').toString().trim().toUpperCase();
                return code.isEmpty || !backendCodes.contains(code);
              }).toList();
              final allStrats = [...backendStrats, ...extraStrats];
              if (allStrats.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  _buildSectionHeader(context, 'Stratification Packages (${allStrats.length})', Icons.layers_rounded, const Color(0xFF7C3AED), isDark),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        for (final stratification in allStrats)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _buildPackageCard(
                              context,
                              'STRATIFICATION',
                              stratification,
                              const Color(0xFF7C3AED),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ],

          // ── ADD-ONS (shared section) ────────────────────────────────
          if (recommendation.addonPackages.isNotEmpty) ...[
            const SizedBox(height: 4),
            _buildSectionHeader(context, 'Add-On Packages (${recommendation.addonPackages.length})', Icons.add_circle_outline_rounded, const Color(0xFF0EA5E9), isDark),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  for (var addon in recommendation.addonPackages)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _buildPackageCard(
                        context,
                        'ADD-ON',
                        addon,
                        const Color(0xFF0EA5E9),
                      ),
                    ),
                ],
              ),
            ),
          ],

          if (_service.isProMode) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: FilledButton.icon(
                onPressed: _showAddPackageModal,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Package'),
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                  foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],

          // ── Applied Rules ─────────────────────────────────────────
          if (appliedRules.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: isDark ? const Color(0xFF0D2818) : const Color(0xFFF0FDF4),
                  border: Border.all(
                    color: isDark ? const Color(0xFF166534) : const Color(0xFFBBF7D0),
                  ),
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.verified_rounded,
                          color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Applied Rules',
                          style: TextStyle(
                            color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D),
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (final rule in appliedRules)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '• ',
                              style: TextStyle(
                                color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                rule,
                                style: TextStyle(
                                  color: isDark ? Colors.grey[300] : const Color(0xFF374151),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // ── Violations ─────────────────────────────────────────
          if (recommendation.blockedRules.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: isDark ? const Color(0xFF2D1215) : const Color(0xFFFEF2F2),
                  border: Border.all(
                    color: isDark ? const Color(0xFF991B1B) : const Color(0xFFFECACA),
                  ),
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Rule Violations',
                          style: TextStyle(
                            color: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (var violation in recommendation.blockedRules)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '• ',
                              style: TextStyle(
                                color: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                violation,
                                style: TextStyle(
                                  color: isDark ? Colors.grey[300] : const Color(0xFF374151),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // ── Grand Total ─────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [const Color(0xFF1A2332), const Color(0xFF0F1B2D)]
                      : [const Color(0xFFF8FAFC), const Color(0xFFEFF6FF)],
                ),
                border: Border.all(
                  color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Grand Total',
                        style: TextStyle(
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'All packages combined',
                        style: TextStyle(
                          color: isDark ? Colors.grey[600] : Colors.grey[400],
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF059669).withValues(alpha: isDark ? 0.18 : 0.10),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF059669).withValues(alpha: 0.30),
                      ),
                    ),
                    child: Text(
                      displayedTotal == 0 ? '₹____' : '₹${displayedTotal.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF059669),
                        fontSize: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          if (context.read<AuthService>().isPro)
            _buildProSection(context, recommendation, mergedGroups, isDark),

          // ── Action buttons ─────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      _service.reset();
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Start Over'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final proceeds = await _confirmFinalAiSuggestion(context);
                      if (!mounted) return;
                      if (!proceeds) return;
                      await _useSelection(context, recommendation);
                    },
                    icon: const Icon(Icons.check_rounded, size: 20),
                    label: const Text('Use This Selection'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<String> _generateRequiredDocuments(FinalPackageRecommendation recommendation, List<TermGroup> mergedGroups) {
    final docs = <String>[
      'Patient PMJAY / Ayushman / Maa Card',
      'Patient Aadhaar Card or Government Photo ID',
      'Signed Patient Consent Form (Pre-Auth / Treatment)',
      'Detailed Clinical Case Summary & Doctor Prescription',
    ];

    bool hasSurgical = false;
    bool hasImplants = false;
    bool hasIcu = false;
    bool hasOrthopedic = false;

    void checkPkg(Map<String, dynamic>? pkg) {
      if (pkg == null) return;
      final name = (pkg['name'] ?? pkg['PACKAGE NAME'] ?? '').toString().toLowerCase();
      final specialty = (pkg['specialty'] ?? pkg['SPECIALITY'] ?? '').toString().toLowerCase();
      if (name.contains('surgical') || specialty.contains('surgery') || specialty.contains('surgical')) {
        hasSurgical = true;
      }
      if (name.contains('implant') || name.contains('fixation') || name.contains('arthroplasty') || name.contains('nailing') || name.contains('plating')) {
        hasImplants = true;
      }
      if (name.contains('icu') || name.contains('ventilator') || name.contains('critical care')) {
        hasIcu = true;
      }
      if (specialty.contains('ortho') || specialty.contains('orthopedic')) {
        hasOrthopedic = true;
      }
    }

    if (recommendation.mainPackage != null) checkPkg(recommendation.mainPackage);
    for (final pkg in recommendation.selectedPackages) {
      checkPkg(pkg);
    }
    for (final group in mergedGroups) {
      if (group.mainPackage != null) checkPkg(group.mainPackage);
      for (final p in group.implantPackages) {
        checkPkg(p);
        hasImplants = true;
      }
      for (final p in group.stratificationPackages) {
        checkPkg(p);
      }
    }
    for (final p in recommendation.implantPackages) {
      checkPkg(p);
      hasImplants = true;
    }
    for (final p in recommendation.stratificationPackages) {
      checkPkg(p);
    }
    for (final p in recommendation.addonPackages) {
      checkPkg(p);
    }

    if (hasSurgical) {
      docs.add('Pre-operative Clinical Photos of Patient / Surgical Site');
      docs.add('Anesthesia Fitness Certificate & Pre-Anesthetic Evaluation Sheet');
      docs.add('Post-operative Wound / Surgical Site Photos');
    }
    if (hasImplants) {
      docs.add('Original Invoice of the Implant purchased');
      docs.add('Implant Barcode / Sticker affixed to the Implant verification sheet');
      docs.add('Post-operative confirmation X-Ray / CT Scan showing implant placement');
    }
    if (hasIcu) {
      docs.add('Hourly ICU Monitoring Charts & Vital Sign Logs');
      docs.add('Daily Lab Reports (ABG, CBC, Serum Electrolytes, etc.)');
      docs.add('Ventilator Flow Sheet (if ventilator supported)');
    }
    if (hasOrthopedic) {
      docs.add('Pre-operative Diagnostic X-Rays / MRI reports');
    }

    return docs;
  }

  String _buildPreAuthCaseText(FinalPackageRecommendation recommendation, List<TermGroup> mergedGroups) {
    final buffer = StringBuffer();
    buffer.writeln('🏥 PRE-AUTH CASE FILE: SMART PACKAGE SELECTION');
    buffer.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    buffer.writeln('');
    buffer.writeln('👤 PATIENT DETAILS');
    buffer.writeln('• Scheme: ${_service.currentScheme?.toUpperCase() ?? "MAA"}');
    buffer.writeln('• Type: ${_service.patientType ?? "Adult"}');
    buffer.writeln('• Query: ${widget.initialQuery}');
    buffer.writeln('');
    
    final likelihood = recommendation.approvalLikelihood.toUpperCase();
    final likelihoodEmoji = likelihood == 'HIGH' ? '🟢' : (likelihood == 'MEDIUM' ? '🟡' : '🔴');
    buffer.writeln('$likelihoodEmoji AI APPROVAL LIKELIHOOD: $likelihood');
    buffer.writeln('');

    if (recommendation.doctorReasoning.isNotEmpty) {
      buffer.writeln('🩺 CLINICAL JUSTIFICATION');
      buffer.writeln(recommendation.doctorReasoning);
      buffer.writeln('');
    }

    buffer.writeln('📦 SELECTED PACKAGES');
    for (final group in mergedGroups) {
      buffer.writeln('');
      buffer.writeln('🔹 Term: ${group.term}');
      
      String cleanName(dynamic name) {
        var str = (name ?? '').toString();
        // Replace pipe separators with a nice nested arrow for readability
        return str.replaceAll(RegExp(r'\s*\|\s*'), '\n      ↳ ');
      }

      if (group.mainPackage != null) {
        buffer.writeln('  ✅ [Main] ${cleanName(group.mainPackage?['name'])}');
        buffer.writeln('      💰 Code: ${group.mainPackage?['code']}   |   ₹${group.mainPackage?['rate'] ?? 0}');
      }
      for (final p in group.stratificationPackages) {
        buffer.writeln('  ⚡ [Stratification] ${cleanName(p['name'])}');
        buffer.writeln('      💰 Code: ${p['code']}   |   ₹${p['rate'] ?? 0}');
      }
      for (final p in group.implantPackages) {
        buffer.writeln('  🔩 [Implant] ${cleanName(p['name'])}');
        buffer.writeln('      💰 Code: ${p['code']}   |   ₹${p['rate'] ?? 0}');
      }
      buffer.writeln('  -------------------------------------------');
      buffer.writeln('  📊 Subtotal: ₹${group.subtotal.toStringAsFixed(0)}');
    }

    if (recommendation.addonPackages.isNotEmpty) {
      buffer.writeln('');
      buffer.writeln('➕ ADD-ON PACKAGES');
      for (final p in recommendation.addonPackages) {
        buffer.writeln('  • ${p['name']}');
        buffer.writeln('      💰 Code: ${p['code']}   |   ₹${p['rate'] ?? 0}');
      }
    }

    final total = _computeDisplayedSelectionTotal(recommendation);
    buffer.writeln('');
    buffer.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    buffer.writeln('💵 GRAND TOTAL: ₹${total.toStringAsFixed(0)}');
    buffer.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    buffer.writeln('');

    buffer.writeln('📋 REQUIRED DOCUMENTS CHECKLIST');
    final docs = _generateRequiredDocuments(recommendation, mergedGroups);
    for (final docItem in docs) {
      buffer.writeln('☐ $docItem');
    }

    return buffer.toString();
  }

  Widget _buildProSection(
    BuildContext context,
    FinalPackageRecommendation recommendation,
    List<TermGroup> mergedGroups,
    bool isDark,
  ) {
    final docs = _generateRequiredDocuments(recommendation, mergedGroups);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // AI Insights removed as requested

        const SizedBox(height: 16),
        
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
              border: Border.all(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.assignment_rounded, color: Color(0xFF64748B), size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Required Pre-Auth Documents Checklist',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...docs.map((docItem) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_box_outline_blank_rounded,
                        size: 18,
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          docItem,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                )),
              ],
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    final text = _buildPreAuthCaseText(recommendation, mergedGroups);
                    ShareUtils.copyToClipboard(context, text, snackMessage: 'Case summary copied to clipboard!');
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy Case File'),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    final text = _buildPreAuthCaseText(recommendation, mergedGroups);
                    ShareUtils.shareText(text, subject: 'Pre-Auth Package Selection Summary');
                  },
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Share Case File'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.shield_rounded, color: Color(0xFF10B981), size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Data Privacy Guarantee',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'We do not store any patient data. Your searches and selections are strictly processed locally or ephemerally and are never shared with third parties.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Builds a premium section header with icon, used in the flat layout.
  Widget _buildSectionHeader(BuildContext context, String title, IconData icon, Color color, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 10),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 13,
              letterSpacing: 0.8,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 1.5,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color.withValues(alpha: 0.4), color.withValues(alpha: 0.0)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Counts total packages across all sections for the header badge.
  int _countTotalPackages(FinalPackageRecommendation recommendation, List<TermGroup> mergedGroups) {
    int count = 0;
    if (mergedGroups.isNotEmpty) {
      for (final g in mergedGroups) {
        if (g.mainPackage != null) count++;
        count += g.stratificationPackages.length;
        count += g.implantPackages.length;
      }
    } else {
      count += recommendation.selectedPackages.length;
      if (recommendation.mainPackage != null && recommendation.selectedPackages.isEmpty) count++;
      count += recommendation.implantPackages.length;
      count += recommendation.stratificationPackages.length;
    }
    count += recommendation.addonPackages.length;
    return count;
  }

  /// Builds a visually grouped section for a single search term.
  Widget _buildTermGroupSection(
    BuildContext context,
    TermGroup group,
    int index,
    bool isDark,
  ) {
    final termTitle = group.term.isNotEmpty
        ? group.term[0].toUpperCase() + group.term.substring(1)
        : 'Term $index';
    final subtotal = group.subtotal;
    final hasContent = group.mainPackage != null ||
        group.stratificationPackages.isNotEmpty ||
        group.implantPackages.isNotEmpty;
    final totalPkgCount = (group.mainPackage != null ? 1 : 0) +
        group.stratificationPackages.length +
        group.implantPackages.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(
            color: isDark ? const Color(0xFF2D3748) : const Color(0xFFE2E8F0),
          ),
          color: isDark ? const Color(0xFF1A202C) : Colors.white,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Term header ──
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [const Color(0xFF1E3A5F), const Color(0xFF234B7A)]
                      : [const Color(0xFF0EA5E9), const Color(0xFF38BDF8)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$index',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      termTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        fontSize: 15,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                  // Package count badge
                  if (totalPkgCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$totalPkgCount pkg${totalPkgCount > 1 ? 's' : ''}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            if (!hasContent)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No packages selected for this term.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
                ),
              ),

            // ── Main package ──
            if (group.mainPackage != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: _buildPackageCard(
                  context,
                  'MAIN PACKAGE',
                  group.mainPackage!,
                  const Color(0xFF059669),
                  rank: 1,
                ),
              ),

            // ── Stratification packages ──
            if (group.stratificationPackages.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                child: Row(
                  children: [
                    Icon(Icons.layers_rounded, size: 14, color: const Color(0xFF7C3AED).withValues(alpha: 0.80)),
                    const SizedBox(width: 6),
                    Text(
                      'Stratification Packages (${group.stratificationPackages.length})',
                      style: const TextStyle(
                        color: Color(0xFF7C3AED),
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(height: 1, color: const Color(0xFF7C3AED).withValues(alpha: 0.15)),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Column(
                  children: [
                    for (final strat in group.stratificationPackages)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _buildPackageCard(
                          context,
                          'STRATIFICATION',
                          strat,
                          const Color(0xFF7C3AED),
                        ),
                      ),
                  ],
                ),
              ),
            ],

            // ── Implant packages ──
            if (group.implantPackages.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                child: Row(
                  children: [
                    Icon(Icons.settings_rounded, size: 14, color: Colors.orange.withValues(alpha: 0.80)),
                    const SizedBox(width: 6),
                    Text(
                      'Implant Packages (${group.implantPackages.length})',
                      style: TextStyle(
                        color: Colors.orange[700],
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(height: 1, color: Colors.orange.withValues(alpha: 0.15)),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Column(
                  children: [
                    for (final implant in group.implantPackages)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _buildPackageCard(
                          context,
                          'IMPLANT',
                          implant,
                          Colors.orange,
                        ),
                      ),
                  ],
                ),
              ),
            ],

            // ── Subtotal row ──
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF2D3748) : const Color(0xFFF8FAFC),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(15)),
                border: Border(
                  top: BorderSide(
                    color: isDark ? const Color(0xFF374151) : const Color(0xFFE2E8F0),
                  ),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Subtotal',
                    style: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF059669).withValues(alpha: isDark ? 0.15 : 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF059669).withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      subtotal == 0 ? '₹____' : '₹${subtotal.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF059669),
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _rateFromPackageMap(Map<String, dynamic> package) {
    final raw = package['rate'] ?? package['RATE'] ?? package['Rate'];
    if (raw is num) return raw.toDouble();
    return double.tryParse((raw ?? '').toString().replaceAll(',', '').trim()) ?? 0.0;
  }

  /// Computes the subtotal for a term group from its constituent package rates.
  double _computeGroupSubtotal(
    Map<String, dynamic>? mainPackage,
    List<Map<String, dynamic>> strats,
    List<Map<String, dynamic>> implants,
  ) {
    double total = 0;
    if (mainPackage != null) total += _rateFromPackageMap(mainPackage);
    for (final p in strats) {
      total += _rateFromPackageMap(p);
    }
    for (final p in implants) {
      total += _rateFromPackageMap(p);
    }
    return total;
  }

  double _computeDisplayedSelectionTotal(FinalPackageRecommendation recommendation) {
    double total = 0.0;

    if (recommendation.selectedPackages.isNotEmpty) {
      for (final pkg in recommendation.selectedPackages) {
        total += _rateFromPackageMap(pkg);
      }
    } else if (recommendation.mainPackage != null) {
      total += _rateFromPackageMap(recommendation.mainPackage!);
    }

    if (_selectedImplantsInFlow.isNotEmpty) {
      for (final pkg in _selectedImplantsInFlow) {
        total += _rateFromPackageMap(pkg);
      }
    } else if (recommendation.implantPackage != null) {
      total += _rateFromPackageMap(recommendation.implantPackage!);
    }

    if (_selectedStratificationsInFlow.isNotEmpty) {
      for (final pkg in _selectedStratificationsInFlow) {
        total += _rateFromPackageMap(pkg);
      }
    } else if (recommendation.stratificationPackage != null) {
      total += _rateFromPackageMap(recommendation.stratificationPackage!);
    }

    for (final addon in recommendation.addonPackages) {
      total += _rateFromPackageMap(addon);
    }

    return total;
  }

  void _showAddPackageModal() {
    _stepSearchQuery = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (dialogContext) {
        String selectedAddType = 'AUTO';
        return StatefulBuilder(
          builder: (ctx, setStateModal) {
            final isDark = Theme.of(ctx).brightness == Brightness.dark;
            final modalBg = isDark ? const Color(0xFF0F172A) : Colors.white;
            final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
            final textSecondary = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF64748B);

            // Filter manual search pool based on query and selectedAddType
            final query = _stepSearchQuery.trim().toLowerCase();
            final results = _manualSearchPool.where((pkg) {
              // 1. Filter by selected type
              if (selectedAddType != 'AUTO') {
                final pCategory = pkg.packageCategory.toUpperCase();
                final code = pkg.packageCode.toUpperCase();
                
                final isImplant = pCategory == 'IMPLANT' || code.contains('-IMP');
                final isStrat = pCategory == 'STRATIFICATION' || code.contains('-STR');
                final isAddon = pCategory.contains('ADD ON') || pCategory.contains('ADD-ON') || pCategory.contains('ADDON') || pCategory.contains('EXTENDED LOS');
                final isMain = !isImplant && !isStrat && !isAddon;

                if (selectedAddType == 'IMPLANT' && !isImplant) return false;
                if (selectedAddType == 'ADDON' && !isAddon) return false;
                if (selectedAddType == 'STRATIFICATION' && !isStrat) return false;
                if (selectedAddType == 'MAIN' && !isMain) return false;
              }

              // 2. Filter by query
              if (query.isEmpty) return true;
              return pkg.packageCode.toLowerCase().contains(query) ||
                  pkg.packageName.toLowerCase().contains(query) ||
                  pkg.specialityName.toLowerCase().contains(query);
            }).take(50).toList();

            return Container(
              height: MediaQuery.of(ctx).size.height * 0.8,
              decoration: BoxDecoration(
                color: modalBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border.all(
                  color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                  width: 0.8,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey[700] : Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Search & Add Package',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: ['AUTO', 'MAIN', 'IMPLANT', 'STRATIFICATION', 'ADDON'].map((type) {
                        final isSelected = selectedAddType == type;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? Colors.white : textPrimary,
                            ),
                            selectedColor: const Color(0xFF6366F1),
                            backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
                            label: Text(type == 'AUTO' ? 'Auto-Detect' : (type == 'STRATIFICATION' ? 'Stratification' : type == 'ADDON' ? 'Add-on' : type == 'IMPLANT' ? 'Implant' : 'Main')),
                            selected: isSelected,
                            onSelected: (val) {
                              if (val) setStateModal(() => selectedAddType = type);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (val) {
                      setStateModal(() {
                        _stepSearchQuery = val;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Search by name, code or specialty...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.builder(
                      itemCount: results.length,
                      itemBuilder: (c, idx) {
                        final pkg = results[idx];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          title: Text(
                            pkg.packageName,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      pkg.packageCode,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: Theme.of(context).colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      pkg.specialityName,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: Text(
                            '₹${pkg.rate.toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: Color(0xFF10B981),
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          onTap: () {
                            Navigator.pop(dialogContext);
                            _addPackageToRecommendation(pkg.packageCode, type: selectedAddType);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  List<String> _getAllCurrentPackageCodes(FinalPackageRecommendation rec) {
    final codes = <String>{};
    void addCode(Map<String, dynamic>? p) {
      if (p == null) return;
      final c = p['code']?.toString() ?? '';
      if (c.isNotEmpty) codes.add(c);
    }
    
    addCode(rec.mainPackage);
    for (final p in rec.selectedPackages) addCode(p);
    addCode(rec.implantPackage);
    for (final p in rec.implantPackages) addCode(p);
    addCode(rec.stratificationPackage);
    for (final p in rec.stratificationPackages) addCode(p);
    for (final p in rec.addonPackages) addCode(p);
    
    for (final g in rec.termGroups) {
      addCode(g.mainPackage);
      for (final p in g.implantPackages) addCode(p);
      for (final p in g.stratificationPackages) addCode(p);
    }
    
    return codes.toList();
  }

  void _addPackageToRecommendation(String code, {String? type}) {
    if (code.isEmpty) return;
    if (type != null && type != 'AUTO') {
      _customPackageTypes[code] = type;
    }
    
    final rec = _service.finalRecommendation;
    if (rec == null) return;

    final allCodes = _getAllCurrentPackageCodes(rec);
    if (!allCodes.contains(code)) {
      allCodes.add(code);
      
      // 🧠 AI Learning: Record manual add in SSP
      InteractionIntelligenceService.recordManualAdd(
        query: _service.query ?? '',
        addedCode: code,
        featureSource: _service.isProMode ? 'pro_ssp' : 'interactive_ssp',
      );
    }

    _service.recalculateProRecommendation(allCodes, customRates: _customRates, customPackageTypes: _customPackageTypes);
  }

  Future<void> _editPackageConfiguration(
    BuildContext context,
    SearchOption selectedOption,
  ) async {
    final mainCode = (selectedOption.code ?? '').trim().isNotEmpty
        ? (selectedOption.code ?? '').trim()
        : _codeFromOptionId(selectedOption.id);
    if (mainCode.isEmpty) return;

    final smartSearchService = context.read<SmartSearchService>();
    await smartSearchService.loadPackages();
    if (!mounted) return;

    final resolved = smartSearchService.resolveImplantsAndStratifications(mainCode);
    final implantOptions = resolved['implants'] ?? const <PackageResult>[];
    final stratificationOptions = resolved['stratifications'] ?? const <PackageResult>[];
    if (implantOptions.isEmpty && stratificationOptions.isEmpty) return;

    bool confirmed = false;
    final selectedImplantPackages = <PackageResult>[];
    final selectedStratificationPackages = <PackageResult>[];

    await ImplantStratificationSelector.show(
      context: context,
      mainPackage: _toPackageResult(selectedOption, isMain: true),
      implantOptions: implantOptions,
      stratificationOptions: stratificationOptions,
      onConfirm: (_, selectedImplants, selectedStratifications) {
        confirmed = true;
        selectedImplantPackages.addAll(selectedImplants);
        selectedStratificationPackages.addAll(selectedStratifications);
      },
    );

    if (!mounted || !confirmed) return;

    final rec = _service.finalRecommendation;
    if (rec == null) return;

    final allCodes = _getAllCurrentPackageCodes(rec);
    
    final oldSubCodesToRemove = <String>{};
    for (final g in rec.termGroups) {
      if ((g.mainPackage?['code']?.toString() ?? '') == mainCode) {
        for (final p in g.implantPackages) oldSubCodesToRemove.add(p['code']?.toString() ?? '');
        for (final p in g.stratificationPackages) oldSubCodesToRemove.add(p['code']?.toString() ?? '');
      }
    }
    
    allCodes.removeWhere((c) => oldSubCodesToRemove.contains(c));
    for (final p in selectedImplantPackages) allCodes.add(p.packageCode);
    for (final p in selectedStratificationPackages) allCodes.add(p.packageCode);

    setState(() {
      final oldImplantCodes = (_implantsByMainCode[mainCode] ?? []).map((p) => (p['code'] ?? '').toString().toUpperCase()).toSet();
      final oldStratCodes = (_stratificationsByMainCode[mainCode] ?? []).map((p) => (p['code'] ?? '').toString().toUpperCase()).toSet();

      _selectedImplantsInFlow.removeWhere((p) => oldImplantCodes.contains((p['code'] ?? '').toString().toUpperCase()));
      _selectedStratificationsInFlow.removeWhere((p) => oldStratCodes.contains((p['code'] ?? '').toString().toUpperCase()));

      _implantsByMainCode[mainCode] = selectedImplantPackages.map((p) => _packageResultToSummaryMap(p, categoryLabel: 'Implant')).toList();
      _stratificationsByMainCode[mainCode] = selectedStratificationPackages.map((p) => _packageResultToSummaryMap(p, categoryLabel: 'Stratification')).toList();

      _selectedImplantsInFlow.addAll(_implantsByMainCode[mainCode]!);
      _selectedStratificationsInFlow.addAll(_stratificationsByMainCode[mainCode]!);
    });

    _service.recalculateProRecommendation(
      allCodes, 
      customRates: _customRates, 
      customPackageTypes: _customPackageTypes
    );
  }

  void _removePackage(String code) {
    if (code.isEmpty) return;
    final rec = _service.finalRecommendation;
    if (rec == null) return;
    
    final allCodes = _getAllCurrentPackageCodes(rec);
    if (allCodes.contains(code)) {
      allCodes.remove(code);
      
      // 🧠 AI Learning: Record manual remove in SSP
      InteractionIntelligenceService.recordManualRemove(
        query: _service.query ?? '',
        removedCode: code,
        featureSource: _service.isProMode ? 'pro_ssp' : 'interactive_ssp',
      );
    }
    
    setState(() {
      _customRates.remove(code);
      _customPackageTypes.remove(code);

      // Clean up local lists so client-side merge doesn't add deleted packages back
      final codeUpper = code.toUpperCase();
      _selectedImplantsInFlow.removeWhere((p) => (p['code'] ?? '').toString().toUpperCase() == codeUpper);
      _selectedStratificationsInFlow.removeWhere((p) => (p['code'] ?? '').toString().toUpperCase() == codeUpper);
      
      _implantsByMainCode.forEach((mainCode, list) {
        list.removeWhere((p) => (p['code'] ?? '').toString().toUpperCase() == codeUpper);
      });
      _stratificationsByMainCode.forEach((mainCode, list) {
        list.removeWhere((p) => (p['code'] ?? '').toString().toUpperCase() == codeUpper);
      });

      // Implement cascade deletion if parent main package is removed
      if (_implantsByMainCode.containsKey(code)) {
        final childImplants = _implantsByMainCode[code] ?? [];
        for (final child in childImplants) {
          final childCode = (child['code'] ?? '').toString().toUpperCase();
          _selectedImplantsInFlow.removeWhere((p) => (p['code'] ?? '').toString().toUpperCase() == childCode);
          allCodes.removeWhere((c) => c.toUpperCase() == childCode);
        }
        _implantsByMainCode.remove(code);
      }
      if (_stratificationsByMainCode.containsKey(code)) {
        final childStrats = _stratificationsByMainCode[code] ?? [];
        for (final child in childStrats) {
          final childCode = (child['code'] ?? '').toString().toUpperCase();
          _selectedStratificationsInFlow.removeWhere((p) => (p['code'] ?? '').toString().toUpperCase() == childCode);
          allCodes.removeWhere((c) => c.toUpperCase() == childCode);
        }
        _stratificationsByMainCode.remove(code);
      }
    });
    
    _service.recalculateProRecommendation(allCodes, customRates: _customRates, customPackageTypes: _customPackageTypes);
  }

  void _editPackageRate(String code, String title, double currentRate, {bool isDaysBased = false}) {
    if (code.isEmpty) return;
    
    double baseRate = currentRate;
    final fullPkg = _getPackageByCode(code);
    if (fullPkg != null) {
      baseRate = fullPkg.rate.toDouble();
    }
    if (baseRate == 0) baseRate = 1;

    int currentDays = (currentRate / baseRate).round();
    if (currentDays < 1) currentDays = 1;
    
    final controller = TextEditingController(text: isDaysBased ? currentDays.toString() : currentRate.toStringAsFixed(0));
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isDaysBased ? 'Enter Days: $code' : 'Edit Rate: $code'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: isDaysBased ? 'Number of Days' : 'Custom Rate (₹)',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final val = double.tryParse(controller.text);
              if (val != null && val >= 0) {
                final newRate = isDaysBased ? (baseRate * val) : val;
                setState(() {
                  _customRates[code] = newRate;
                });
                Navigator.pop(ctx);
                
                final rec = _service.finalRecommendation;
                if (rec != null) {
                  final allCodes = _getAllCurrentPackageCodes(rec);
                  _service.recalculateProRecommendation(allCodes, customRates: _customRates, customPackageTypes: _customPackageTypes);
                }
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  Widget _buildPackageCard(
    BuildContext context,
    String label,
    Map<String, dynamic> package,
    Color accentColor, {
    int rank = 0,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    num packageRate = 0;
    final rawRate = package['rate'] ?? package['RATE'] ?? package['Rate'];
    if (rawRate is num) {
      packageRate = rawRate;
    } else if (rawRate is String) {
      packageRate = num.tryParse(rawRate.replaceAll(',', '').trim()) ?? 0;
    }


    final packageNameRaw = (package['name'] ?? package['PACKAGE NAME'] ?? package['Package Name'] ?? package['code'] ?? 'Unknown').toString();
    final categoryRaw = (package['category'] ?? package['PACKAGE CATEGORY'] ?? package['PACKAGE TYPE'] ?? '').toString();
    final stratificationRaw = (package['stratification'] ?? package['PACKAGE STRATIFICATION'] ?? '').toString();
    
    // Aggressive cleaning and deduplication across all name-like fields
    final allPotentialPieces = <String>[];
    allPotentialPieces.addAll(packageNameRaw.split(RegExp(r'\||\n|•')));
    allPotentialPieces.addAll(categoryRaw.split(RegExp(r'\||\n|•')));
    
    bool isGovtReserved = false;
    final uniqueDisplayPieces = <String>[];
    final seenNormalized = <String>{};
    
    // Robust Govt Reserve check
    final govtReserveRegex = RegExp(r'\s*-\s*\(?\s*Govt\.?\s*Reserv(?:e|ed)\s*\)?', caseSensitive: false);
    final govtReserveSimpleRegex = RegExp(r'\(?\s*Govt\.?\s*Reserv(?:e|ed)\s*\)?', caseSensitive: false);

    for (var piece in allPotentialPieces) {
      String cleanPiece = piece.trim().replaceFirst(RegExp(r'\[[^\]]+\]'), '').trim();
      
      if (cleanPiece.contains(RegExp(r'Govt\.?\s*Reserv', caseSensitive: false))) {
        isGovtReserved = true;
        cleanPiece = cleanPiece.replaceAll(govtReserveRegex, '').trim();
        cleanPiece = cleanPiece.replaceAll(govtReserveSimpleRegex, '').trim();
      }

      // Final cleanup to remove trailing hyphens or debris after stripping
      if (cleanPiece.endsWith('-')) cleanPiece = cleanPiece.substring(0, cleanPiece.length - 1).trim();

      if (cleanPiece.isNotEmpty && seenNormalized.add(cleanPiece.toLowerCase())) {
        uniqueDisplayPieces.add(cleanPiece);
      }
    }

    String title = uniqueDisplayPieces.isNotEmpty ? uniqueDisplayPieces.first : packageNameRaw.replaceFirst(RegExp(r'\[[^\]]+\]'), '').trim();
    // Clean up leading hyphens, bullets, debris from result title
    title = title.replaceFirst(RegExp(r'^[-•.]\s*'), '').trim();

    // Extra details are unique lines excluding the title
    final extraDetails = uniqueDisplayPieces.length > 1 ? uniqueDisplayPieces.sublist(1) : <String>[];

    final procedureTag = stratificationRaw.isNotEmpty 
        ? stratificationRaw.replaceFirst(RegExp(r'^\[|\]$'), '') 
        : '';

    final categoryTag = (package['category'] ?? package['PACKAGE CATEGORY'] ?? package['PACKAGE TYPE'] ?? '').toString();
    final packageCode = _extractPackageCode(package);
    final fullPkgResult = _getPackageByCode(packageCode);
    final packageType = _resolvePackageTypeLabel(
      name: packageNameRaw,
      category: categoryTag,
      stratification: procedureTag,
    );
    final packageTypeColor = _packageTypeColor(packageType);

    final showStandaloneTag = packageType == 'Stand Alone';
    final normalizedProcedureTag = _isStandaloneText(procedureTag) ? '' : procedureTag;
    final normalizedCategoryTag = _isStandaloneText(categoryTag) ? '' : categoryTag;

    // Parse specialty string and only show when it has real content
    final specialtyRaw = (package['specialty'] ?? '').toString().trim();
    final hasSpecialty = specialtyRaw.isNotEmpty;

    // Build compact tags list
    final tags = <_TagData>[];
    if (packageType.isNotEmpty) {
      tags.add(_TagData(packageType, packageTypeColor, hasBorder: true));
    }
    if (isGovtReserved) {
      tags.add(const _TagData('GOVT RESERVED', Colors.orange, hasBorder: true));
    }
    if (showStandaloneTag && packageType != 'Stand Alone') {
      tags.add(const _TagData('Stand Alone', Colors.orange, hasBorder: true));
    }
    if (normalizedCategoryTag.isNotEmpty) {
      tags.add(_TagData(normalizedCategoryTag.toUpperCase(), isDark ? Colors.grey[400]! : Colors.grey[700]!));
    }

    final smartSearchService = context.read<SmartSearchService>();
    final resolvedOptions = smartSearchService.resolveImplantsAndStratifications(packageCode);
    final bool hasConfigOptions = (resolvedOptions['implants']?.isNotEmpty ?? false) || (resolvedOptions['stratifications']?.isNotEmpty ?? false);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: isDark ? const Color(0xFF1E293B).withValues(alpha: 0.7) : Colors.white,
        border: Border.all(
          color: isDark ? accentColor.withValues(alpha: 0.3) : accentColor.withValues(alpha: 0.15),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: isDark ? 0.08 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top Highlight Bar ──
            Container(
              height: 4,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [accentColor.withValues(alpha: 0.6), accentColor],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
            ),
            // ── Header Row: Code Chip + Rate ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Row(
                children: [
                  if (packageCode.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0F172A) : accentColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        packageCode,
                        style: TextStyle(
                          color: isDark ? accentColor : accentColor.withValues(alpha: 0.9),
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: isDark ? 0.20 : 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  const Spacer(),
                  (() {
                    final bool isDaysBased = title.toUpperCase().contains('ICU') ||
                        title.toUpperCase().contains('VENTILATOR') ||
                        title.toUpperCase().contains('WARD') ||
                        title.toUpperCase().contains('ROOM') ||
                        packageNameRaw.toUpperCase().contains('ICU') ||
                        packageNameRaw.toUpperCase().contains('VENTILATOR') ||
                        packageNameRaw.toUpperCase().contains('WARD') ||
                        packageNameRaw.toUpperCase().contains('ROOM');

                    return InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () {
                        if (packageCode.isNotEmpty) {
                          _editPackageRate(
                            packageCode,
                            title,
                            packageRate.toDouble(),
                            isDaysBased: isDaysBased,
                          );
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              packageRate == 0 ? '₹____' : '₹${packageRate.toStringAsFixed(0)}',
                              style: const TextStyle(
                                color: Color(0xFF10B981), // Solid emerald for price
                                fontWeight: FontWeight.w900,
                                fontSize: 19,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.edit_outlined,
                              size: 14,
                              color: Color(0xFF10B981),
                            ),
                          ],
                        ),
                      ),
                    );
                  })(),
                  if (_service.isProMode && packageCode.isNotEmpty) ...[
                    if (hasConfigOptions) ...[
                      const SizedBox(width: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: Icon(Icons.tune_rounded, color: accentColor, size: 20),
                          tooltip: 'Configure Package',
                          onPressed: () {
                            final option = SearchOption(id: packageCode, label: title, description: '', code: packageCode, reasoning: '');
                            _editPackageConfiguration(context, option);
                          },
                        ),
                      ),
                    ],
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                        tooltip: 'Remove Package',
                        onPressed: () => _removePackage(packageCode),
                      ),
                    ),
                  ],
                ],
              ),
            ),

          // ── Title Expandable ──
          Builder(
            builder: (context) {
              final cardId = '${packageCode}_${label}_${title.hashCode}';
              final isExpanded = _expandedResultCards.contains(cardId);
              final isLongTitle = title.length > 60;
              final hasExtra = extraDetails.isNotEmpty;
              final showReadMore = isLongTitle || hasExtra || hasSpecialty;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                    child: Text(
                      title,
                      maxLines: isExpanded ? null : 2,
                      overflow: isExpanded ? null : TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: isDark ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        height: 1.3,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  
                  if (isExpanded)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fullPkgResult != null 
                                ? fullPkgResult.packageName 
                                : [packageNameRaw, ...extraDetails].join(' | '),
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark ? Colors.grey[200] : Colors.grey[800],
                                height: 1.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (hasSpecialty) ...[
                              const Divider(height: 16, thickness: 0.5),
                              Row(
                                children: [
                                  Icon(Icons.medical_services_outlined, size: 14, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Specialty: ',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Flexible(
                                    child: Text(
                                      specialtyRaw,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isDark ? Colors.white70 : Colors.black87,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (fullPkgResult != null && fullPkgResult.preAuthDocument.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.assignment_add, size: 14, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'Pre-auth: ${fullPkgResult.preAuthDocument.replaceAll('\n', ', ')}',
                                      style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.black87),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (fullPkgResult != null && fullPkgResult.claimDocument.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.assignment_turned_in, size: 14, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'Claim: ${fullPkgResult.claimDocument.replaceAll('\n', ', ')}',
                                      style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.black87),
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

                  if (showReadMore)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            if (isExpanded) {
                              _expandedResultCards.remove(cardId);
                            } else {
                              _expandedResultCards.add(cardId);
                            }
                          });
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isExpanded ? 'Show less' : 'Read more details',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            Icon(
                              isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            }
          ),


          // ── Tags Row ──
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in tags)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: tag.color.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: tag.color.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      tag.label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isDark ? tag.color : Color.lerp(tag.color, Colors.black, 0.2),
                      ),
                    ),
                  ),
                if (hasSpecialty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      specialtyRaw,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isDark ? const Color(0xFF10B981) : const Color(0xFF065F46),
                      ),
                    ),
                  ),
                if (normalizedProcedureTag.isNotEmpty)
                  ...normalizedProcedureTag.split('•').map((segment) {
                    final s = segment.trim();
                    if (s.isEmpty) return const SizedBox.shrink();
                    final isBracket = s.startsWith('[') && s.endsWith(']');
                    final display = isBracket ? s.substring(1, s.length - 1) : s;
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: accentColor.withValues(alpha: 0.2)),
                      ),
                      child: Text(
                        display,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isDark ? accentColor : Color.lerp(accentColor, Colors.black, 0.2),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),

          const SizedBox(height: 12),
        ],
      ),
      ),
    );
  }

  // Helper class for tag data used in package cards.
  // Placed as a file-level class outside the state class (see below).

  String _codeFromOptionId(String optionId) {
    final id = optionId.trim();
    if (id.isEmpty) return '';
    final prefixes = ['package_', 'addon_', 'implant_', 'strat_', 'variant_'];
    for (final prefix in prefixes) {
      if (id.toLowerCase().startsWith(prefix)) {
        return id.substring(prefix.length).trim();
      }
    }
    return '';
  }

  String _extractPackageCode(Map<String, dynamic> package) {
    final raw = (package['code'] ?? package['PACKAGE CODE'] ?? package['package_code'] ?? '').toString().trim();
    if (raw.isNotEmpty) return raw;

    final id = (package['id'] ?? '').toString().trim();
    if (id.isNotEmpty) {
      final fromId = _codeFromOptionId(id);
      if (fromId.isNotEmpty) return fromId;
    }

    final name = (package['name'] ?? package['PACKAGE NAME'] ?? '').toString();
    final bracketCode = RegExp(r'\[([^\]]+)\]').firstMatch(name)?.group(1)?.trim() ?? '';
    return bracketCode;
  }

  bool _isStandaloneText(String value) {
    final text = value.toLowerCase();
    return text.contains('stand-alone') || text.contains('stand alone') || text.contains('standalone');
  }

  bool _isAddOnText(String value) {
    final text = value.toLowerCase();
    return text.contains('add-on') || text.contains('add on') || text.contains('addon') || text.contains('extended los');
  }

  String _resolvePackageTypeLabel({
    required String name,
    required String category,
    required String stratification,
  }) {
    final combined = '$name $category $stratification';
    if (_isStandaloneText(combined)) return 'Stand Alone';
    if (_isAddOnText(combined)) return 'Add On';
    return 'Regular';
  }

  Color _packageTypeColor(String label) {
    switch (label) {
      case 'Stand Alone':
        return Colors.orange;
      case 'Add On':
        return const Color(0xFF0EA5E9);
      default:
        return const Color(0xFF10B981);
    }
  }

  bool _isStandaloneRuleTarget(Map<String, dynamic>? pkg) {
    if (pkg == null) return false;
    final text = '${pkg['name'] ?? ''} ${pkg['category'] ?? ''} ${pkg['stratification'] ?? ''}'.toLowerCase();
    return text.contains('stand-alone') || text.contains('stand alone') || text.contains('standalone');
  }

  bool _isExtendedLosPackage(Map<String, dynamic> pkg) {
    final text = '${pkg['name'] ?? ''} ${pkg['category'] ?? ''}'.toLowerCase();
    return text.contains('extended los') || text.contains('extended length of stay') || text.contains('length of stay');
  }

  List<String> _deriveAppliedRules(FinalPackageRecommendation recommendation) {
    final rules = <String>[];

    if (_isStandaloneRuleTarget(recommendation.mainPackage)) {
      rules.add('Rule 2: Stand-alone package is exclusive; add-ons and implants are bypassed.');
    }

    if (recommendation.implantPackage != null && !_isStandaloneRuleTarget(recommendation.mainPackage)) {
      rules.add('Rule 4: Implant package mapped with selected procedure.');
    }

    if (recommendation.stratificationPackage != null) {
      rules.add('Stratification package selected based on main package pathway.');
    }

    if (recommendation.addonPackages.isNotEmpty) {
      final hasExtendedLos = recommendation.addonPackages.any(_isExtendedLosPackage);
      final hasRegularAddon = recommendation.addonPackages.any((p) => !_isExtendedLosPackage(p));
      if (hasRegularAddon) {
        rules.add('Rule 3: Compatible add-on package(s) included with main package.');
      }
      if (hasExtendedLos) {
        rules.add('Rule 5: Extended LOS package allowed with surgery package.');
      }
    }

    if (recommendation.blockedRules.isEmpty) {
      rules.add('Rule validation passed: no booking-rule violations found.');
    }

    final seen = <String>{};
    return rules.where((r) => seen.add(r)).toList();
  }

  Future<void> _selectOption(
    BuildContext context,
    InteractiveSearchService service,
    String optionId,
  ) async {
    if (service.isLoading) return;
    final stepNum = service.currentStep?.stepNumber ?? 0;

    SearchOption? selectedOption;
    for (final option in service.currentOptions) {
      if (option.id == optionId) {
        selectedOption = option;
        break;
      }
    }

    final isPackageLike = optionId.startsWith('package_') || optionId.startsWith('addon_') || optionId.startsWith('implant_');
    final isSkip = optionId.toLowerCase().contains('skip');
    final isManual = optionId.startsWith('manual_add');
    final stepName = service.currentStep?.stepName ?? '';

    // Track step action
    FunnelAnalyticsService.trackSmartSearchStep(
      stepNumber: stepNum,
      stepName: stepName,
      action: isSkip ? 'skip' : (isManual ? 'manual' : 'select'),
      optionId: optionId,
      optionLabel: selectedOption?.label,
    );
    if (_standaloneSelectedInFlow && isPackageLike && !isSkip) {
      if (mounted) {
        service.setError('VIOLATION: Stand-alone package cannot be combined with other packages. Please skip this step or start over.');
      }
      return;
    }

    if (_isStandaloneSelection(selectedOption)) {
      _standaloneSelectedInFlow = true;
    }

    final optionType = selectedOption == null
        ? ''
        : _resolvePackageTypeLabel(
            name: selectedOption.label,
            category: selectedOption.description,
            stratification: selectedOption.reasoning ?? '',
          );
    final isAddOnOption = optionType == 'Add On' || optionId.startsWith('addon_');
    final isExtendedLos = selectedOption != null && _isExtendedLosPackage({'name': selectedOption.label, 'category': selectedOption.description});

    // ── Pre-Backend Violation Checks ──
    if (isAddOnOption && !_primarySelectedInFlow && !optionId.startsWith('package_')) {
      await _showRuleViolationDialog(
        context,
        title: 'Add-on Selection Pending',
        message: 'Add-on packages cannot be selected as the primary procedure. Please select a main procedure first.',
        ruleLabel: 'Rule: Primary Package Required',
      );
      if (!mounted) return;
      return;
    }

    if (isExtendedLos && _primarySelectedInFlow && !_isMainSurgicalInFlow) {
      await _showRuleViolationDialog(
        context,
        title: 'Surgical Procedure Required',
        message: 'Rule 5: Extended Length of Stay (LOS) packages can only be combined with surgical procedures. The currently selected primary package is not surgical.',
        ruleLabel: 'Rule 5 Violation: Surgery Required',
      );
      if (!mounted) return;
      return;
    }

    Map<String, dynamic>? manualPackagePayload;
    if (optionId.startsWith('manual_add')) {
      final manualMode = optionId.contains('addon')
          ? _ManualSelectionMode.addon
          : _ManualSelectionMode.main;
      if (manualMode == _ManualSelectionMode.addon && !_primarySelectedInFlow) {
        await _showRuleViolationDialog(
          context,
          title: 'Primary Package Required',
          message: 'Add-on packages cannot be selected manually as the first item. Please select a main procedure first.',
          ruleLabel: 'Rule: Primary Package Required',
        );
        if (!mounted) return;
        return;
      }
      final selected = await _pickPackageManually(context, mode: manualMode);
      if (!mounted) return;
      if (selected == null) {
        return;
      }
      if (!_isValidManualPackage(selected)) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Invalid Selection'),
              content: const Text('Please select a valid package with code and name.'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    if (!mounted) return;
                  },
                  child: const Text('Close'),
                ),
              ],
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

      // Update selectedOption to reflect the manually selected package 
      // so it can trigger the Implants/Stratification bottom sheet properly!
      selectedOption = SearchOption(
        id: optionId.contains('addon') ? 'addon_${selected.packageCode}' : 'package_${selected.packageCode}',
        code: selected.packageCode,
        label: selected.packageName,
        description: selected.packageCategory,
        specialty: selected.speciality,
        rate: selected.rate.toDouble(),
        reasoning: selected.packageStratification,
      );

      final manualType = _resolvePackageTypeLabel(
        name: selected.packageName,
        category: selected.packageCategory,
        stratification: selected.packageStratification,
      );
      if (manualType == 'Add On' && !_primarySelectedInFlow && optionId.startsWith('addon_')) {
        await _showRuleViolationDialog(
          context,
          title: 'Primary Package Required',
          message: 'This manual package is an add-on. You must select a primary package first.',
          ruleLabel: 'Rule: Primary Package Required',
        );
        if (!mounted) return;
        return;
      }
    }

    final success = await service.submitSelection(
      optionId,
      manualPackage: manualPackagePayload,
    );

    if (!mounted) return;

    if (success && _isStandaloneSelection(selectedOption)) {
      await _fastForwardStandaloneSelection(service);
    }

    if (success) {
      _clearStepSearch();
      final selectedType = selectedOption == null
          ? ''
          : _resolvePackageTypeLabel(
              name: selectedOption.label,
              category: selectedOption.description,
              stratification: selectedOption.reasoning ?? '',
            );
      final pickedPrimary = selectedType == 'Regular' || selectedType == 'Stand Alone' || optionId.startsWith('package_');
      if (pickedPrimary) {
        _primarySelectedInFlow = true;
        // Simple heuristic for surgical vs medical: rate > 0 and not explicitly 'medical' or 'conservative' in text
        final lbl = selectedOption?.label.toLowerCase() ?? '';
        final isMedical = lbl.contains('medical management') || lbl.contains('conservative management');
        _isMainSurgicalInFlow = !isMedical && (selectedOption?.rate ?? 0) > 0;
      }

      final isStandalone = selectedType == 'Stand Alone';

      if (selectedOption != null && !isStandalone) {
        await _openImplantStratificationSelectorIfNeeded(
          context,
          selectedOption,
        );
        if (!mounted) return;
      }
    }

    if (!success && mounted) {
      final err = (service.error ?? '').trim();
      final lower = err.toLowerCase();
      if (_isAiLimitReachedMessage(err)) {
        return;
      }

      // Show the error via SnackBar so the user knows exactly why the selection failed.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err.isNotEmpty ? err : 'An error occurred. Please try again.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
      
      // Clear the error so the UI stays on the current step and the user can pick another option
      // without getting stuck in a full-screen error state.
      service.clearError();
    }
  }

  Future<void> _fastForwardStandaloneSelection(InteractiveSearchService service) async {
    // Backend should already complete the flow for stand-alone main selection.
    // This fallback ensures UI bypasses any accidental intermediate optional pages.
    const maxHops = 6;
    for (int i = 0; i < maxHops; i++) {
      if (service.finalRecommendation != null) return;

      final step = service.currentStep;
      if (step == null) {
        await service.getCurrentStep();
        if (service.finalRecommendation != null) return;
      }

      final current = service.currentStep;
      if (current == null) return;

      final skip = current.options.firstWhere(
        (o) => _isSkipOption(o),
        orElse: () => SearchOption(
          id: '',
          label: '',
          description: '',
        ),
      );

      if (skip.id.isEmpty) {
        await service.getCurrentStep();
        return;
      }

      final moved = await service.submitSelection(skip.id);
      if (!mounted) return;
      if (!moved) return;
    }
  }

  bool _isStandaloneSelection(SearchOption? option) {
    if (option == null) return false;
    final text = '${option.label} ${option.description} ${option.reasoning ?? ''}'.toLowerCase();
    return text.contains('stand-alone') || text.contains('stand alone') || text.contains('standalone');
  }

  Future<bool> _confirmFinalAiSuggestion(BuildContext context) async {
    final decision = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final isDark = theme.brightness == Brightness.dark;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1B24) : Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.3)),
              boxShadow: [
                BoxShadow(
                  color: Colors.blueAccent.withValues(alpha: 0.15),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blueAccent.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.auto_awesome_rounded, color: Colors.blueAccent, size: 36),
                ),
                const SizedBox(height: 20),
                Text(
                  'Please Verify',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'AI Suggestion Verification',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.blue[300] : Colors.blue[700],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.black26 : Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Please verify by yourself. This is an AI suggestion and may not always be accurate.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isDark ? Colors.white70 : Colors.black54,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Do you want to continue?',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: isDark ? Colors.grey[700]! : Colors.grey[300]!),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(
                          'Select Else',
                          style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text('Continue', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    return decision ?? false;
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
    if (pkg.packageCode.trim().isEmpty || pkg.packageName.trim().isEmpty) return false;
    
    // Hide auxiliary packages (implants/stratifications) from manual normal search
    // because they can only be added via the dedicated bottom sheet.
    final category = pkg.packageCategory.toLowerCase().trim();
    if (category.contains('stratification') || category.contains('implant')) return false;
    
    final name = pkg.packageName.toLowerCase().trim();
    if (name.startsWith('stratification') || name.startsWith('implant')) return false;
    
    return true;
  }

  List<MedicalPackage> _manualCandidatesForMode(_ManualSelectionMode mode) {
    final currentScheme = _service.currentScheme?.toLowerCase() ?? 'maa';
    final valid = _manualSearchPool.where((pkg) {
      if (!_isValidManualPackage(pkg)) return false;
      
      // Filter by scheme
      final pkgScheme = pkg.packageList.toLowerCase();
      if (currentScheme == 'pmjay' && pkgScheme != 'pmjay') return false;
      if (currentScheme != 'pmjay' && pkgScheme == 'pmjay') return false;
      
      return true;
    }).toList();
    
    final scoped = mode == _ManualSelectionMode.addon
        ? valid.where(_isAddonPackage).toList()
        : valid.where((pkg) => !_isAddonPackage(pkg)).toList();
    return scoped.isNotEmpty ? scoped : valid;
  }



  Future<MedicalPackage?> _pickPackageManually(
    BuildContext context, {
    required _ManualSelectionMode mode,
  }) async {
    await _ensureManualSearchPoolLoaded();
    if (!mounted) return null;

    final controller = TextEditingController();
    final debouncer = _Debouncer(duration: const Duration(milliseconds: 300));
    final currentScheme = _service.currentScheme?.toLowerCase() ?? 'maa';
    final allCandidates = _manualSearchPool.where((pkg) {
      if (!_isValidManualPackage(pkg)) return false;
      final pkgScheme = pkg.packageList.toLowerCase();
      if (currentScheme == 'pmjay' && pkgScheme != 'pmjay') return false;
      if (currentScheme != 'pmjay' && pkgScheme == 'pmjay') return false;
      return true;
    }).toList();
    final scopedCandidates = _manualCandidatesForMode(mode);
    bool showAll = false;
    
    // Default to the scoped (relevant) candidates without truncated limit
    List<MedicalPackage> filtered = List.from(scopedCandidates);

    return showModalBottomSheet<MedicalPackage>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            void applyFilter(String query) {
              debouncer.run(() {
                if (!dialogContext.mounted) return;
                final q = query.trim().toLowerCase();
                
                final newFiltered = q.isEmpty
                  ? List<MedicalPackage>.from(showAll ? allCandidates : scopedCandidates)
                  : (showAll ? allCandidates : scopedCandidates).where((pkg) {
                      final hay = '${pkg.packageCode} ${pkg.packageName} ${pkg.speciality} ${pkg.packageCategory}'.toLowerCase();
                      return hay.contains(q);
                    }).toList();
                
                setDialogState(() => filtered = newFiltered);
              });
            }

            final title = mode == _ManualSelectionMode.addon
                ? 'Select Add-on Manually'
                : 'Select Main Package Manually';

            return SafeArea(
              child: Container(
                height: MediaQuery.of(dialogContext).size.height * 0.90,
                decoration: BoxDecoration(
                  color: Theme.of(dialogContext).scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                ),
                child: Column(
                  children: [
                    // Handle/Header
                    Container(
                      margin: const EdgeInsets.only(top: 10),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: Theme.of(dialogContext).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 20,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  showAll 
                                    ? 'Showing all packages (${allCandidates.length} items)'
                                    : 'Showing ${mode == _ManualSelectionMode.addon ? 'Add-ons' : 'Main packages'} only (${scopedCandidates.length} items)',
                                  style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                                    color: Colors.grey[600],
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            icon: const Icon(Icons.close_rounded),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.grey[200],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        controller: controller,
                        decoration: InputDecoration(
                          hintText: 'Search code, name, specialty...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: Colors.grey[100],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(vertical: 0),
                        ),
                        onChanged: applyFilter,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text('Relevant only'),
                            selected: !showAll,
                            onSelected: (val) {
                              if (val) {
                                setDialogState(() => showAll = false);
                                applyFilter(controller.text);
                              }
                            },
                            showCheckmark: true,
                            selectedColor: Theme.of(dialogContext).colorScheme.primary.withValues(alpha: 0.12),
                            labelStyle: TextStyle(
                              color: !showAll ? Theme.of(dialogContext).colorScheme.primary : Colors.grey[700],
                              fontWeight: !showAll ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Show all'),
                            selected: showAll,
                            onSelected: (val) {
                              if (val) {
                                setDialogState(() => showAll = true);
                                applyFilter(controller.text);
                              }
                            },
                            showCheckmark: false,
                            selectedColor: Colors.grey[200],
                            labelStyle: TextStyle(
                              color: showAll ? Colors.black : Colors.grey[700],
                              fontWeight: showAll ? FontWeight.w700 : FontWeight.w500,
                            ),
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
                                                Builder(
                                                  builder: (context) {
                                                    final isExpanded = _expandedManualSearchItems.contains(pkg.packageCode);
                                                    final isLong = pkg.packageName.length > 50 || pkg.speciality.length > 40;

                                                    return Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text(
                                                          pkg.packageName,
                                                          maxLines: isExpanded ? null : 2,
                                                          overflow: isExpanded ? null : TextOverflow.ellipsis,
                                                          style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                                                            fontWeight: FontWeight.w600,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 4),
                                                        Text(
                                                          pkg.speciality,
                                                          maxLines: isExpanded ? null : 1,
                                                          overflow: isExpanded ? null : TextOverflow.ellipsis,
                                                          style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                                                            color: Colors.grey[600],
                                                          ),
                                                        ),
                                                        if (isExpanded) ...[
                                                          const SizedBox(height: 10),
                                                          Container(
                                                            width: double.infinity,
                                                            padding: const EdgeInsets.all(12),
                                                            decoration: BoxDecoration(
                                                              color: Theme.of(dialogContext).brightness == Brightness.dark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                                                              borderRadius: BorderRadius.circular(10),
                                                              border: Border.all(color: Theme.of(dialogContext).brightness == Brightness.dark ? Colors.white10 : Colors.black.withValues(alpha: 0.05)),
                                                            ),
                                                            child: Column(
                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                              children: [
                                                                Text(
                                                                  pkg.packageName,
                                                                  style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                                                                    color: Theme.of(dialogContext).brightness == Brightness.dark ? Colors.grey[200] : Colors.grey[800],
                                                                    height: 1.6,
                                                                    fontSize: 12.5,
                                                                    fontWeight: FontWeight.w500,
                                                                  ),
                                                                ),
                                                                const Divider(height: 16, thickness: 0.5),
                                                                Row(
                                                                  children: [
                                                                    Icon(Icons.medical_services_outlined, size: 14, color: Theme.of(dialogContext).brightness == Brightness.dark ? Colors.grey[400] : Colors.grey[600]),
                                                                    const SizedBox(width: 8),
                                                                    Expanded(
                                                                      child: RichText(
                                                                        text: TextSpan(
                                                                          style: TextStyle(
                                                                            fontSize: 11.5,
                                                                            color: Theme.of(dialogContext).brightness == Brightness.dark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                                                                            height: 1.4,
                                                                            fontFamily: 'Roboto',
                                                                          ),
                                                                          children: [
                                                                            const TextSpan(
                                                                              text: 'Specialty: ',
                                                                              style: TextStyle(fontWeight: FontWeight.bold),
                                                                            ),
                                                                            TextSpan(text: pkg.speciality),
                                                                          ],
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ],
                                                        
                                                        if (isLong)
                                                          InkWell(
                                                            onTap: () {
                                                              setDialogState(() {
                                                                if (isExpanded) {
                                                                  _expandedManualSearchItems.remove(pkg.packageCode);
                                                                } else {
                                                                  _expandedManualSearchItems.add(pkg.packageCode);
                                                                }
                                                              });
                                                            },
                                                            child: Padding(
                                                              padding: const EdgeInsets.symmetric(vertical: 6),
                                                              child: Row(
                                                                mainAxisSize: MainAxisSize.min,
                                                                children: [
                                                                  Text(
                                                                    isExpanded ? 'Show less' : 'Read more detail',
                                                                    style: TextStyle(
                                                                      fontSize: 11.5,
                                                                      color: Theme.of(dialogContext).colorScheme.primary,
                                                                      fontWeight: FontWeight.w800,
                                                                    ),
                                                                  ),
                                                                  Icon(
                                                                    isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                                                    size: 16,
                                                                    color: Theme.of(dialogContext).colorScheme.primary,
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ),
                                                        Row(
                                                          children: [
                                                            Container(
                                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                              decoration: BoxDecoration(
                                                                color: (isAddon ? const Color(0xFF0EA5E9) : const Color(0xFF10B981)).withValues(alpha: 0.1),
                                                                borderRadius: BorderRadius.circular(6),
                                                                border: Border.all(color: (isAddon ? const Color(0xFF0EA5E9) : const Color(0xFF10B981)).withValues(alpha: 0.2)),
                                                              ),
                                                              child: Text(
                                                                isAddon ? 'Add On' : 'Regular',
                                                                style: Theme.of(dialogContext).textTheme.labelSmall?.copyWith(
                                                                  fontSize: 9.5,
                                                                  fontWeight: FontWeight.w800,
                                                                  color: Theme.of(dialogContext).brightness == Brightness.dark 
                                                                    ? (isAddon ? const Color(0xFF38BDF8) : const Color(0xFF34D399))
                                                                    : (isAddon ? const Color(0xFF0369A1) : const Color(0xFF065F46)),
                                                                ),
                                                              ),
                                                            ),
                                                            const SizedBox(width: 8),
                                                            Container(
                                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                              decoration: BoxDecoration(
                                                                color: const Color(0xFF10B981).withValues(alpha: 0.1),
                                                                borderRadius: BorderRadius.circular(6),
                                                                border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.2)),
                                                              ),
                                                              child: Text(
                                                                pkg.speciality,
                                                                style: Theme.of(dialogContext).textTheme.labelSmall?.copyWith(
                                                                  fontSize: 9.5,
                                                                  fontWeight: FontWeight.w800,
                                                                  color: Theme.of(dialogContext).brightness == Brightness.dark 
                                                                    ? const Color(0xFF34D399)
                                                                    : const Color(0xFF065F46),
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ],
                                                    );
                                                  },
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                pkg.rate == 0 ? '₹____' : '₹${pkg.rate.toStringAsFixed(0)}',
                                                style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                                                  color: Colors.green,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: (isAddon ? Colors.orange : Colors.blue).withValues(alpha: 0.12),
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
    if (!cartService.isLoaded) {
      await cartService.loadCarts();
      if (!mounted) return;
    }

    // ── Build merged term groups (same logic as _buildFinalRecommendation) ──
    List<TermGroup> mergedGroups = List<TermGroup>.from(recommendation.termGroups);
    if (mergedGroups.isNotEmpty) {
      final assignedStratCodes = <String>{};
      final assignedImplantCodes = <String>{};
      for (int i = 0; i < mergedGroups.length; i++) {
        final group = mergedGroups[i];
        final mainCode = _normalizeCode((
          group.mainPackage?['code'] ??
          group.mainPackage?['PACKAGE CODE'] ?? ''
        ).toString().trim());
        final localStrats = mainCode.isNotEmpty
            ? (_stratificationsByMainCode[mainCode] ?? [])
            : <Map<String, dynamic>>[];
        final existingStratCodes = group.stratificationPackages
            .map((p) => (p['code'] ?? '').toString().trim().toUpperCase())
            .toSet();
        final toAddStrats = localStrats.where((p) {
          final c = (p['code'] ?? '').toString().trim().toUpperCase();
          return (c.isEmpty || !existingStratCodes.contains(c)) && !assignedStratCodes.contains(c);
        }).toList();
        final localImplants = mainCode.isNotEmpty
            ? (_implantsByMainCode[mainCode] ?? [])
            : <Map<String, dynamic>>[];
        final existingImplantCodes = group.implantPackages
            .map((p) => (p['code'] ?? '').toString().trim().toUpperCase())
            .toSet();
        final toAddImplants = localImplants.where((p) {
          final c = (p['code'] ?? '').toString().trim().toUpperCase();
          return (c.isEmpty || !existingImplantCodes.contains(c)) && !assignedImplantCodes.contains(c);
        }).toList();
        mergedGroups[i] = TermGroup(
          term: group.term,
          mainPackage: group.mainPackage,
          implantPackages: [...group.implantPackages, ...toAddImplants],
          stratificationPackages: [...group.stratificationPackages, ...toAddStrats],
          subtotal: group.subtotal,
        );
        for (final p in toAddStrats) {
          final c = (p['code'] ?? '').toString().trim().toUpperCase();
          if (c.isNotEmpty) assignedStratCodes.add(c);
        }
        for (final p in toAddImplants) {
          final c = (p['code'] ?? '').toString().trim().toUpperCase();
          if (c.isNotEmpty) assignedImplantCodes.add(c);
        }
      }
      // Unmatched local strats → last group
      if (mergedGroups.isNotEmpty) {
        final lastIdx = mergedGroups.length - 1;
        final lastGroup = mergedGroups[lastIdx];
        final lastStratCodes = lastGroup.stratificationPackages
            .map((p) => (p['code'] ?? '').toString().trim().toUpperCase())
            .toSet();
        final remaining = _selectedStratificationsInFlow.where((p) {
          final c = (p['code'] ?? '').toString().trim().toUpperCase();
          return !assignedStratCodes.contains(c) && (c.isEmpty || !lastStratCodes.contains(c));
        }).toList();
        if (remaining.isNotEmpty) {
          mergedGroups[lastIdx] = TermGroup(
            term: lastGroup.term,
            mainPackage: lastGroup.mainPackage,
            implantPackages: lastGroup.implantPackages,
            stratificationPackages: [...lastGroup.stratificationPackages, ...remaining],
            subtotal: lastGroup.subtotal,
          );
        }
      }
    }

    // ── Build packagesToSave with searchTerm ──
    final packagesToSave = <MedicalPackage>[];
    final seenCodes = <String>{};

    if (mergedGroups.isNotEmpty) {
      // Use term groups to assign searchTerm per package
      for (final group in mergedGroups) {
        final term = group.term;
        final payloads = <Map<String, dynamic>>[];
        if (group.mainPackage != null) payloads.add(group.mainPackage!);
        payloads.addAll(group.stratificationPackages);
        payloads.addAll(group.implantPackages);
        for (final payload in payloads) {
          final code = _extractPackageCode(payload).toUpperCase();
          if (code.isNotEmpty && !seenCodes.add(code)) continue;
          packagesToSave.add(_toMedicalPackage(payload, searchTerm: term));
        }
      }
      // Add add-ons (not tied to a specific term)
      for (final addon in recommendation.addonPackages) {
        final code = _extractPackageCode(addon).toUpperCase();
        if (code.isNotEmpty && !seenCodes.add(code)) continue;
        packagesToSave.add(_toMedicalPackage(addon));
      }
    } else {
      // Flat / single-term fallback
      final fallbackTerm = _service.parsedTerms.isNotEmpty ? _service.parsedTerms.first : '';
      final packagePayloads = <Map<String, dynamic>>[];
      if (recommendation.selectedPackages.isNotEmpty) {
        packagePayloads.addAll(recommendation.selectedPackages);
      } else if (recommendation.mainPackage != null) {
        packagePayloads.add(recommendation.mainPackage!);
      }
      if (_selectedImplantsInFlow.isNotEmpty) {
        packagePayloads.addAll(_selectedImplantsInFlow);
      } else if (recommendation.implantPackage != null) {
        packagePayloads.add(recommendation.implantPackage!);
      }
      if (_selectedStratificationsInFlow.isNotEmpty) {
        packagePayloads.addAll(_selectedStratificationsInFlow);
      } else if (recommendation.stratificationPackage != null) {
        packagePayloads.add(recommendation.stratificationPackage!);
      }
      for (final addon in recommendation.addonPackages) {
        packagePayloads.add(addon);
      }
      for (final payload in packagePayloads) {
        final code = _extractPackageCode(payload).toUpperCase();
        if (code.isNotEmpty && !seenCodes.add(code)) continue;
        packagesToSave.add(_toMedicalPackage(payload, searchTerm: fallbackTerm));
      }
    }

    final failedReasons = <String>{};
    for (final pkg in packagesToSave) {
      if (!mounted) return;
      final added = await cartService.addPackageToCart(pkg);
      if (!mounted) return;
      if (added) {
        // Success
      } else {
        final failure = cartService.lastAddError ?? 'Unable to add one package';
        if (cartService.lastAddWasRuleViolation) {
          final proceed = await _confirmRuleViolation(context, failure);
          if (!mounted) return;
          if (proceed) {
            final forced = await cartService.forceAddPackageToCart(pkg);
            if (!mounted) return;
            if (!forced) {
              failedReasons.add(cartService.lastAddError ?? failure);
            }
            continue;
          }
        }
        failedReasons.add(failure);
      }
    }

    if (!mounted) return;
    // Feedback provided by navigation to Cart screen and UI state
    
    final activeCartId = cartService.activeCart?.id;
    if (activeCartId != null) {
      final patientTypeToSave = _service.patientType ?? 'Adult';
      unawaited(cartService.setCartSearchQuery(activeCartId, widget.initialQuery));
      unawaited(cartService.setCartPatientType(activeCartId, patientTypeToSave));
    }

    FunnelAnalyticsService.trackSmartSearchComplete(widget.initialQuery);
    _flowCompleted = true;

    await AiUsageTrackerService.recordSmartSearch(
      promptTokens: 1,
      completionTokens: 1,
    );
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const CartScreen()),
      (_) => false,
    );
  }

  MedicalPackage _toMedicalPackage(Map<String, dynamic> pkg, {String searchTerm = ''}) {
    num parseRate(dynamic value) {
      if (value is num) return value;
      if (value is String) {
        return num.tryParse(value.replaceAll(',', '').trim()) ?? 0;
      }
      return 0;
    }

    String safeString(dynamic val, [String fallback = '']) {
      if (val == null) return fallback;
      final str = val.toString().trim();
      return str == 'null' ? fallback : str;
    }

    return MedicalPackage.fromJson({
      'SR NO': '',
      'PACKAGE CATEGORY': safeString(pkg['package_category'] ?? pkg['category'], 'Interactive Selection'),
      'SPECIALITY': safeString(pkg['specialty']),
      'PACKAGE CODE': _extractPackageCode(pkg),
      'PACKAGE NAME': safeString(pkg['name'] ?? pkg['label'], 'Selected Package'),
      'RATE': parseRate(pkg['rate'] ?? pkg['RATE']),
      'GOVT RESERVE': safeString(pkg['govt_reserve'] ?? pkg['GOVT RESERVE'], 'NO'),
      'IMPLANT': safeString(pkg['implant'] ?? pkg['IMPLANT PACKAGE'], 'NO IMPLANT'),
      'STRATIFICATION PACKAGE': safeString(pkg['stratification']),
      'pre_investigations': safeString(pkg['pre_auth_document'] ?? pkg['preAuthDocument'] ?? pkg['pre_investigations']),
      'post_investigations': safeString(pkg['claim_document'] ?? pkg['claimDocument'] ?? pkg['post_investigations']),
      'PREAUTH REQUIRED': safeString(pkg['preauth_required'] ?? pkg['PREAUTH REQUIRED']),
      'IS APPLICABLE IN STATE': safeString(pkg['is_applicable_in_state'] ?? pkg['IS APPLICABLE IN STATE']),
      'RF PERCENTAGE': parseRate(pkg['rf_percentage'] ?? pkg['RF PERCENTAGE'] ?? 0),
      'SEARCH_TERM': searchTerm,
    });
  }

  Widget _buildInteractiveProPromo(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return GestureDetector(
      onTap: () => ProLockedOverlay.show(context, featureName: 'AI Autopilot'),
      child: Container(
        margin: const EdgeInsets.only(top: 8, bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [
                    const Color(0xFF6366F1).withValues(alpha: 0.12),
                    const Color(0xFF8B5CF6).withValues(alpha: 0.12),
                  ]
                : [
                    const Color(0xFFEEF2FF),
                    const Color(0xFFF5F3FF),
                  ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF6366F1).withValues(alpha: isDark ? 0.35 : 0.22),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Color(0xFF6366F1),
                size: 16,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Unlock AI Autopilot ⚡',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF6366F1),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Automatically select packages & resolve claim rules in 1-tap.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark ? Colors.white70 : const Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 12,
              color: Color(0xFF6366F1),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _aiStatusSubscription?.cancel();
    if (!_flowCompleted && _initialized) {
      FunnelAnalyticsService.trackSmartSearchAbandon(
        widget.initialQuery,
        lastStep: _service.currentStep?.stepNumber,
        lastStepName: _service.currentStep?.stepName,
      );
    }
    _service.dispose();
    _keywordController.dispose();
    _stepSearchController.dispose();
    super.dispose();
  }
}

/// Simple data holder for tag chips in package cards.
class _TagData {
  final String label;
  final Color color;
  final bool hasBorder;
  const _TagData(this.label, this.color, {this.hasBorder = false});
}
