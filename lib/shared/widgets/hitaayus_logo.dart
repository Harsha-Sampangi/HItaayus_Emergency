import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';

/// Minimal geometric healthcare mark for Hitaayus.
class HitaayusLogo extends StatelessWidget {
  const HitaayusLogo({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryTealSoft,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(
          color: AppColors.primaryTeal.withValues(alpha: 0.25),
        ),
      ),
      child: Center(
        child: Icon(
          Icons.health_and_safety_rounded,
          size: size * 0.56,
          color: AppColors.primaryTealDark,
        ),
      ),
    );
  }
}

/// Horizontal compact wordmark used in app bars and headers.
class HitaayusBrandHeader extends StatelessWidget {
  const HitaayusBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const HitaayusLogo(size: 32),
        const SizedBox(width: AppSpacing.xs + 2),
        Text('Hitaayus', style: Theme.of(context).textTheme.titleLarge),
      ],
    );
  }
}
