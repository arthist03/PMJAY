import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';

import '../../../services/cart_service.dart';
import '../../../services/data_service.dart';
import '../../../models/medical_package.dart';
import '../utils/ocr_theme.dart';
import '../../../screens/cart_screen.dart'; // Ensure correct path to cart screen if needed

class OcrPackagesScreen extends StatelessWidget {
  final List<dynamic> packagesData;

  const OcrPackagesScreen({Key? key, required this.packagesData}) : super(key: key);

  void _addPackagesToCart(BuildContext context) async {
    if (packagesData.isEmpty) return;

    final cartService = context.read<CartService>();
    final dataService = context.read<DataService>();

    // This gets or creates the cart
    await cartService.getOrCreateActiveCart();

    for (var p in packagesData) {
      final code = p['package_code']?.toString() ?? '';
      if (code.isNotEmpty) {
        // Try searching in datastore
        final matches = dataService.allData.where((pkg) => pkg.packageCode == code).toList();
        if (matches.isNotEmpty) {
          await cartService.addPackageToCart(matches.first);
        } else {
          // Add manually if not exists in full db but exists here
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
          await cartService.addPackageToCart(pkg);
        }
      }
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ All packages added to your list!'), backgroundColor: Colors.green),
      );

      // Navigate to cart/lists page
      Navigator.of(context).popUntil((route) => route.isFirst);
      Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OcrTheme.bgPrimary(context),
      appBar: AppBar(
        title: Text('Found Packages (${packagesData.length})', style: OcrTheme.headline(context).copyWith(fontSize: 18)),
        backgroundColor: OcrTheme.bgPrimary(context),
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: OcrTheme.textPrimary(context)),
      ),
      body: packagesData.isEmpty
          ? Center(
              child: Text('No packages found for this summary', style: OcrTheme.body(context)),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: packagesData.length,
              itemBuilder: (context, index) {
                final pkg = packagesData[index];
                return FadeInUp(
                  delay: Duration(milliseconds: index * 100),
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: OcrTheme.accent(context).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  pkg['source'] ?? 'PMJAY',
                                  style: OcrTheme.tag(context).copyWith(color: OcrTheme.accent(context)),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '₹${pkg['rate'] ?? '-'}',
                                style: OcrTheme.headline(context).copyWith(color: Colors.green),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(pkg['package_name'] ?? 'Unknown Package', style: OcrTheme.headline(context).copyWith(fontSize: 16)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(Icons.medical_services_outlined, size: 14, color: OcrTheme.textSecondary(context)),
                              const SizedBox(width: 4),
                              Expanded(child: Text(pkg['speciality'] ?? '-', style: OcrTheme.body(context))),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
      bottomNavigationBar: SafeArea(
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
            onPressed: packagesData.isEmpty ? null : () => _addPackagesToCart(context),
          ),
        ),
      ),
    );
  }
}
