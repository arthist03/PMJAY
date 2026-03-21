import 'package:flutter/material.dart';

class OcrTheme {
  // Adaptive Getters based on global Theme
  static bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  static Color bgPrimary(BuildContext context) => Theme.of(context).scaffoldBackgroundColor;
  static Color bgSecondary(BuildContext context) => Theme.of(context).cardTheme.color ?? Theme.of(context).colorScheme.surface;
  static Color bgTertiary(BuildContext context) => isDark(context) ? const Color(0xFF1E1E1E) : const Color(0xFFEEEEEE); // Fallback for subtle background
  
  static Color textPrimary(BuildContext context) => Theme.of(context).textTheme.bodyLarge?.color ?? (isDark(context) ? const Color(0xFFEEEEEE) : const Color(0xFF111111));
  static Color textSecondary(BuildContext context) => Theme.of(context).textTheme.bodyMedium?.color ?? (isDark(context) ? const Color(0xFFAAAAAA) : const Color(0xFF555555));
  static Color textTertiary(BuildContext context) => Theme.of(context).textTheme.bodySmall?.color ?? (isDark(context) ? const Color(0xFF666666) : const Color(0xFF999999));
  
  static Color border(BuildContext context) => Theme.of(context).dividerColor;
  static Color borderLight(BuildContext context) => isDark(context) ? const Color(0xFF202020) : const Color(0xFFF0F0F0);
  
  static Color accent(BuildContext context) => Theme.of(context).colorScheme.primary;
  
  static Color accentReversed(BuildContext context) => Theme.of(context).colorScheme.onPrimary;

  // Typography Elements
  static TextStyle headline(BuildContext context) => TextStyle(
    color: textPrimary(context),
    fontSize: 24,
    fontWeight: FontWeight.bold,
    letterSpacing: -0.5,
  );

  static TextStyle body(BuildContext context) => TextStyle(
    color: textSecondary(context),
    fontSize: 16,
    fontWeight: FontWeight.normal,
    height: 1.5,
  );

  static TextStyle tag(BuildContext context) => TextStyle(
    color: textPrimary(context),
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.8,
  );

  static TextStyle mono(BuildContext context) => TextStyle(
    color: textPrimary(context),
    fontFamily: 'monospace',
    fontSize: 14,
    height: 1.6,
  );

  // Component Rules
  static BoxDecoration cardDecoration(BuildContext context) => BoxDecoration(
    color: bgSecondary(context),
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: border(context), width: 0.5),
  );

  static BoxDecoration subtleDecoration(BuildContext context) => BoxDecoration(
    color: bgTertiary(context),
    borderRadius: BorderRadius.circular(12),
  );

  static BoxDecoration tagDecoration(BuildContext context) => BoxDecoration(
    borderRadius: BorderRadius.circular(4),
    border: Border.all(color: border(context), width: 0.5),
  );
  
  static ButtonStyle primaryButtonStyle(BuildContext context) => ElevatedButton.styleFrom(
    backgroundColor: accent(context),
    foregroundColor: accentReversed(context),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
    elevation: 0,
    textStyle: tag(context).copyWith(color: accentReversed(context), letterSpacing: 1.0),
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
  );

  static ButtonStyle ghostButtonStyle(BuildContext context) => OutlinedButton.styleFrom(
    foregroundColor: textPrimary(context),
    side: BorderSide(color: border(context), width: 1),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
    textStyle: tag(context),
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
  );
}
