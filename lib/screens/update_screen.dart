import '../utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/update_service.dart';

class UpdateScreen extends StatelessWidget {
  final String latestVersion;
  final String releaseNotes;
  final String apkUrl;
  final String updateText;
  final bool forceUpdate;

  const UpdateScreen({
    super.key,
    required this.latestVersion,
    required this.releaseNotes,
    required this.apkUrl,
    required this.updateText,
    required this.forceUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Prevent back button
    return PopScope(
      canPop: !forceUpdate,
      onPopInvoked: (didPop) {
        if (didPop) return;
        // Verify if we should show a toast or just ignore
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: ResponsiveContent(
          child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 40),
                  // Icon / Illustration
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.system_update_alt_rounded,
                    size: 64,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 32),
                
                // Title
                Text(
                  'Update Available',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: theme.textTheme.titleLarge?.color,
                  ),
                ),
                const SizedBox(height: 12),
                
                // Version Info
                Text(
                  'A new version ($latestVersion) is available.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 32),

                // Release Notes Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: theme.cardTheme.color,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'What\'s New:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.titleMedium?.color,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        releaseNotes,
                        style: TextStyle(
                          height: 1.5,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 32),

                // Buttons
                if (!forceUpdate)
                  TextButton(
                    onPressed: () {
                      // Navigate to Next Screen (Login or Home)
                      // We need to pass a callback or specific logic here, 
                      // but typically this Screen replaces the splash,
                      // so popping might not work if it's the only route.
                      // For now, let's assume strict usage from Splash where we replace.
                      // Actually, if we are here, we haven't gone to Login/Home yet.
                      // So "Skip" needs to proceed with the normal flow.
                      // We'll return a value to the caller (Splash) to indicate "Skip".
                      Navigator.of(context).pop(true); // true = skipped
                    },
                    child: Text(
                      'Skip for now',
                      style: TextStyle(color: theme.disabledColor),
                    ),
                  ),
                const SizedBox(height: 16),
                
                // Buttons
                if (!forceUpdate)
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(
                      'Skip for now',
                      style: TextStyle(color: theme.disabledColor),
                    ),
                  ),
                const SizedBox(height: 16),

                // Update Action Zone
                if (apkUrl.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => UpdateService.launchUpdateUrl(apkUrl),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        child: const Text('Update Now', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                
                if (updateText.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.info_outline, size: 16, color: Colors.blue),
                            SizedBox(width: 8),
                            Text(
                              'Update Instructions:',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          updateText,
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.9),
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: updateText));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Instructions copied to clipboard')),
                              );
                            },
                            icon: const Icon(Icons.copy, size: 16),
                            label: const Text('Copy Instructions'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (forceUpdate) ...[
                   const SizedBox(height: 16),
                   const Text(
                     'This update is mandatory to continue using the app.',
                     textAlign: TextAlign.center,
                     style: TextStyle(fontSize: 12, color: Colors.red),
                   ),
                ],
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
        ),
        ),
      ),
    );
  }
}
