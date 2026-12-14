import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';

/// Solid high-contrast Apple-inspired card with hairline border and restrained shadow.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.borderColor,
    this.backgroundColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radius = BorderRadius.circular(AppSpacing.radiusMd);
    final decoration = BoxDecoration(
      color: backgroundColor ?? colors.surface,
      borderRadius: radius,
      border: Border.all(color: borderColor ?? colors.border),
      boxShadow: [
        BoxShadow(
          color: colors.shadow,
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    );

    if (onTap == null) {
      return Container(
        decoration: decoration,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          child: Padding(padding: padding, child: child),
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: Ink(
        decoration: decoration,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
