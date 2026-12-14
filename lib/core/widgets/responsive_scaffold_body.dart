import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/core/utils/responsive.dart';

/// Centers page content within a readable maximum width and safe padding.
class ResponsiveScaffoldBody extends StatelessWidget {
  const ResponsiveScaffoldBody({
    super.key,
    required this.child,
    this.scrollable = true,
    this.padding,
    this.maxWidth,
    this.extraBottomPadding = 0,
    this.includeBottomSafeArea = true,
  });

  final Widget child;
  final bool scrollable;
  final EdgeInsetsGeometry? padding;
  final double? maxWidth;
  final double extraBottomPadding;
  final bool includeBottomSafeArea;

  @override
  Widget build(BuildContext context) {
    final horizontal = Responsive.horizontalPadding(context);
    final extendBodyBottom = includeBottomSafeArea
        ? 0.0
        : MediaQuery.paddingOf(context).bottom;
    final basePadding =
        padding ??
        EdgeInsets.fromLTRB(
          horizontal,
          20,
          horizontal,
          24 + extraBottomPadding,
        );
    final effectivePadding = basePadding.add(
      EdgeInsets.only(bottom: extendBodyBottom),
    );

    final constrained = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth ?? Responsive.maxContentWidth,
        ),
        child: Padding(padding: effectivePadding, child: child),
      ),
    );

    if (!scrollable) {
      return SafeArea(bottom: includeBottomSafeArea, child: constrained);
    }

    return SafeArea(
      bottom: includeBottomSafeArea,
      child: SingleChildScrollView(child: constrained),
    );
  }
}
