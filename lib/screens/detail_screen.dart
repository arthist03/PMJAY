import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../models/medical_package.dart';
import '../utils/animations.dart';

class DetailScreen extends StatelessWidget {
  final MedicalPackage package;

  const DetailScreen({super.key, required this.package});

  void _copyToClipboard(BuildContext context) {
    final text = _getPackageAsText();
    Clipboard.setData(ClipboardData(text: text));
    Clipboard.setData(ClipboardData(text: text));
    showCustomSnackBar(context, 'Copied to clipboard');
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
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          package.packageCode,
          style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'monospace'),
        ),
        backgroundColor: const Color(0xFF0D9488),
        foregroundColor: Colors.white,
        actions: [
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
            StaggeredSlideFade(index: 0, child: _buildHeroHeader()),
            const SizedBox(height: 12),
            StaggeredSlideFade(index: 1, child: _buildInfoCard()),
            const SizedBox(height: 12),
            StaggeredSlideFade(index: 2, child: _buildDocumentsCard('📋 Pre-Authorization Documents', package.preAuthDocument, const Color(0xFFEFF6FF))),
            const SizedBox(height: 12),
            StaggeredSlideFade(index: 3, child: _buildDocumentsCard('📋 Claim Documents', package.claimDocument, const Color(0xFFF0FDF4))),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Hero(
            tag: 'code_${package.packageCode}', // Must match tag in HomeScreen
            child: Material(
              color: Colors.transparent,
              child: Text(
                package.packageCode,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0D9488),
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            package.packageName,
            style: const TextStyle(fontSize: 16, color: Colors.black87),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),
          Text(
            '₹ ${package.rate}',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFFF97316),
            ),
          ),
          const SizedBox(height: 16),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StaggeredSlideFade(index: 2, delay: const Duration(milliseconds: 100), offset: const Offset(0.1, 0), child: _buildBadge('CATEGORY', package.packageCategory, Colors.blueGrey)),
              StaggeredSlideFade(
                  index: 3, 
                  delay: const Duration(milliseconds: 100), 
                  offset: const Offset(0.1, 0),
                  child: _buildBadge(
                    'RESERVE: ${package.govtReserve}', 
                    package.govtReserve, 
                    package.govtReserve == 'YES' ? const Color(0xFF10B981) : const Color(0xFFF43F5E)
                  )
              ),
              if (package.implant.isNotEmpty && package.implant != 'No')
                StaggeredSlideFade(
                    index: 4, 
                    delay: const Duration(milliseconds: 100),
                    offset: const Offset(0.1, 0),
                    child: _buildBadge(
                      'IMPLANT: ${package.implant}', 
                      package.implant, 
                      (package.implant == 'YES' || package.implant == 'Yes') ? const Color(0xFF10B981) : const Color(0xFFF43F5E)
                    )
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          _buildInfoRow('Speciality', package.speciality),
          const Divider(height: 24),
          _buildInfoRow('Stratification', package.packageStratification),
          const Divider(height: 24),
          _buildInfoRow('SR No', package.srNo),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label.toUpperCase(),
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade600),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 14, color: Colors.black87),
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentsCard(String title, String content, Color bgColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 12),
          if (content.trim().isEmpty)
            Text(
              'No documents specified',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
            )
          else
            Text(
              content.trim(),
              style: const TextStyle(fontSize: 14, height: 1.5, color: Colors.black87),
            ),
        ],
      ),
    );
  }

  Widget _buildBadge(String label, String valueToCheck, Color color) {
    // Logic for outlined vs filled based on value could be here, 
    // but the prompt asked for specific color treatment which is passed in.
    // For 'NO', prompt said outlined red badge for reserve.
    // Let's refine based on prompt specifics if strict adherence is needed.
    // Prompt: "Govt Reserve: green filled YES or red outlined NO"
    
    bool isOutlined = false;
    Color displayColor = color;
    Color textColor = Colors.white;

    if (label.startsWith('RESERVE') || label.startsWith('IMPLANT')) {
       if (valueToCheck == 'NO' || valueToCheck == 'No') {
         displayColor = const Color(0xFFF43F5E); // Rose
         isOutlined = true;
         textColor = const Color(0xFFF43F5E);
       } else {
         displayColor = const Color(0xFF10B981); // Emerald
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
