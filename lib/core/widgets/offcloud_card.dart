import 'package:material_ui/material_ui.dart';
import 'package:offcloud_client/core/theme/app_theme.dart';
import 'package:offcloud_client/core/theme/offcloud_colors.dart';

/// Flat 6px-radius card with a crisp 1px hairline border and no drop shadow.
class OffcloudCard extends StatelessWidget {
  const OffcloudCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(OffcloudMetrics.gutterLg),
    this.color,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    final bg = color ?? c.surfaceContainerLowest;
    final border = borderColor ?? c.outlineVariant;

    final content = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(OffcloudMetrics.radiusMd),
        border: Border.all(color: border, width: 1),
      ),
      padding: padding,
      child: child,
    );

    if (onTap == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(OffcloudMetrics.radiusMd),
        ),
        child: content,
      );
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(OffcloudMetrics.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(OffcloudMetrics.radiusMd),
        child: content,
      ),
    );
  }
}
