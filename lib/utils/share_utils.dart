import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../widgets/custom_snackbar.dart';

/// Centralized utility for all share and copy operations.
///
/// Automatically appends the MediPackages branding link to all shared
/// and copied content, ensuring consistent branding and app promotion.
class ShareUtils {
  ShareUtils._(); // prevent instantiation

  static const String _appLink = 'https://medipackages.app/';

  static const String _brandedFooter = '\n\n---\nShared via MediPackages 🏥\n$_appLink';

  /// Appends the MediPackages branding footer to the given text.
  static String appendBranding(String text) {
    return '$text$_brandedFooter';
  }

  /// Copies [text] to the system clipboard with the MediPackages link appended.
  ///
  /// Shows a [CustomSnackBar] with the given [snackMessage] (defaults to
  /// 'Copied to clipboard').
  static void copyToClipboard(
    BuildContext context,
    String text, {
    String snackMessage = 'Copied to clipboard',
  }) {
    final branded = appendBranding(text);
    Clipboard.setData(ClipboardData(text: branded));
    CustomSnackBar.show(context, snackMessage);
  }

  /// Shares [text] via the system share sheet with the MediPackages link
  /// appended.
  static void shareText(String text, {String? subject}) {
    final branded = appendBranding(text);
    Share.share(branded, subject: subject);
  }

  /// Shares files via the system share sheet with the MediPackages link
  /// appended to the [text] parameter.
  static Future<void> shareFiles(
    List<XFile> files, {
    String? text,
  }) async {
    final branded = text != null ? appendBranding(text) : _brandedFooter.trim();
    await Share.shareXFiles(files, text: branded);
  }
}
