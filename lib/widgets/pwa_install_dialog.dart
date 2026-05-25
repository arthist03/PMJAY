import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../services/pwa_service.dart';

class PwaInstallDialog extends StatelessWidget {
  const PwaInstallDialog({super.key});

  static void showIfNeeded(BuildContext context) async {
    // Only run on Web
    if (!kIsWeb) return;
    debugPrint('[PWA-Dialog] showIfNeeded called');

    // Check if user has recently dismissed it (3-day cooldown)
    final hasDismissed = await PwaService.hasUserDismissedPrompt();
    if (hasDismissed) {
      debugPrint('[PWA-Dialog] Skipping — user dismissed recently (within cooldown)');
      return;
    }

    // The browser's beforeinstallprompt event can take a few seconds to fire.
    // We poll for up to 8 seconds to see if it becomes available.
    bool available = false;
    for (int i = 0; i < 32; i++) {
      if (PwaService.isInstallPromptAvailable) {
        available = true;
        debugPrint('[PWA-Dialog] Install prompt available after ${i * 250}ms');
        break;
      }
      await Future.delayed(const Duration(milliseconds: 250));
    }

    if (!available) {
      debugPrint('[PWA-Dialog] Install prompt NOT available after 8s polling — app may already be installed or browser does not support PWA install');
      return;
    }
    if (!context.mounted) {
      debugPrint('[PWA-Dialog] Context no longer mounted — cannot show dialog');
      return;
    }

    debugPrint('[PWA-Dialog] Showing install dialog');
    showDialog(
      context: context,
      barrierDismissible: false, // Force them to interact
      builder: (ctx) => const PwaInstallDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                : [const Color(0xFFFFFFFF), const Color(0xFFF8FAFC)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF3B82F6).withValues(alpha: isDark ? 0.35 : 0.15),
              blurRadius: 40,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF3B82F6).withValues(alpha: 0.4),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(Icons.install_mobile_rounded, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 24),

            // Title
            Text(
              'Install MediPackages',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 12),

            // Benefits list
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFF3B82F6).withValues(alpha: isDark ? 0.25 : 0.15),
                ),
              ),
              child: Column(
                children: [
                  _buildBenefitRow(Icons.bolt_rounded, 'Faster Access from your Home Screen', isDark),
                  const SizedBox(height: 10),
                  _buildBenefitRow(Icons.fullscreen_rounded, 'Immersive Fullscreen Experience', isDark),
                  const SizedBox(height: 10),
                  _buildBenefitRow(Icons.offline_bolt_rounded, 'Better Offline Performance', isDark),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Buttons
            SizedBox(
              width: double.infinity,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        PwaService.markPromptDismissed();
                        Navigator.of(context).pop();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: isDark ? Colors.white70 : const Color(0xFF64748B),
                        side: BorderSide(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text(
                        'Not Now',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        // Close dialog first, then trigger prompt
                        Navigator.of(context).pop();
                        // This counts as a user gesture in most modern browsers, 
                        // allowing the prompt to show.
                        PwaService.promptInstall();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF3B82F6),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Install App',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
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

  Widget _buildBenefitRow(IconData icon, String text, bool isDark) {
    return Row(
      children: [
        Icon(icon, size: 20, color: const Color(0xFF3B82F6)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: isDark ? Colors.white70 : const Color(0xFF334155),
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}
