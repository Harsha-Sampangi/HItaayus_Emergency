import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';

/// Displays the original untouched green-to-teal Hitaayus logo + tagline.
///
/// In dark mode, a crisp neutral backing plate preserves exact original logo
/// colors and contrast without ever recoloring the brand asset.
class HitaayusFullLogo extends StatelessWidget {
  const HitaayusFullLogo({super.key, this.size = 180});

  final double size;

  @override
  Widget build(BuildContext context) {
    final logo = Image.asset(
      'assets/images/hitaayus_logo_full.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticLabel: 'Hitaayus — Preserve Health. Continue Life.',
    );

    if (!context.isDarkMode) return logo;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: logo,
    );
  }
}

/// Symbol-only Hitaayus "H" leaf mark using the exact original artwork.
class HitaayusLogo extends StatelessWidget {
  const HitaayusLogo({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    final symbol = Image.asset(
      'assets/images/hitaayus_symbol.png',
      width: size * 0.78,
      height: size * 0.78,
      fit: BoxFit.contain,
      semanticLabel: 'Hitaayus symbol',
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.isDarkMode ? const Color(0xFFF8FAFC) : Colors.white,
        borderRadius: BorderRadius.circular(size * 0.26),
        border: Border.all(color: context.appColors.border),
        boxShadow: [
          BoxShadow(
            color: context.appColors.shadow,
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: symbol,
    );
  }
}

/// Compact dashboard header combining the original symbol and wordmark.
class HitaayusBrandHeader extends StatelessWidget {
  const HitaayusBrandHeader({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final symbolSize = compact ? 28.0 : 34.0;
    final wordmarkHeight = compact ? 18.0 : 22.0;
    final gap = compact ? 6.0 : AppSpacing.xs + 2;

    final wordmark = Image.asset(
      'assets/images/hitaayus_wordmark.png',
      height: wordmarkHeight,
      fit: BoxFit.contain,
      semanticLabel: 'Hitaayus',
    );

    final wordmarkWidget = context.isDarkMode
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: wordmark,
          )
        : wordmark;

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          HitaayusLogo(size: symbolSize),
          SizedBox(width: gap),
          wordmarkWidget,
        ],
      ),
    );
  }
}
