// lib/theme/app_dimensions.dart
import 'package:flutter/material.dart';

class AppDimensions {
  // ─── Spacing (existing) ──────────────────────────────────────────
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;

  // ─── Extended spacing scale ──────────────────────────────────
  static const double xxs = 2.0;
  static const double xxxs = 1.0;
  static const double xl2 = 40.0;
  static const double xl3 = 56.0;
  static const double xl4 = 72.0;
  static const double xl5 = 96.0;

  // ─── Border Radius ────────────────────────────────────────────────
  static const double radiusXSmall = 4.0;
  static const double radiusSmall = 6.0;
  static const double radiusMedium = 10.0;
  static const double radiusLarge = 16.0;
  static const double radiusXLarge = 20.0;
  static const double radiusXXLarge = 24.0;
  static const double radiusCircle = 999.0;

  // ─── Elevation ──────────────────────────────────────────────────
  static const double elevationNone = 0.0;
  static const double elevationLow = 1.0;
  static const double elevationMedium = 4.0;
  static const double elevationHigh = 8.0;
  static const double elevationXHigh = 12.0;
  static const double elevationXXHigh = 16.0;

  // ─── Sizes ──────────────────────────────────────────────────────
  static const double iconXSmall = 14.0;
  static const double iconSmall = 18.0;
  static const double iconMedium = 22.0;
  static const double iconLarge = 28.0;
  static const double iconXLarge = 32.0;

  // ─── AppBar ──────────────────────────────────────────────────────
  static const double appBarHeight = 60.0;

  // ─── Sidebar ──────────────────────────────────────────────────
  static const double sidebarExpandedWidth = 240.0;
  static const double sidebarCollapsedWidth = 72.0;

  // ─── Table row height ──────────────────────────────────────────
  static const double rowHeight = 52.0;

  // ─── Adaptive breakpoints ────────────────────────────────────
  static const double breakpointMobile = 600.0;
  static const double breakpointTablet = 900.0;
  static const double breakpointDesktop = 1200.0;
  static const double breakpointLargeDesktop = 1600.0;

  // ─── Responsive sizing helpers ──────────────────────────────
  static double responsiveSize(
    BuildContext context, {
    required double mobile,
    double? tablet,
    double? desktop,
    double? largeDesktop,
  }) {
    final width = MediaQuery.of(context).size.width;
    if (width >= breakpointLargeDesktop && largeDesktop != null) {
      return largeDesktop;
    } else if (width >= breakpointDesktop && desktop != null) {
      return desktop;
    } else if (width >= breakpointTablet && tablet != null) {
      return tablet;
    } else {
      return mobile;
    }
  }

  static EdgeInsets responsivePadding(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= breakpointDesktop) {
      return const EdgeInsets.all(lg);
    } else if (width >= breakpointTablet) {
      return const EdgeInsets.all(md);
    } else {
      return const EdgeInsets.all(sm);
    }
  }

  static double responsiveSpacing(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= breakpointDesktop) return md;
    if (width >= breakpointTablet) return sm;
    return xs;
  }

  // ─── NEW: Cart-specific dimensions ────────────────────────────────
  static const double cartPanelWidthDesktop = 340.0;
  static const double cartPanelWidthTablet = 320.0;
  static const double cartItemMinHeight = 56.0;
  static const double cartItemMaxHeight = 72.0;
  static const double productCardMinHeight = 200.0;
  static const double productCardMaxHeight = 260.0;
}