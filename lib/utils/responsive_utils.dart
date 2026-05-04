import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';

/// Responsive layout utilities for web/tablet/desktop support.
/// Provides breakpoints, content constraints, and adaptive values.
class ResponsiveLayout {
  // ── Breakpoints ──
  static const double mobileBreakpoint = 600;
  static const double tabletBreakpoint = 900;
  static const double desktopBreakpoint = 1200;
  static const double widescreenBreakpoint = 1600;

  static double width(BuildContext ctx) => MediaQuery.of(ctx).size.width;
  static double height(BuildContext ctx) => MediaQuery.of(ctx).size.height;

  static bool isMobile(BuildContext ctx) => width(ctx) < mobileBreakpoint;
  static bool isTablet(BuildContext ctx) =>
      width(ctx) >= mobileBreakpoint && width(ctx) < desktopBreakpoint;
  static bool isDesktop(BuildContext ctx) => width(ctx) >= desktopBreakpoint;
  static bool isWidescreen(BuildContext ctx) =>
      width(ctx) >= widescreenBreakpoint;

  /// True when running in a web browser (any size)
  static bool get isWeb => kIsWeb;

  // ── Content Constraints ──

  /// Max width for main content area (prevents ultra-wide stretching)
  static double contentMaxWidth(BuildContext ctx) {
    final w = width(ctx);
    if (w >= widescreenBreakpoint) return 1280;
    if (w >= desktopBreakpoint) return 1024;
    if (w >= tabletBreakpoint) return 900;
    return double.infinity; // Full width on mobile
  }

  /// Number of columns for the package card grid
  static int packageGridColumns(BuildContext ctx) {
    final w = width(ctx);
    if (w >= widescreenBreakpoint) return 4;
    if (w >= desktopBreakpoint) return 3;
    if (w >= tabletBreakpoint) return 2;
    return 1;
  }

  /// Cross-axis spacing for the package grid
  static double gridSpacing(BuildContext ctx) {
    if (isDesktop(ctx)) return 20;
    if (isTablet(ctx)) return 16;
    return 12;
  }

  /// Horizontal padding for page content
  static double horizontalPadding(BuildContext ctx) {
    final w = width(ctx);
    if (w >= widescreenBreakpoint) return 64;
    if (w >= desktopBreakpoint) return 48;
    if (w >= tabletBreakpoint) return 32;
    return 20;
  }

  /// App bar expanded height
  static double appBarExpandedHeight(BuildContext ctx) {
    if (isDesktop(ctx)) return 80;
    return 72;
  }

  /// Max width for forms (login, signup, etc.)
  static double formMaxWidth(BuildContext ctx) {
    if (isDesktop(ctx)) return 480;
    if (isTablet(ctx)) return 440;
    return double.infinity;
  }

  /// Max width for search bar
  static double searchBarMaxWidth(BuildContext ctx) {
    if (isDesktop(ctx)) return 720;
    if (isTablet(ctx)) return 600;
    return double.infinity;
  }

  /// Child aspect ratio for package cards in grid
  static double packageCardAspectRatio(BuildContext ctx) {
    final cols = packageGridColumns(ctx);
    if (cols >= 3) return 0.82;  // Taller cards to fit variable-length content
    if (cols == 2) return 0.88;
    return 3.2; // Single column — horizontal card
  }
}

/// Wraps content in a centered, max-width constrained container.
/// Use this as a wrapper in all page bodies to prevent ultra-wide layouts.
class ResponsiveContent extends StatelessWidget {
  final Widget child;
  final double? maxWidth;
  final EdgeInsetsGeometry? padding;

  const ResponsiveContent({
    super.key,
    required this.child,
    this.maxWidth,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth ?? ResponsiveLayout.contentMaxWidth(context),
        ),
        child: padding != null
            ? Padding(padding: padding!, child: child)
            : child,
      ),
    );
  }
}

/// A custom scroll behavior that enables mouse drag scrolling on web.
/// Without this, web users can only scroll with the mouse wheel.
class WebScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };
}

/// Platform-safe stub for dart:io features that don't exist on web.
class PlatformUtils {
  /// Check internet connectivity without dart:io
  static Future<bool> checkInternet() async {
    // On web, use a simple HTTP ping approach
    // The caller should use http.get instead of InternetAddress.lookup
    return true; // Web is always "online" (browser handles connectivity)
  }
}
