import 'package:material_ui/material_ui.dart';
import 'package:offcloud_client/core/theme/offcloud_colors.dart';
import 'package:offcloud_client/core/theme/offcloud_typography.dart';

/// Shared 4-tab bottom navigation bar matching the Stitch app shell:
/// Transfers, Add, Cache, Account.
class OffcloudBottomNav extends StatelessWidget {
  const OffcloudBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _items = [
    _NavItem(
      label: 'Transfers',
      icon: Icons.cloud_download_outlined,
      activeIcon: Icons.cloud_download,
    ),
    _NavItem(
      label: 'Add',
      icon: Icons.add_circle_outline,
      activeIcon: Icons.add_circle,
    ),
    _NavItem(
      label: 'Cache',
      icon: Icons.bolt_outlined,
      activeIcon: Icons.bolt,
    ),
    _NavItem(
      label: 'Account',
      icon: Icons.person_outline,
      activeIcon: Icons.person,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        border: Border(
          top: BorderSide(color: c.outlineVariant, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: _NavButton(
                    item: _items[i],
                    active: i == currentIndex,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.active,
    required this.onTap,
  });

  final _NavItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    final color = active ? c.primary : c.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      child: Semantics(
        button: true,
        selected: active,
        label: item.label,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              active ? item.activeIcon : item.icon,
              size: 20,
              color: color,
            ),
            const SizedBox(height: 2),
            Text(
              item.label,
              style: OffcloudTypography.labelSm(color),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
