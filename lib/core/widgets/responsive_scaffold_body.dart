import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/core/utils/responsive.dart';

/// Centers page content within a readable maximum width and safe padding.
class ResponsiveScaffoldBody extends StatelessWidget {
  const ResponsiveScaffoldBody({
    super.key,
    required this.child,
    this.scrollable = true,
    this.padding,
  });

  final Widget child;
  final bool scrollable;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final horizontal = Responsive.horizontalPadding(context);
    final effectivePadding =
        padding ?? EdgeInsets.symmetric(horizontal: horizontal, vertical: 20);

    final constrained = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Responsive.maxContentWidth),
        child: Padding(padding: effectivePadding, child: child),
      ),
    );

    if (!scrollable) {
      return SafeArea(child: constrained);
    }

    return SafeArea(child: SingleChildScrollView(child: constrained));
  }
}
