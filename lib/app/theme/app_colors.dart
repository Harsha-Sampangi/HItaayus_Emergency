import 'package:material_ui/material_ui.dart';

/// Central color palette for the Hitaayus healthcare prototype.
class AppColors {
  const AppColors._();

  // Surfaces & backgrounds
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFEDF2F7);

  // Brand accents: Teal & Medical Blue
  static const Color primaryTeal = Color(0xFF0D9488);
  static const Color primaryTealDark = Color(0xFF0F766E);
  static const Color primaryTealSoft = Color(0xFFCCFBF1);

  static const Color medicalBlue = Color(0xFF0284C7);
  static const Color medicalBlueDark = Color(0xFF0369A1);
  static const Color medicalBlueSoft = Color(0xFFE0F2FE);

  // Text ink (accessible WCAG AA+ contrast on light surfaces)
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  // Semantic colors
  static const Color success = Color(0xFF059669);
  static const Color successSoft = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color emergency = Color(0xFFDC2626);
  static const Color emergencySoft = Color(0xFFFEE2E2);

  // Subtle shadow tint
  static const Color shadow = Color(0x0D0F172A);
}
