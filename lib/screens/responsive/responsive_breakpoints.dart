import 'package:flutter/material.dart';

enum ScreenType {
  smallMobile,   // < 480
  largeMobile,   // 480 - 767
  tablet,        // 768 - 1023
  smallDesktop,  // 1024 - 1365
  desktop,       // 1366 - 1919
  ultraWide,     // >= 1920
}

class ResponsiveBreakpoints {
  static ScreenType getScreenType(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 480) return ScreenType.smallMobile;
    if (width < 768) return ScreenType.largeMobile;
    if (width < 1024) return ScreenType.tablet;
    if (width < 1366) return ScreenType.smallDesktop;
    if (width < 1920) return ScreenType.desktop;
    return ScreenType.ultraWide;
  }

  static bool isMobile(BuildContext context) {
    final type = getScreenType(context);
    return type == ScreenType.smallMobile || type == ScreenType.largeMobile;
  }

  static bool isTablet(BuildContext context) {
    return getScreenType(context) == ScreenType.tablet;
  }

  static bool isDesktop(BuildContext context) {
    final type = getScreenType(context);
    return type == ScreenType.smallDesktop || type == ScreenType.desktop || type == ScreenType.ultraWide;
  }
}