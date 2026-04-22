import '../utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:animate_do/animate_do.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/page_transitions.dart';
import '../widgets/scale_button.dart';
import 'home_screen.dart';

class DisclaimerScreen extends StatefulWidget {
  const DisclaimerScreen({super.key});

  @override
  State<DisclaimerScreen> createState() => _DisclaimerScreenState();
}

class _DisclaimerScreenState extends State<DisclaimerScreen> {
  bool _isAccepted = false;

  Future<void> _completeDisclaimer() async {
    if (!_isAccepted) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('disclaimer_accepted', true);

    if (mounted) {
      // Clear all previous routes and go to Home
      Navigator.of(context).pushAndRemoveUntil(
        SlideUpRoute(page: const HomeScreen()),
        (route) => false,
      );
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: ResponsiveContent(
        child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [

              FadeInDown(
                delay: const Duration(milliseconds: 200),
                duration: const Duration(milliseconds: 600),
                child: const Text(
                  'Important Notice',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Expanded(
                child: FadeInUp(
                  duration: const Duration(milliseconds: 800),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Non-Government Disclaimer Banner ──
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF7ED),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFF97316).withOpacity(0.3)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('⚠️', style: TextStyle(fontSize: 20)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'This app is NOT affiliated with, endorsed by, or representative of any government entity including the National Health Authority (NHA), PMJAY, or any State Health Agency. '
                                  'This is an independent reference tool. It does not provide any healthcare services.',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    height: 1.5,
                                    color: Colors.orange.shade900,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // ── Privacy & Security Card ──
                        Card(
                          elevation: 0,
                          color: const Color(0xFFF0F7FF),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: const Color(0xFF0080FF).withOpacity(0.1)),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.all(16.0),
                            child: Text(
                              "All search queries remain strictly confidential within your system and are not shared externally. This application functions purely as a reference dictionary and package catalog. It does not provide medical logic, clinical suggestions, or diagnoses. We do not collect, store, or share any personal user or patient data.\n\nThe search engine serves exclusively to index and match package code terms. Please rely on proper guidelines to verify any matched codes.",
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.5,
                                color: Color(0xFF334155),
                              ),
                              textAlign: TextAlign.justify,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // ── Official Data Sources Card ──
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFF22C55E).withOpacity(0.25)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Text('🏛️', style: TextStyle(fontSize: 18)),
                                  SizedBox(width: 8),
                                  Text(
                                    'Official Data Sources',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF14532D),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Package data in this app is sourced from publicly available government datasets. Official sources:',
                                style: TextStyle(fontSize: 13, height: 1.5, color: Color(0xFF334155)),
                              ),
                              const SizedBox(height: 12),
                              _buildSourceLink(
                                icon: '🔗',
                                label: 'PMJAY (Ayushman Bharat)',
                                url: 'https://pmjay.gov.in',
                              ),
                              const SizedBox(height: 8),
                              _buildSourceLink(
                                icon: '🔗',
                                label: 'National Health Authority (NHA)',
                                url: 'https://nha.gov.in',
                              ),
                              const SizedBox(height: 8),
                              _buildSourceLink(
                                icon: '🔗',
                                label: 'Ayushman Bharat Digital Mission',
                                url: 'https://abdm.gov.in',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              FadeInUp(
                delay: const Duration(milliseconds: 400),
                duration: const Duration(milliseconds: 600),
                child: Column(
                  children: [
                    CheckboxListTile(
                      value: _isAccepted,
                      onChanged: (val) => setState(() => _isAccepted = val ?? false),
                      activeColor: const Color(0xFF0080FF),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        "I have read and understood the above",
                        style: TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    ScaleButton(
                      onTap: _isAccepted ? () => _completeDisclaimer() : null,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: _isAccepted ? const Color(0xFF0080FF) : Colors.grey[400],
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: _isAccepted 
                              ? [BoxShadow(color: const Color(0xFF0080FF).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]
                              : [],
                        ),
                        child: const Text(
                          'I Understand',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildSourceLink({
    required String icon,
    required String label,
    required String url,
  }) {
    return InkWell(
      onTap: () => _openUrl(url),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF22C55E).withOpacity(0.15)),
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0F172A))),
                  Text(url, style: const TextStyle(fontSize: 12, color: Color(0xFF0080FF), fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            const Icon(Icons.open_in_new_rounded, size: 16, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }
}
