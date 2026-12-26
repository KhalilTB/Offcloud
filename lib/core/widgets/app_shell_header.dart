import 'package:material_ui/material_ui.dart';
import 'package:offcloud_client/core/theme/app_theme.dart';
import 'package:offcloud_client/core/theme/offcloud_colors.dart';
import 'package:offcloud_client/core/theme/offcloud_typography.dart';

/// Shared sticky app-shell header matching the Stitch screens:
/// - Terracotta 32x32 rounded-sm badge with cloud_done icon (or custom leading)
/// - Manrope headline-md title
/// - Optional trailing action (icon button, text button, or mono tag)
/// - 1px hairline bottom border
class AppShellHeader extends StatelessWidget {
  const AppShellHeader({
    super.key,
    required this.title,
    this.leading,
    this.trailing,
  });

  final String title;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(
          bottom: BorderSide(color: c.outlineVariant, width: 1),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OffcloudMetrics.pageMargin,
            vertical: OffcloudMetrics.gutterMd,
          ),
          child: Row(
            children: [
              leading ?? const OffcloudLogoMark(size: 32),
              const SizedBox(width: OffcloudMetrics.gutterSm),
              Expanded(
                child: Text(
                  title,
                  style: OffcloudTypography.headlineMd(c.onSurface),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: OffcloudMetrics.gutterSm),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Brand logo mark matching the launcher icon.
class OffcloudLogoMark extends StatelessWidget {
  const OffcloudLogoMark({
    super.key,
    this.size = 32,
    this.borderRadius = OffcloudMetrics.radiusSm,
  });

  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.asset(
        'assets/icon/app_icon.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

/// Outlined 36x36 square icon button used in headers and file rows.
class OffcloudIconButton extends StatelessWidget {
  const OffcloudIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isPrimary = false,
    this.isDestructive = false,
    this.backgroundColor,
    this.isLoading = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final bool isDestructive;
  final Color? backgroundColor;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    final bg =
        backgroundColor ??
        (isPrimary ? c.primary : c.surfaceContainerLowest);
    final fg = isPrimary
        ? c.onPrimary
        : isDestructive
        ? c.error
        : c.onSurface;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
              border: isPrimary
                  ? null
                  : Border.all(color: c.outlineVariant, width: 1),
            ),
            alignment: Alignment.center,
            child: isLoading
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: fg,
                    ),
                  )
                : Icon(icon, size: 18, color: fg),
          ),
        ),
      ),
    );
  }
}
