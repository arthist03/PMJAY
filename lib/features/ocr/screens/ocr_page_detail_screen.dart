import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../utils/share_utils.dart';

import '../models/ocr_result.dart';
import '../providers/ocr_provider.dart';
import '../services/ocr_service.dart';
import '../utils/ocr_theme.dart';
import '../utils/ocr_animations.dart';
import 'ocr_packages_screen.dart';

class OcrPageDetailScreen extends StatelessWidget {
  final OcrPageResult result;
  final OcrProvider provider;

  const OcrPageDetailScreen({
    super.key,
    required this.result,
    required this.provider,
  });

  void _handleCopyAll() {
    Clipboard.setData(ClipboardData(text: ShareUtils.appendBranding(result.structuredText)));
    HapticFeedback.lightImpact();
  }

  void _handleShareAll() {
    ShareUtils.shareText(result.structuredText, subject: 'OCR Scanned Page ${result.pageIndex}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OcrTheme.bgPrimary(context),
      appBar: AppBar(
        backgroundColor: OcrTheme.bgPrimary(context),
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: OcrTheme.textPrimary(context)),
        title: Text(
          'Document Summary',
          style: OcrTheme.headline(context).copyWith(fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy_outlined),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: ShareUtils.appendBranding(result.structuredText)));
              HapticFeedback.lightImpact();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Summary copied to clipboard')),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.image_outlined),
            onPressed: () {
              // Show original image in dialog
              showDialog(
                context: context,
                builder: (ctx) => Dialog(
                  backgroundColor: Colors.transparent,
                  insetPadding: const EdgeInsets.all(8),
                  child: InteractiveViewer(
                    maxScale: 5.0,
                    child: Image.file(
                      File(result.imagePath),
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: _MedicalCardsTab(result: result),
    );
  }
}

// ─── Original Image Tab & Raw (Removed) ──────────────────────────────────────

// ─── Medical Data Cards Tab ──────────────────────────────────
class _MedicalCardsTab extends StatelessWidget {
  final OcrPageResult result;

  const _MedicalCardsTab({required this.result});

  @override
  Widget build(BuildContext context) {
    if (!result.hasExtractedData) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.info_outline, size: 56, color: OcrTheme.border(context)),
            const SizedBox(height: 16),
            Text('No structured data available', style: OcrTheme.body(context)),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Pending Review Banner
          if (result.isPendingReview)
            StaggeredFadeSlide(index: 0, child: _buildPendingBanner(context)),

          // Patient & Doctor Header Card
          StaggeredFadeSlide(index: 1, child: _buildPatientDoctorCard(context)),
          const SizedBox(height: 12),

          // Department Card
          if (_hasValue(result.department))
            StaggeredFadeSlide(index: 2, child: _buildDepartmentCard(context)),

          // Diagnosis Card
          if (_hasValue(result.diagnosis))
            StaggeredFadeSlide(index: 3, child: _buildDiagnosisCard(context)),

          // Chief Complaints
          if (result.chiefComplaints != null && result.chiefComplaints!.isNotEmpty)
            StaggeredFadeSlide(index: 4, child: _buildChiefComplaintsCard(context)),

          // History Card
          if (_hasValue(result.history))
            StaggeredFadeSlide(index: 5, child: _buildHistoryCard(context)),

          // Surgery Card
          if (result.surgeryRequired)
            StaggeredFadeSlide(index: 6, child: _buildSurgeryCard(context)),

          // Procedure Card
          if (result.procedureRequired)
            StaggeredFadeSlide(index: 7, child: _buildProcedureCard(context)),

          // Vitals Card
          if (result.vitals != null && result.vitals!.values.any((v) => v != null && v.toString().isNotEmpty))
            StaggeredFadeSlide(index: 8, child: _buildVitalsCard(context)),

          // Medications Card
          if (result.medications != null && result.medications!.isNotEmpty)
            StaggeredFadeSlide(index: 9, child: _buildMedicationsCard(context)),

          // Lab Tests
          if (result.labTests != null && result.labTests!.isNotEmpty)
            StaggeredFadeSlide(index: 10, child: _buildLabTestsCard(context)),

          // Follow-up
          if (_hasValue(result.followUpDate))
            StaggeredFadeSlide(index: 11, child: _buildFollowUpCard(context)),

          // Approve / Reject Buttons (only for pending review)
          if (result.isPendingReview && result.sessionId != null)
            StaggeredFadeSlide(index: 12, child: _VerificationButtons(result: result)),

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildPatientDoctorCard(BuildContext context) {
    return _CardContainer(
      context: context,
      icon: Icons.person_outline,
      title: 'Beneficiary & Provider',
      accentColor: Colors.blue,
      child: Column(
        children: [
          if (_hasValue(result.patientName))
            _field(context, 'Beneficiary Name', result.patientName!),
          if (result.patientAge != null)
            _field(context, 'Age', result.patientAge.toString()),
          if (_hasValue(result.patientGender))
            _field(context, 'Gender', result.patientGender!),
          if (_hasValue(result.doctorName))
            _field(context, 'Doctor', result.doctorName!),
          if (_hasValue(result.extractedData?['qualifications']))
            _field(context, 'Qualifications', result.extractedData!['qualifications']),
          if (_hasValue(result.clinicName))
            _field(context, 'Clinic', result.clinicName!),
          if (_hasValue(result.extractedData?['clinic_address']))
            _field(context, 'Address', result.extractedData!['clinic_address']),
          if (_hasValue(result.date))
            _field(context, 'Date', result.date!),
        ],
      ),
    );
  }

  Widget _buildDiagnosisCard(BuildContext context) {
    return _CardContainer(
      context: context,
      icon: Icons.info_outline,
      title: 'Extracted Terms',
      accentColor: Colors.orange,
      child: SelectableText(
        result.diagnosis!,
        style: OcrTheme.body(context).copyWith(fontSize: 15, height: 1.5),
      ),
    );
  }

  Widget _buildChiefComplaintsCard(BuildContext context) {
    return _CardContainer(
      context: context,
      icon: Icons.report_problem_outlined,
      title: 'Chief Complaints',
      accentColor: Colors.amber,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: result.chiefComplaints!.map<Widget>((c) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('•  ', style: OcrTheme.body(context).copyWith(fontWeight: FontWeight.bold)),
                Expanded(child: Text(c.toString(), style: OcrTheme.body(context).copyWith(fontSize: 14))),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildVitalsCard(BuildContext context) {
    final vitals = result.vitals!;
    final entries = vitals.entries.where((e) => e.value != null && e.value.toString().isNotEmpty).toList();
    if (entries.isEmpty) return const SizedBox.shrink();

    return _CardContainer(
      context: context,
      icon: Icons.monitor_heart_outlined,
      title: 'Vitals',
      accentColor: Colors.red,
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: entries.map((e) {
          final label = _vitalLabel(e.key);
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: OcrTheme.bgTertiary(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: OcrTheme.border(context)),
            ),
            child: Column(
              children: [
                Text(label, style: OcrTheme.tag(context).copyWith(fontSize: 10)),
                const SizedBox(height: 4),
                Text(
                  e.value.toString(),
                  style: OcrTheme.headline(context).copyWith(fontSize: 16),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMedicationsCard(BuildContext context) {
    return _CardContainer(
      context: context,
      icon: Icons.medication_outlined,
      title: 'Medications (${result.medications!.length})',
      accentColor: Colors.green,
      child: Column(
        children: result.medications!.asMap().entries.map<Widget>((entry) {
          final idx = entry.key;
          final med = entry.value;

          String drugName = '';
          String details = '';

          if (med is Map) {
            drugName = med['drug_name']?.toString() ?? '';
            final parts = <String>[];
            if (med['dosage'] != null && med['dosage'].toString().isNotEmpty) parts.add(med['dosage'].toString());
            if (med['frequency'] != null && med['frequency'].toString().isNotEmpty) parts.add(med['frequency'].toString());
            if (med['duration'] != null && med['duration'].toString().isNotEmpty) parts.add(med['duration'].toString());
            details = parts.join(' · ');
          } else {
            drugName = med.toString();
          }

          return Container(
            margin: EdgeInsets.only(bottom: idx < result.medications!.length - 1 ? 8 : 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: OcrTheme.bgTertiary(context),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: OcrTheme.border(context)),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      '${idx + 1}',
                      style: OcrTheme.tag(context).copyWith(color: Colors.green, fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        drugName.isNotEmpty ? drugName : 'Unknown',
                        style: OcrTheme.body(context).copyWith(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      if (details.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            details,
                            style: OcrTheme.body(context).copyWith(
                              fontSize: 12,
                              color: OcrTheme.textSecondary(context),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildLabTestsCard(BuildContext context) {
    return _CardContainer(
      context: context,
      icon: Icons.science_outlined,
      title: 'Lab Tests',
      accentColor: Colors.purple,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: result.labTests!.map<Widget>((test) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.purple.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.purple.withValues(alpha: 0.15)),
            ),
            child: Text(
              test.toString(),
              style: OcrTheme.body(context).copyWith(fontSize: 13, color: Colors.purple),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFollowUpCard(BuildContext context) {
    return _CardContainer(
      context: context,
      icon: Icons.event_outlined,
      title: 'Follow-up',
      accentColor: Colors.teal,
      child: Row(
        children: [
          const Icon(Icons.calendar_today_outlined, size: 18, color: Colors.teal),
          const SizedBox(width: 8),
          Text(result.followUpDate!, style: OcrTheme.body(context).copyWith(fontSize: 15, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildRawTextCard(BuildContext context) {
    return _CardContainer(
      context: context,
      icon: Icons.text_snippet_outlined,
      title: 'Raw Extracted Text',
      accentColor: Colors.grey,
      child: SelectableText(
        result.fullRawText!,
        style: OcrTheme.mono(context).copyWith(fontSize: 12),
      ),
    );
  }

  Widget _field(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: OcrTheme.tag(context).copyWith(fontSize: 11, color: OcrTheme.textSecondary(context)),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: OcrTheme.body(context).copyWith(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  String _vitalLabel(String key) {
    switch (key) {
      case 'bp': return 'BP';
      case 'pulse': return 'PULSE';
      case 'temperature': return 'TEMP';
      case 'spo2': return 'SpO₂';
      default: return key.toUpperCase();
    }
  }

  bool _hasValue(String? val) => val != null && val.isNotEmpty;

  // ── NEW Cards ──────────────────────────────────────────────
  Widget _buildPendingBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.pending_actions, color: Colors.amber, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'AI Doctor Summary — Please verify and approve or reject.',
              style: OcrTheme.body(context).copyWith(color: Colors.amber, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentCard(BuildContext context) {
    return _CardContainer(
      context: context,
      icon: Icons.local_hospital_outlined,
      title: 'Department',
      accentColor: Colors.indigo,
      child: Text(result.department!, style: OcrTheme.body(context).copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildHistoryCard(BuildContext context) {
    return _CardContainer(
      context: context,
      icon: Icons.history_edu_outlined,
      title: 'Past Medical History',
      accentColor: Colors.brown,
      child: SelectableText(
        result.history!,
        style: OcrTheme.body(context).copyWith(fontSize: 14, height: 1.5),
      ),
    );
  }

  Widget _buildSurgeryCard(BuildContext context) {
    return _CardContainer(
      context: context,
      icon: Icons.content_cut_outlined,
      title: 'Surgery Required ✅',
      accentColor: Colors.red,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.red, size: 18),
              const SizedBox(width: 8),
              Text('Yes — Surgery Required', style: OcrTheme.body(context).copyWith(fontWeight: FontWeight.w600, color: Colors.red)),
            ],
          ),
          if (_hasValue(result.surgeryName)) ...[
            const SizedBox(height: 8),
            Text(result.surgeryName!, style: OcrTheme.body(context).copyWith(fontSize: 15)),
          ],
        ],
      ),
    );
  }

  Widget _buildProcedureCard(BuildContext context) {
    return _CardContainer(
      context: context,
      icon: Icons.medical_information_outlined,
      title: 'Procedure Required ✅',
      accentColor: Colors.deepOrange,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.deepOrange, size: 18),
              const SizedBox(width: 8),
              Text('Yes — Procedure Required', style: OcrTheme.body(context).copyWith(fontWeight: FontWeight.w600, color: Colors.deepOrange)),
            ],
          ),
          if (_hasValue(result.procedureName)) ...[
            const SizedBox(height: 8),
            Text(result.procedureName!, style: OcrTheme.body(context).copyWith(fontSize: 15)),
          ],
        ],
      ),
    );
  }
}

// ─── Reusable Card Container ─────────────────────────────────
class _CardContainer extends StatelessWidget {
  final BuildContext context;
  final IconData icon;
  final String title;
  final Color accentColor;
  final Widget child;

  const _CardContainer({
    required this.context,
    required this.icon,
    required this.title,
    required this.accentColor,
    required this.child,
  });

  @override
  Widget build(BuildContext ctx) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: OcrTheme.cardDecoration(ctx),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.06),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(bottom: BorderSide(color: OcrTheme.border(ctx), width: 0.5)),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: accentColor),
                const SizedBox(width: 8),
                Text(title, style: OcrTheme.tag(ctx).copyWith(color: accentColor, fontSize: 12)),
              ],
            ),
          ),
          // Card Body
          Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ],
      ),
    );
  }
}

// ─── Raw Text Tab ────────────────────────────────────────────
class _RawTextTab extends StatelessWidget {
  final String text;

  const _RawTextTab({required this.text});

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.text_snippet_outlined, size: 56, color: OcrTheme.border(context)),
            const SizedBox(height: 16),
            Text('No text detected', style: OcrTheme.body(context)),
          ],
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: SelectableText(text, style: OcrTheme.mono(context)),
    );
  }
}

// ─── Verification Buttons (Approve / Reject) ─────────────────
class _VerificationButtons extends StatefulWidget {
  final OcrPageResult result;
  const _VerificationButtons({required this.result});

  @override
  State<_VerificationButtons> createState() => _VerificationButtonsState();
}

class _VerificationButtonsState extends State<_VerificationButtons> {
  bool _isLoading = false;
  String? _loadingText;
  Map<String, dynamic>? _packages;
  final _ocrService = OcrService();

  Future<void> _handleApprove() async {
    setState(() { _isLoading = true; _loadingText = 'Finding matching MAA YOJANA packages...'; });
    HapticFeedback.mediumImpact();

    final result = await _ocrService.submitFeedback(
      sessionId: widget.result.sessionId!,
      decision: 'approved',
    );

    if (mounted) {
      setState(() { _isLoading = false; _loadingText = null; });

      if (result['success'] == true && result['data'] != null) {
        final bestPkgs = result['data']['_agentic_data']?['best_packages'];
        // New structured format: { primary_packages, addon_packages, implant_packages, warnings, ... }
        if (bestPkgs is Map<String, dynamic>) {
          final primary = bestPkgs['primary_packages'] as List<dynamic>? ?? [];
          final addons = bestPkgs['addon_packages'] as List<dynamic>? ?? [];
          final implants = bestPkgs['implant_packages'] as List<dynamic>? ?? [];
          final allPkgs = [...primary, ...addons, ...implants];
          if (allPkgs.isNotEmpty) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => OcrPackagesScreen(packagesData: bestPkgs),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('✅ Approved! No matching MAA YOJANA packages found.'), backgroundColor: Colors.green),
            );
          }
        } else if (bestPkgs is List<dynamic> && bestPkgs.isNotEmpty) {
          // Fallback: old flat list format
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => OcrPackagesScreen(packagesData: {
                'primary_packages': bestPkgs,
                'addon_packages': const [],
                'implant_packages': const [],
                'warnings': const [],
              }),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Approved! No matching MAA YOJANA packages found.'), backgroundColor: Colors.green),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${result['error'] ?? 'Unknown'}'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _handleReject() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final controller = TextEditingController();
        return AlertDialog(
          backgroundColor: OcrTheme.bgSecondary(ctx),
          title: Text('Why is this incorrect?', style: OcrTheme.headline(ctx).copyWith(fontSize: 16)),
          content: TextField(
            controller: controller,
            maxLines: 3,
            style: OcrTheme.body(ctx),
            decoration: InputDecoration(
              hintText: 'e.g. Wrong beneficiary name, missing matches...',
              hintStyle: OcrTheme.body(ctx).copyWith(color: OcrTheme.textTertiary(ctx)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: OcrTheme.tag(ctx))),
            TextButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: Text('Submit', style: OcrTheme.tag(ctx).copyWith(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (reason == null) return;

    setState(() { _isLoading = true; _loadingText = 'Storing feedback & learning...'; });
    HapticFeedback.lightImpact();

    final result = await _ocrService.submitFeedback(
      sessionId: widget.result.sessionId!,
      decision: 'rejected',
      reason: reason,
    );

    if (mounted) {
      setState(() { _isLoading = false; _loadingText = null; });

      if (result['retry_available'] == true) {
        final shouldRetry = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: OcrTheme.bgSecondary(ctx),
            title: Text('Try Again?', style: OcrTheme.headline(ctx).copyWith(fontSize: 16)),
            content: Text(
              'The AI has learned from this mistake. Want to re-analyze?',
              style: OcrTheme.body(ctx),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('No', style: OcrTheme.tag(ctx))),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('Yes, Retry', style: OcrTheme.tag(ctx).copyWith(color: Colors.blue)),
              ),
            ],
          ),
        );

        if (shouldRetry == true && mounted) {
          setState(() { _isLoading = true; _loadingText = 'Re-analyzing image...'; });
          // Pop back and trigger retry (the provider will handle this)
          Navigator.pop(context, {'action': 'retry', 'sessionId': widget.result.sessionId});
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Feedback stored. Max retries reached.'), backgroundColor: Colors.orange),
        );
      }
    }
  }

  void _showPackagesDialog(List<dynamic> packages) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: OcrTheme.bgPrimary(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (ctx, scrollController) => Column(
          children: [
            Container(
              width: 40, height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '📦 ${packages.length} Matching MAA YOJANA Packages',
                style: OcrTheme.headline(ctx).copyWith(fontSize: 18),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: packages.length,
                itemBuilder: (ctx, i) {
                  final pkg = packages[i] as Map<String, dynamic>;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: OcrTheme.bgSecondary(ctx),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: OcrTheme.border(ctx)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.blue.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                pkg['source'] ?? 'MAA YOJANA',
                                style: OcrTheme.tag(ctx).copyWith(color: Colors.blue, fontSize: 10),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${pkg['alignment_score'] ?? 0}% match',
                                style: OcrTheme.tag(ctx).copyWith(color: Colors.green, fontSize: 10),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          pkg['package_name'] ?? 'Unknown Package',
                          style: OcrTheme.body(ctx).copyWith(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${pkg['speciality'] ?? ''} · ${pkg['category'] ?? ''}',
                          style: OcrTheme.body(ctx).copyWith(fontSize: 12, color: OcrTheme.textSecondary(ctx)),
                        ),
                        if (pkg['rate'] != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            '₹ ${pkg['rate'] == 0 ? '____' : pkg['rate']}',
                            style: OcrTheme.headline(ctx).copyWith(fontSize: 16, color: Colors.green),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: OcrTheme.bgSecondary(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: OcrTheme.border(context)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 8),
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(_loadingText ?? 'Processing...', style: OcrTheme.body(context)),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          // Reject Button
          Expanded(
            child: TapScale(
              onTap: _handleReject,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.close, color: Colors.red, size: 20),
                    const SizedBox(width: 8),
                    Text('Reject', style: OcrTheme.tag(context).copyWith(color: Colors.red, fontSize: 14)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Approve Button
          Expanded(
            flex: 2,
            child: TapScale(
              onTap: _handleApprove,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF00C853), Color(0xFF00E676)]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.green.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text('Approve & Find Packages', style: OcrTheme.tag(context).copyWith(color: Colors.white, fontSize: 14)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
