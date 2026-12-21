import 'package:flutter/material.dart';

class Responsive {
  Responsive._();

  static const double mobileBreakpoint = 600;
  static const double tabletBreakpoint = 1024;

  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;
  static double height(BuildContext context) =>
      MediaQuery.sizeOf(context).height;

  static bool isSmallPhone(BuildContext context) => width(context) < 360;
  static bool isMobile(BuildContext context) => width(context) < mobileBreakpoint;
  static bool isTablet(BuildContext context) =>
      width(context) >= mobileBreakpoint && width(context) < tabletBreakpoint;
  static bool isDesktop(BuildContext context) => width(context) >= tabletBreakpoint;

  /// عدد أعمدة الكروت حسب عرض الشاشة تلقائياً
  static int gridColumns(BuildContext context) {
    final w = width(context);
    if (w >= tabletBreakpoint) return 4;
    if (w >= mobileBreakpoint) return 3;
    return 2;
  }

  /// حواف الشاشة المتجاوبة
  static double horizontalPadding(BuildContext context) {
    final w = width(context);
    if (w >= tabletBreakpoint) return 24;
    if (w >= mobileBreakpoint) return 18;
    if (w < 360) return 8;
    return 12;
  }

  /// مقاس خط متجاوب حسب عرض الشاشة مع حد أدنى وأقصى للأمان
  static double fontSize(BuildContext context, double base) {
    final scale = (width(context) / 390).clamp(0.88, 1.15);
    return base * scale;
  }
}