import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/ocr_result.dart';
import '../providers/ocr_provider.dart';
import '../utils/ocr_theme.dart';
import '../utils/ocr_animations.dart';

class OcrPageDetailScreen extends StatelessWidget {
  final OcrPageResult result;
  final OcrProvider provider;

  const OcrPageDetailScreen({
    Key? key,
    required this.result,
    required this.provider,
  }) : super(key: key);

  void _handleCopyAll() {
    Clipboard.setData(ClipboardData(text: result.structuredText));
    HapticFeedback.lightImpact();
  }

  void _handleShareAll() {
    Share.share(result.structuredText, subject: 'OCR Scanned Page ${result.pageIndex}');
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: OcrTheme.bgPrimary(context),
        appBar: AppBar(
          backgroundColor: OcrTheme.bgPrimary(context),
          elevation: 0,
          centerTitle: true,
          iconTheme: IconThemeData(color: OcrTheme.textPrimary(context)),
          title: Text(
            'Page ${result.pageIndex}',
            style: OcrTheme.headline(context).copyWith(fontSize: 18),
          ),
          actions: [
            IconButton(icon: const Icon(Icons.copy_outlined), onPressed: _handleCopyAll),
            IconButton(icon: const Icon(Icons.share_outlined), onPressed: _handleShareAll),
          ],
          bottom: TabBar(
            indicatorColor: OcrTheme.accent(context),
            indicatorWeight: 2,
            labelStyle: OcrTheme.tag(context),
            unselectedLabelStyle: OcrTheme.tag(context).copyWith(color: OcrTheme.textTertiary(context)),
            labelColor: OcrTheme.textPrimary(context),
            unselectedLabelColor: OcrTheme.textTertiary(context),
            tabs: const [
              Tab(text: 'ORIGINAL'),
              Tab(text: 'CARDS'),
              Tab(text: 'RAW'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _OriginalTab(imagePath: result.imagePath, pageIndex: result.pageIndex),
            _MedicalCardsTab(result: result),
            _RawTextTab(text: result.fullText),
          ],
        ),
      ),
    );
  }
}

// ─── Original Image Tab ──────────────────────────────────────
class _OriginalTab extends StatelessWidget {
  final String imagePath;
  final int pageIndex;

  const _OriginalTab({Key? key, required this.imagePath, required this.pageIndex}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      minScale: 0.5,
      maxScale: 5.0,
      child: Center(
        child: Hero(
          tag: 'page_$pageIndex',
          child: Image.file(
            File(imagePath),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) {
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.image_not_supported_outlined, size: 64, color: OcrTheme.textTertiary(context)),
                  const SizedBox(height: 16),
                  Text('Image no longer available', style: OcrTheme.body(context)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

// ─── Medical Data Cards Tab ──────────────────────────────────
class _MedicalCardsTab extends StatelessWidget {
  final OcrPageResult result;

  const _MedicalCardsTab({Key? key, required this.result}) : super(key: key);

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
          // Patient & Doctor Header Card
          StaggeredFadeSlide(index: 0, child: _buildPatientDoctorCard(context)),
          const SizedBox(height: 12),

          // Diagnosis Card
          if (_hasValue(result.diagnosis))
            StaggeredFadeSlide(index: 1, child: _buildDiagnosisCard(context)),

          // Chief Complaints
          if (result.chiefComplaints != null && result.chiefComplaints!.isNotEmpty)
            StaggeredFadeSlide(index: 2, child: _buildChiefComplaintsCard(context)),

          // Vitals Card
          if (result.vitals != null && result.vitals!.values.any((v) => v != null && v.toString().isNotEmpty))
            StaggeredFadeSlide(index: 3, child: _buildVitalsCard(context)),

          // Medications Card
          if (result.medications != null && result.medications!.isNotEmpty)
            StaggeredFadeSlide(index: 4, child: _buildMedicationsCard(context)),

          // Lab Tests
          if (result.labTests != null && result.labTests!.isNotEmpty)
            StaggeredFadeSlide(index: 5, child: _buildLabTestsCard(context)),

          // Follow-up
          if (_hasValue(result.followUpDate))
            StaggeredFadeSlide(index: 6, child: _buildFollowUpCard(context)),

          // Raw Text
          if (_hasValue(result.fullRawText))
            StaggeredFadeSlide(index: 7, child: _buildRawTextCard(context)),

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildPatientDoctorCard(BuildContext context) {
    return _CardContainer(
      context: context,
      icon: Icons.person_outline,
      title: 'Patient & Doctor',
      accentColor: Colors.blue,
      child: Column(
        children: [
          if (_hasValue(result.patientName))
            _field(context, 'Patient Name', result.patientName!),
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
      icon: Icons.healing_outlined,
      title: 'Diagnosis',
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
                    color: Colors.green.withOpacity(0.1),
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
              color: Colors.purple.withOpacity(0.06),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.purple.withOpacity(0.15)),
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
          Icon(Icons.calendar_today_outlined, size: 18, color: Colors.teal),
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
              color: accentColor.withOpacity(0.06),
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

  const _RawTextTab({Key? key, required this.text}) : super(key: key);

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
