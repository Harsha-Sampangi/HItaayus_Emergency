import 'package:material_ui/material_ui.dart';

/// Responsive layout breakpoints and container constraints.
class Responsive {
  const Responsive._();

  static const double tabletBreakpoint = 640;
  static const double desktopBreakpoint = 1024;
  static const double maxContentWidth = 760;

  static bool isTabletOrLarger(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= tabletBreakpoint;
  }

  static double horizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= desktopBreakpoint) return 32;
    if (width >= tabletBreakpoint) return 24;
    return 20;
  }
}
