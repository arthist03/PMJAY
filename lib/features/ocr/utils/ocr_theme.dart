import 'package:flutter/material.dart';

class OcrTheme {
  // Light Mode Colors
  static const Color lightBgPrimary = Color(0xFFFAFAFA);
  static const Color lightBgSecondary = Color(0xFFF5F5F5);
  static const Color lightBgTertiary = Color(0xFFEEEEEE);
  static const Color lightTextPrimary = Color(0xFF111111);
  static const Color lightTextSecondary = Color(0xFF555555);
  static const Color lightTextTertiary = Color(0xFF999999);
  static const Color lightBorder = Color(0xFFE0E0E0);
  static const Color lightBorderLight = Color(0xFFF0F0F0);
  static const Color lightAccent = Color(0xFF000000);

  // Dark Mode Colors
  static const Color darkBgPrimary = Color(0xFF0A0A0A);
  static const Color darkBgSecondary = Color(0xFF141414);
  static const Color darkBgTertiary = Color(0xFF1E1E1E);
  static const Color darkTextPrimary = Color(0xFFEEEEEE);
  static const Color darkTextSecondary = Color(0xFFAAAAAA);
  static const Color darkTextTertiary = Color(0xFF666666);
  static const Color darkBorder = Color(0xFF2A2A2A);
  static const Color darkBorderLight = Color(0xFF202020);
  static const Color darkAccent = Color(0xFFFFFFFF);

  // Common Colors
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  // Adaptive Getters
  static bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  static Color bgPrimary(BuildContext context) => isDark(context) ? darkBgPrimary : lightBgPrimary;
  static Color bgSecondary(BuildContext context) => isDark(context) ? darkBgSecondary : lightBgSecondary;
  static Color bgTertiary(BuildContext context) => isDark(context) ? darkBgTertiary : lightBgTertiary;
  
  static Color textPrimary(BuildContext context) => isDark(context) ? darkTextPrimary : lightTextPrimary;
  static Color textSecondary(BuildContext context) => isDark(context) ? darkTextSecondary : lightTextSecondary;
  static Color textTertiary(BuildContext context) => isDark(context) ? darkTextTertiary : lightTextTertiary;
  
  static Color border(BuildContext context) => isDark(context) ? darkBorder : lightBorder;
  static Color borderLight(BuildContext context) => isDark(context) ? darkBorderLight : lightBorderLight;
  static Color accent(BuildContext context) => isDark(context) ? darkAccent : lightAccent;
  
  static Color accentReversed(BuildContext context) => isDark(context) ? black : white;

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
