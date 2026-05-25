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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155);
    final headingColor = isDark ? Colors.white : const Color(0xFF0F172A);

    return Scaffold(
      backgroundColor: bgColor,
      body: ResponsiveContent(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              children: [
                // ── Header ──
                FadeInDown(
                  delay: const Duration(milliseconds: 200),
                  duration: const Duration(milliseconds: 600),
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0080FF), Color(0xFF6366F1)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0080FF).withValues(alpha: 0.25),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.verified_user_rounded, color: Colors.white, size: 28),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Before You Begin',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: headingColor,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Please read the following carefully',
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.white54 : const Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Scrollable Content ──
                Expanded(
                  child: FadeInUp(
                    duration: const Duration(milliseconds: 800),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── 1. Government Non-Affiliation ──
                          _buildSection(
                            icon: Icons.warning_amber_rounded,
                            iconColor: const Color(0xFFF59E0B),
                            iconBg: const Color(0xFFFFF7ED),
                            borderColor: const Color(0xFFF97316).withValues(alpha: 0.3),
                            bgColor: isDark ? const Color(0xFF1C1A10) : const Color(0xFFFFF7ED),
                            title: 'Not a Government App',
                            titleColor: isDark ? const Color(0xFFFBBF24) : const Color(0xFF92400E),
                            children: [
                              _buildBullet(
                                'This app is NOT affiliated with, endorsed by, or connected to any government body — including the National Health Authority (NHA), PMJAY, Ayushman Bharat, or any State Health Agency.',
                                textColor: isDark ? const Color(0xFFE2C78A) : Colors.orange.shade900,
                                bold: true,
                              ),
                              const SizedBox(height: 8),
                              _buildBullet(
                                'MediPackages is an independent, privately developed reference tool built for healthcare professionals.',
                                textColor: isDark ? const Color(0xFFE2C78A) : Colors.orange.shade900,
                              ),
                              const SizedBox(height: 8),
                              _buildBullet(
                                'This app does NOT provide any government services, insurance enrollment, or patient registration.',
                                textColor: isDark ? const Color(0xFFE2C78A) : Colors.orange.shade900,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // ── 2. What This App Does ──
                          _buildSection(
                            icon: Icons.auto_awesome_rounded,
                            iconColor: const Color(0xFF6366F1),
                            iconBg: isDark ? const Color(0xFF1E1B2E) : const Color(0xFFEEF2FF),
                            borderColor: const Color(0xFF6366F1).withValues(alpha: isDark ? 0.25 : 0.15),
                            bgColor: isDark ? const Color(0xFF1E1B2E) : const Color(0xFFEEF2FF),
                            title: 'What This App Does',
                            titleColor: isDark ? const Color(0xFFA5B4FC) : const Color(0xFF3730A3),
                            children: [
                              _buildBullet(
                                'Provides a searchable index of published PMJAY & MAA Yojana healthcare package codes, rates, and procedure details.',
                                textColor: textColor,
                              ),
                              const SizedBox(height: 6),
                              _buildBullet(
                                'Offers AI-powered Smart Search that extracts clinical keywords from patient histories to suggest matching package codes.',
                                textColor: textColor,
                              ),
                              const SizedBox(height: 6),
                              _buildBullet(
                                'Includes OCR scanning to read medical reports and suggest relevant package codes automatically.',
                                textColor: textColor,
                              ),
                              const SizedBox(height: 6),
                              _buildBullet(
                                'Helps you build and validate case packages with booking rule checks before submission.',
                                textColor: textColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // ── 3. AI Accuracy Warning ──
                          _buildSection(
                            icon: Icons.psychology_alt_rounded,
                            iconColor: const Color(0xFFEF4444),
                            iconBg: isDark ? const Color(0xFF1C1010) : const Color(0xFFFEF2F2),
                            borderColor: const Color(0xFFEF4444).withValues(alpha: isDark ? 0.25 : 0.15),
                            bgColor: isDark ? const Color(0xFF1C1010) : const Color(0xFFFEF2F2),
                            title: 'AI Accuracy Disclaimer',
                            titleColor: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B),
                            children: [
                              _buildBullet(
                                'AI suggestions are for reference assistance only. They may not always be correct.',
                                textColor: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF7F1D1D),
                                bold: true,
                              ),
                              const SizedBox(height: 8),
                              _buildBullet(
                                'Always verify AI-suggested package codes against official NHA/PMJAY guidelines and your own clinical judgment before use.',
                                textColor: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF7F1D1D),
                              ),
                              const SizedBox(height: 8),
                              _buildBullet(
                                'This app does NOT provide medical diagnoses, treatment plans, or clinical recommendations.',
                                textColor: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF7F1D1D),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // ── 4. Privacy & Data ──
                          _buildSection(
                            icon: Icons.shield_rounded,
                            iconColor: const Color(0xFF0080FF),
                            iconBg: isDark ? const Color(0xFF0F1A2E) : const Color(0xFFF0F7FF),
                            borderColor: const Color(0xFF0080FF).withValues(alpha: isDark ? 0.2 : 0.1),
                            bgColor: isDark ? const Color(0xFF0F1A2E) : const Color(0xFFF0F7FF),
                            title: 'Your Privacy',
                            titleColor: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF),
                            children: [
                              _buildBullet(
                                'We do NOT collect, store, or share any personal patient data.',
                                textColor: textColor,
                                bold: true,
                              ),
                              const SizedBox(height: 6),
                              _buildBullet(
                                'Search queries are processed on secure servers for AI features and are not permanently stored.',
                                textColor: textColor,
                              ),
                              const SizedBox(height: 6),
                              _buildBullet(
                                'Your account is protected with Firebase Authentication and industry-standard encryption.',
                                textColor: textColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // ── 5. Official Data Sources ──
                          _buildSection(
                            icon: Icons.account_balance_rounded,
                            iconColor: const Color(0xFF22C55E),
                            iconBg: isDark ? const Color(0xFF0F1C14) : const Color(0xFFF0FDF4),
                            borderColor: const Color(0xFF22C55E).withValues(alpha: isDark ? 0.2 : 0.15),
                            bgColor: isDark ? const Color(0xFF0F1C14) : const Color(0xFFF0FDF4),
                            title: 'Official Data Sources',
                            titleColor: isDark ? const Color(0xFF86EFAC) : const Color(0xFF14532D),
                            children: [
                              Text(
                                'All package data is sourced from publicly available government datasets:',
                                style: TextStyle(fontSize: 13, height: 1.5, color: textColor),
                              ),
                              const SizedBox(height: 12),
                              _buildSourceLink(
                                icon: '🏛️',
                                label: 'PMJAY (Ayushman Bharat)',
                                url: 'https://pmjay.gov.in',
                              ),
                              const SizedBox(height: 8),
                              _buildSourceLink(
                                icon: '🏛️',
                                label: 'National Health Authority (NHA)',
                                url: 'https://nha.gov.in',
                              ),
                              const SizedBox(height: 8),
                              _buildSourceLink(
                                icon: '🏛️',
                                label: 'Ayushman Bharat Digital Mission',
                                url: 'https://abdm.gov.in',
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Always verify with these sources for the latest official guidelines.',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? const Color(0xFF86EFAC) : const Color(0xFF166534),
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // ── Checkbox + CTA ──
                FadeInUp(
                  delay: const Duration(milliseconds: 400),
                  duration: const Duration(milliseconds: 600),
                  child: Column(
                    children: [
                      InkWell(
                        onTap: () => setState(() => _isAccepted = !_isAccepted),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.04)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _isAccepted
                                  ? const Color(0xFF0080FF).withValues(alpha: 0.4)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Row(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: _isAccepted
                                      ? const Color(0xFF0080FF)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(7),
                                  border: Border.all(
                                    color: _isAccepted
                                        ? const Color(0xFF0080FF)
                                        : (isDark ? Colors.white30 : Colors.grey[400]!),
                                    width: 2,
                                  ),
                                ),
                                child: _isAccepted
                                    ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                                    : null,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'I have read and understood all of the above disclaimers',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: headingColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      ScaleButton(
                        onTap: _isAccepted ? () => _completeDisclaimer() : null,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            gradient: _isAccepted
                                ? const LinearGradient(
                                    colors: [Color(0xFF0080FF), Color(0xFF6366F1)],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  )
                                : null,
                            color: _isAccepted ? null : (isDark ? Colors.grey[800] : Colors.grey[400]),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: _isAccepted
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFF0080FF).withValues(alpha: 0.3),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : [],
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'I Understand & Accept',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Builds a visually distinct section card with icon header, title, and child content.
  Widget _buildSection({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required Color borderColor,
    required Color bgColor,
    required String title,
    required Color titleColor,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  /// Builds a bullet-point style text row.
  Widget _buildBullet(String text, {required Color textColor, bool bold = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: textColor.withValues(alpha: 0.6),
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: textColor,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSourceLink({
    required String icon,
    required String label,
    required String url,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: () => _openUrl(url),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark
                ? const Color(0xFF22C55E).withValues(alpha: 0.15)
                : const Color(0xFF22C55E).withValues(alpha: 0.12),
          ),
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    url,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF0080FF),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.open_in_new_rounded,
              size: 15,
              color: isDark ? Colors.white30 : const Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}
