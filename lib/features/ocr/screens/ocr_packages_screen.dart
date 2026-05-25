import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';

import '../../../services/cart_service.dart';
import '../../../services/data_service.dart';
import '../../../models/medical_package.dart';
import '../utils/ocr_theme.dart';
import '../../../screens/cart_screen.dart';

class OcrPackagesScreen extends StatelessWidget {
  /// Structured result: { primary_packages, addon_packages, implant_packages, warnings, ... }
  final Map<String, dynamic> packagesData;

  const OcrPackagesScreen({Key? key, required this.packagesData}) : super(key: key);

  List<dynamic> get _primary => (packagesData['primary_packages'] as List<dynamic>?) ?? [];
  List<dynamic> get _addons => (packagesData['addon_packages'] as List<dynamic>?) ?? [];
  List<dynamic> get _implants => (packagesData['implant_packages'] as List<dynamic>?) ?? [];
  List<dynamic> get _warnings => (packagesData['warnings'] as List<dynamic>?) ?? [];
  int get _totalCount => _primary.length + _addons.length + _implants.length;

  List<dynamic> get _allPackages => [..._primary, ..._addons, ..._implants];

  void _addPackagesToCart(BuildContext context) async {
    if (_allPackages.isEmpty) return;

    final cartService = context.read<CartService>();
    final dataService = context.read<DataService>();

    await cartService.getOrCreateActiveCart();
    int addedCount = 0;
    final failedReasons = <String>{};

    for (var p in _allPackages) {
      final code = p['package_code']?.toString() ?? '';
      if (code.isNotEmpty) {
        final matches = dataService.allData.where((pkg) => pkg.packageCode == code).toList();
        if (matches.isNotEmpty) {
          final added = await cartService.addPackageToCart(matches.first);
          if (added) {
            addedCount++;
          } else {
            failedReasons.add(cartService.lastAddError ?? 'Unable to add one package');
          }
        } else {
          final rateVal = p['rate'];
          num rateNum = 0;
          if (rateVal is num) {
            rateNum = rateVal;
          } else if (rateVal is String) {
            rateNum = num.tryParse(rateVal) ?? 0;
          }

          final pkg = MedicalPackage(
            srNo: '',
            packageCategory: p['category'] ?? '',
            speciality: p['speciality'] ?? '',
            specialityName: p['speciality'] ?? '',
            shortName: '',
            lityCode: 0,
            packageCode: code,
            packageName: p['package_name'] ?? 'Unknown Package',
            rate: rateNum,
            govtReserve: p['govt_reserve'] ?? 'NO',
            implant: '',
            packageStratification: '',
            preAuthDocument: p['pre_auth_documents'] ?? p['mandatory_documents'] ?? '',
            claimDocument: p['claim_documents'] ?? '',
            packageList: p['source'] == 'Robotic Surgery' ? 'Robotic' : 'Standard',
          );
          final added = await cartService.addPackageToCart(pkg);
          if (added) {
            addedCount++;
          } else {
            failedReasons.add(cartService.lastAddError ?? 'Unable to add one package');
          }
        }
      }
    }

    if (context.mounted) {
      // Feedback provided by navigation to Cart screen
      Navigator.of(context).popUntil((route) => route.isFirst);
      Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OcrTheme.bgPrimary(context),
      appBar: AppBar(
        title: Text('Found Packages ($_totalCount)', style: OcrTheme.headline(context).copyWith(fontSize: 18)),
        backgroundColor: OcrTheme.bgPrimary(context),
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: OcrTheme.textPrimary(context)),
      ),
      body: _totalCount == 0
          ? Center(child: Text('No packages found for this summary', style: OcrTheme.body(context)))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ── Warnings / Rule Alerts ──────────────────────
                if (_warnings.isNotEmpty) ...[
                  ..._warnings.asMap().entries.map((entry) {
                    return FadeInDown(
                      delay: Duration(milliseconds: entry.key * 80),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.info_outline, color: Colors.amber, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                entry.value.toString(),
                                style: OcrTheme.body(context).copyWith(fontSize: 13, color: Colors.amber.shade800),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                  const SizedBox(height: 8),
                ],

                // ── Primary Packages ─────────────────────────────
                if (_primary.isNotEmpty) ...[
                  _sectionHeader(context, '🏥 Primary Packages', _primary.length, Colors.blue),
                  ..._primary.asMap().entries.map((e) => _buildPackageCard(context, e.value, e.key, 'primary')).toList(),
                ],

                // ── Add-on Packages ──────────────────────────────
                if (_addons.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _sectionHeader(context, '➕ Add-on Packages', _addons.length, Colors.teal),
                  ..._addons.asMap().entries.map((e) => _buildPackageCard(context, e.value, e.key + _primary.length, 'addon')).toList(),
                ],

                // ── Implant Packages ─────────────────────────────
                if (_implants.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _sectionHeader(context, '🔗 Implant Packages', _implants.length, Colors.deepPurple),
                  ..._implants.asMap().entries.map((e) => _buildPackageCard(context, e.value, e.key + _primary.length + _addons.length, 'implant')).toList(),
                ],

                const SizedBox(height: 80),
              ],
            ),
      bottomNavigationBar: _totalCount == 0
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.playlist_add_check),
                  label: const Text('Add to Package List'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OcrTheme.accent(context),
                    foregroundColor: OcrTheme.accentReversed(context),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    textStyle: OcrTheme.headline(context).copyWith(fontSize: 16, color: OcrTheme.accentReversed(context)),
                  ),
                  onPressed: () => _addPackagesToCart(context),
                ),
              ),
            ),
    );
  }

  // ── Section Header ─────────────────────────────────────────────
  Widget _sectionHeader(BuildContext context, String title, int count, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 8),
          Text(title, style: OcrTheme.headline(context).copyWith(fontSize: 15, color: color)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count', style: OcrTheme.tag(context).copyWith(color: color, fontSize: 11)),
          ),
        ],
      ),
    );
  }

  // ── Package Card ───────────────────────────────────────────────
  Widget _buildPackageCard(BuildContext context, dynamic pkg, int index, String group) {
    final pkgMap = pkg as Map<String, dynamic>;
    final Color groupColor;
    final String typeLabel;
    final IconData typeIcon;

    switch (group) {
      case 'addon':
        groupColor = Colors.teal;
        typeLabel = pkgMap['package_type'] == 'extended_los' ? '🏥 Extended LOS' : '➕ Add-on';
        typeIcon = Icons.add_circle_outline;
        break;
      case 'implant':
        groupColor = Colors.deepPurple;
        typeLabel = '🔗 Implant';
        typeIcon = Icons.precision_manufacturing_outlined;
        break;
      default:
        groupColor = Colors.blue;
        typeLabel = pkgMap['package_type'] == 'standalone'
            ? '🔒 Stand-alone'
            : pkgMap['package_type'] == 'medical_management'
                ? '💊 Medical'
                : '🏥 Regular';
        typeIcon = Icons.local_hospital_outlined;
    }

    String packageName = (pkgMap['package_name'] ?? 'Unknown Package').toString();
    bool isGovtReserved = pkgMap['govt_reserve'] == 'YES';
    
    // Robust Govt Reserve check & cleaning
    final govtReserveRegex = RegExp(r'\s*-\s*\(?\s*Govt\.?\s*Reserv(?:e|ed)\s*\)?', caseSensitive: false);
    final govtReserveSimpleRegex = RegExp(r'\(?\s*Govt\.?\s*Reserv(?:e|ed)\s*\)?', caseSensitive: false);

    if (packageName.contains(RegExp(r'Govt\.?\s*Reserv', caseSensitive: false))) {
      isGovtReserved = true;
      packageName = packageName.replaceAll(govtReserveRegex, '').trim();
      packageName = packageName.replaceAll(govtReserveSimpleRegex, '').trim();
      if (packageName.endsWith('-')) packageName = packageName.substring(0, packageName.length - 1).trim();
    }

    return FadeInUp(
      delay: Duration(milliseconds: index * 80),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: OcrTheme.bgSecondary(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: OcrTheme.border(context)),
          boxShadow: [
            BoxShadow(
              color: groupColor.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Tags Row ──
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _chip(context, pkgMap['source'] ?? 'MAA YOJANA', Colors.blue),
                  _chip(context, typeLabel, groupColor),
                  _chip(context, '${pkgMap['alignment_score'] ?? 0}% match', Colors.green),
                  if (pkgMap['has_implant'] == true)
                    _chip(context, '🔗 Has Implant', Colors.deepPurple),
                  if (isGovtReserved)
                    _chip(context, 'GOVT', Colors.orange),
                ],
              ),
              const SizedBox(height: 10),

              // ── Package Name ──
              Text(
                pkgMap['package_name'] ?? 'Unknown Package',
                style: OcrTheme.headline(context).copyWith(fontSize: 14),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),

              // ── Speciality + Category ──
              Row(
                children: [
                  Icon(Icons.medical_services_outlined, size: 13, color: OcrTheme.textSecondary(context)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${pkgMap['speciality'] ?? ''} · ${pkgMap['category'] ?? ''}',
                      style: OcrTheme.body(context).copyWith(fontSize: 12, color: OcrTheme.textSecondary(context)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

              // ── Rate ──
              if (pkgMap['rate'] != null) ...[
                const SizedBox(height: 6),
                Text(
                  '₹ ${pkgMap['rate'] == 0 ? '____' : pkgMap['rate']}',
                  style: OcrTheme.headline(context).copyWith(fontSize: 16, color: Colors.green),
                ),
              ],

              // ── Package Code ──
              if (pkgMap['package_code'] != null && (pkgMap['package_code'] as String).isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Code: ${pkgMap['package_code']}',
                  style: OcrTheme.body(context).copyWith(fontSize: 11, color: OcrTheme.textTertiary(context)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ── Chip ────────────────────────────────────────────────────────
  Widget _chip(BuildContext context, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        label,
        style: OcrTheme.tag(context).copyWith(color: color, fontSize: 10),
      ),
    );
  }
}
