import 'package:material_ui/material_ui.dart';

/// Responsive layout breakpoints and adaptive container widths.
class Responsive {
  const Responsive._();

  static const double tabletBreakpoint = 680;
  static const double desktopBreakpoint = 1024;
  static const double maxContentWidth = 820;
  static const double maxAdminContentWidth = 1120;

  static bool isTabletOrLarger(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= tabletBreakpoint;
  }

  static bool isDesktop(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= desktopBreakpoint;
  }

  static double horizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= desktopBreakpoint) return 32;
    if (width >= tabletBreakpoint) return 24;
    return 18;
  }
}
