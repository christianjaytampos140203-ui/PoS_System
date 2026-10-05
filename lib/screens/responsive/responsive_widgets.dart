import 'package:flutter/material.dart';
import 'responsive_breakpoints.dart';

/// Returns different values based on screen type.
class ResponsiveValue<T> {
  final T smallMobile;
  final T largeMobile;
  final T tablet;
  final T smallDesktop;
  final T desktop;
  final T ultraWide;

  const ResponsiveValue({
    required this.smallMobile,
    required this.largeMobile,
    required this.tablet,
    required this.smallDesktop,
    required this.desktop,
    required this.ultraWide,
  });

  T resolve(BuildContext context) {
    final type = ResponsiveBreakpoints.getScreenType(context);
    switch (type) {
      case ScreenType.smallMobile:
        return smallMobile;
      case ScreenType.largeMobile:
        return largeMobile;
      case ScreenType.tablet:
        return tablet;
      case ScreenType.smallDesktop:
        return smallDesktop;
      case ScreenType.desktop:
        return desktop;
      case ScreenType.ultraWide:
        return ultraWide;
    }
  }
}

/// Adaptive padding widget.
class ResponsivePadding extends StatelessWidget {
  final Widget child;
  final EdgeInsets? smallMobile;
  final EdgeInsets? largeMobile;
  final EdgeInsets? tablet;
  final EdgeInsets? smallDesktop;
  final EdgeInsets? desktop;
  final EdgeInsets? ultraWide;

  const ResponsivePadding({
    super.key,
    required this.child,
    this.smallMobile,
    this.largeMobile,
    this.tablet,
    this.smallDesktop,
    this.desktop,
    this.ultraWide,
  });

  @override
  Widget build(BuildContext context) {
    final value = ResponsiveValue<EdgeInsets>(
      smallMobile: smallMobile ?? const EdgeInsets.all(8),
      largeMobile: largeMobile ?? const EdgeInsets.all(12),
      tablet: tablet ?? const EdgeInsets.all(16),
      smallDesktop: smallDesktop ?? const EdgeInsets.all(20),
      desktop: desktop ?? const EdgeInsets.all(24),
      ultraWide: ultraWide ?? const EdgeInsets.all(32),
    );
    return Padding(
      padding: value.resolve(context),
      child: child,
    );
  }
}

/// Adaptive sized box (height/width).
class ResponsiveSizedBox extends StatelessWidget {
  final Widget? child;
  final double? smallMobileHeight;
  final double? smallMobileWidth;
  final double? largeMobileHeight;
  final double? largeMobileWidth;
  final double? tabletHeight;
  final double? tabletWidth;
  final double? smallDesktopHeight;
  final double? smallDesktopWidth;
  final double? desktopHeight;
  final double? desktopWidth;
  final double? ultraWideHeight;
  final double? ultraWideWidth;

  const ResponsiveSizedBox({
    super.key,
    this.child,
    this.smallMobileHeight,
    this.smallMobileWidth,
    this.largeMobileHeight,
    this.largeMobileWidth,
    this.tabletHeight,
    this.tabletWidth,
    this.smallDesktopHeight,
    this.smallDesktopWidth,
    this.desktopHeight,
    this.desktopWidth,
    this.ultraWideHeight,
    this.ultraWideWidth,
  });

  @override
  Widget build(BuildContext context) {
    final height = ResponsiveValue<double?>(
      smallMobile: smallMobileHeight,
      largeMobile: largeMobileHeight,
      tablet: tabletHeight,
      smallDesktop: smallDesktopHeight,
      desktop: desktopHeight,
      ultraWide: ultraWideHeight,
    ).resolve(context);
    final width = ResponsiveValue<double?>(
      smallMobile: smallMobileWidth,
      largeMobile: largeMobileWidth,
      tablet: tabletWidth,
      smallDesktop: smallDesktopWidth,
      desktop: desktopWidth,
      ultraWide: ultraWideWidth,
    ).resolve(context);
    return SizedBox(
      height: height,
      width: width,
      child: child,
    );
  }
}

/// Adaptive grid (auto wraps).
class ResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final double spacing;
  final double runSpacing;
  final int? crossAxisCount;
  final double? childAspectRatio;

  const ResponsiveGrid({
    super.key,
    required this.children,
    this.spacing = 8,
    this.runSpacing = 8,
    this.crossAxisCount,
    this.childAspectRatio,
  });

  @override
  Widget build(BuildContext context) {
    final type = ResponsiveBreakpoints.getScreenType(context);
    int count;
    if (crossAxisCount != null) {
      count = crossAxisCount!;
    } else {
      switch (type) {
        case ScreenType.smallMobile:
          count = 1;
          break;
        case ScreenType.largeMobile:
          count = 2;
          break;
        case ScreenType.tablet:
          count = 3;
          break;
        case ScreenType.smallDesktop:
          count = 4;
          break;
        case ScreenType.desktop:
          count = 5;
          break;
        case ScreenType.ultraWide:
          count = 6;
          break;
      }
    }
    return GridView.count(
      crossAxisCount: count,
      crossAxisSpacing: spacing,
      mainAxisSpacing: runSpacing,
      childAspectRatio: childAspectRatio ?? 1.0,
      children: children,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
    );
  }
}