import 'package:material_ui/material_ui.dart';
import 'package:offcloud_client/core/theme/app_theme.dart';
import 'package:offcloud_client/core/theme/offcloud_colors.dart';
import 'package:offcloud_client/core/theme/offcloud_typography.dart';

class OffcloudSegmentItem {
  const OffcloudSegmentItem({
    required this.label,
    this.icon,
  });

  final String label;
  final IconData? icon;
}

/// Horizontal segmented tab bar matching Stitch `tabs-horizontal` and `tabs-with-icon`.
class OffcloudSegmentedTabs extends StatelessWidget {
  const OffcloudSegmentedTabs({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<OffcloudSegmentItem> items;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surfaceContainer,
        borderRadius: BorderRadius.circular(OffcloudMetrics.radiusMd),
        border: Border.all(color: c.outlineVariant, width: 1),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: _SegmentButton(
                item: items[i],
                selected: i == selectedIndex,
                onTap: () => onChanged(i),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final OffcloudSegmentItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    final textColor = selected ? c.onSurface : c.onSurfaceVariant;
    return Material(
      color: selected ? c.surfaceContainerLowest : Colors.transparent,
      borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
        child: AnimatedContainer(
          duration: OffcloudMetrics.stateChangeDuration,
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
            border: Border.all(
              color: selected ? c.outlineVariant : Colors.transparent,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (item.icon != null) ...[
                Icon(item.icon, size: 17, color: textColor),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  item.label,
                  style: OffcloudTypography.labelLg(textColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
