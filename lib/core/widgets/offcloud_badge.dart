import 'package:material_ui/material_ui.dart';
import 'package:offcloud_client/core/theme/app_theme.dart';
import 'package:offcloud_client/core/theme/offcloud_colors.dart';
import 'package:offcloud_client/core/theme/offcloud_typography.dart';

enum OffcloudBadgeTone {
  success,
  secondary,
  warning,
  error,
  neutral,
}

/// Compact 4px-radius status badge matching the Warm Paper Utility tokens.
class OffcloudBadge extends StatelessWidget {
  const OffcloudBadge({
    super.key,
    required this.label,
    required this.tone,
    this.showDot = false,
    this.monospace = false,
  });

  final String label;
  final OffcloudBadgeTone tone;
  final bool showDot;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    final (Color bg, Color fg, Color dot) = switch (tone) {
      OffcloudBadgeTone.success => (
        c.successContainer,
        c.onSuccessContainer,
        c.success,
      ),
      OffcloudBadgeTone.secondary => (
        c.secondaryContainer,
        c.onSecondaryContainer,
        c.secondary,
      ),
      OffcloudBadgeTone.warning => (
        c.warningContainer,
        c.onWarningContainer,
        c.warning,
      ),
      OffcloudBadgeTone.error => (
        c.errorContainer,
        c.onErrorContainer,
        c.error,
      ),
      OffcloudBadgeTone.neutral => (
        c.surfaceContainerHigh,
        c.onSurfaceVariant,
        c.onSurfaceVariant,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dot,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: monospace
                ? OffcloudTypography.monoSm(fg)
                : OffcloudTypography.labelSm(fg, true),
          ),
        ],
      ),
    );
  }
}
