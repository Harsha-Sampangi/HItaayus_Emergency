import 'package:material_ui/material_ui.dart';

/// Central Apple Health-inspired color palette for light and dark modes.
class AppColors {
  const AppColors._();

  // Primary interaction accent: Apple Blue
  static const Color appleBlue = Color(0xFF007AFF);
  static const Color appleBlueDark = Color(0xFF005EC4);
  static const Color appleBlueLightModeSoft = Color(0xFFE5F1FF);
  static const Color appleBlueDarkMode = Color(0xFF0A84FF);
  static const Color appleBlueDarkModeSoft = Color(0xFF142A4A);

  // Semantic colors (shared constants for light defaults)
  static const Color primaryTeal = appleBlue;
  static const Color primaryTealDark = appleBlueDark;
  static const Color primaryTealSoft = appleBlueLightModeSoft;
  static const Color medicalBlue = appleBlue;
  static const Color medicalBlueDark = appleBlueDark;
  static const Color medicalBlueSoft = appleBlueLightModeSoft;

  // Light palette
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFE2E8F0);
  static const Color shadow = Color(0x0A0F172A);

  // Dark palette
  static const Color darkBackground = Color(0xFF090D16);
  static const Color darkSurface = Color(0xFF131B29);
  static const Color darkSurfaceMuted = Color(0xFF1B2537);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkBorder = Color(0xFF263348);
  static const Color darkDivider = Color(0xFF222E42);

  // Medical semantic colors
  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFDCFCE7);
  static const Color darkSuccess = Color(0xFF22C55E);
  static const Color darkSuccessSoft = Color(0xFF123322);

  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color darkWarning = Color(0xFFF59E0B);
  static const Color darkWarningSoft = Color(0xFF3A2810);

  static const Color emergency = Color(0xFFDC2626);
  static const Color emergencySoft = Color(0xFFFEE2E2);
  static const Color darkEmergency = Color(0xFFEF4444);
  static const Color darkEmergencySoft = Color(0xFF3E161B);
}

/// Adaptive color tokens attached to [ThemeData] for seamless light/dark support.
@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  const AppColorTokens({
    required this.background,
    required this.surface,
    required this.surfaceSecondary,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.divider,
    required this.accent,
    required this.accentSoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.critical,
    required this.criticalSoft,
    required this.glassFill,
    required this.glassBorder,
    required this.glassHighlight,
    required this.shadow,
  });

  final Color background;
  final Color surface;
  final Color surfaceSecondary;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color divider;
  final Color accent;
  final Color accentSoft;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color critical;
  final Color criticalSoft;
  final Color glassFill;
  final Color glassBorder;
  final Color glassHighlight;
  final Color shadow;

  static const AppColorTokens light = AppColorTokens(
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceSecondary: AppColors.surfaceMuted,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    border: AppColors.border,
    divider: AppColors.divider,
    accent: AppColors.appleBlue,
    accentSoft: AppColors.appleBlueLightModeSoft,
    success: AppColors.success,
    successSoft: AppColors.successSoft,
    warning: AppColors.warning,
    warningSoft: AppColors.warningSoft,
    critical: AppColors.emergency,
    criticalSoft: AppColors.emergencySoft,
    glassFill: Color(0xCCFFFFFF),
    glassBorder: Color(0x99CBD5E1),
    glassHighlight: Color(0xCCFFFFFF),
    shadow: AppColors.shadow,
  );

  static const AppColorTokens dark = AppColorTokens(
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    surfaceSecondary: AppColors.darkSurfaceMuted,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    border: AppColors.darkBorder,
    divider: AppColors.darkDivider,
    accent: AppColors.appleBlueDarkMode,
    accentSoft: AppColors.appleBlueDarkModeSoft,
    success: AppColors.darkSuccess,
    successSoft: AppColors.darkSuccessSoft,
    warning: AppColors.darkWarning,
    warningSoft: AppColors.darkWarningSoft,
    critical: AppColors.darkEmergency,
    criticalSoft: AppColors.darkEmergencySoft,
    glassFill: Color(0xB8131B29),
    glassBorder: Color(0x66475569),
    glassHighlight: Color(0x26FFFFFF),
    shadow: Color(0x33000000),
  );

  @override
  AppColorTokens copyWith({
    Color? background,
    Color? surface,
    Color? surfaceSecondary,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? divider,
    Color? accent,
    Color? accentSoft,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? critical,
    Color? criticalSoft,
    Color? glassFill,
    Color? glassBorder,
    Color? glassHighlight,
    Color? shadow,
  }) {
    return AppColorTokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSecondary: surfaceSecondary ?? this.surfaceSecondary,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      critical: critical ?? this.critical,
      criticalSoft: criticalSoft ?? this.criticalSoft,
      glassFill: glassFill ?? this.glassFill,
      glassBorder: glassBorder ?? this.glassBorder,
      glassHighlight: glassHighlight ?? this.glassHighlight,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  AppColorTokens lerp(ThemeExtension<AppColorTokens>? other, double t) {
    if (other is! AppColorTokens) return this;
    return AppColorTokens(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSecondary: Color.lerp(
        surfaceSecondary,
        other.surfaceSecondary,
        t,
      )!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      critical: Color.lerp(critical, other.critical, t)!,
      criticalSoft: Color.lerp(criticalSoft, other.criticalSoft, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      glassHighlight: Color.lerp(glassHighlight, other.glassHighlight, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  AppColorTokens get appColors =>
      Theme.of(this).extension<AppColorTokens>() ?? AppColorTokens.light;

  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}
