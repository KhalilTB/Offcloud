import 'package:material_ui/material_ui.dart';
import 'package:offcloud_client/core/theme/app_theme.dart';
import 'package:offcloud_client/core/theme/offcloud_colors.dart';
import 'package:offcloud_client/core/theme/offcloud_typography.dart';
import 'package:offcloud_client/core/widgets/offcloud_card.dart';

class OffcloudEmptyState extends StatelessWidget {
  const OffcloudEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    return OffcloudCard(
      color: c.surfaceContainerLow,
      padding: const EdgeInsets.symmetric(
        horizontal: OffcloudMetrics.gutterXl,
        vertical: OffcloudMetrics.section,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 28, color: c.onSurfaceVariant),
          const SizedBox(height: OffcloudMetrics.gutterSm),
          Text(
            title,
            style: OffcloudTypography.titleMd(c.onSurface),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: OffcloudMetrics.gutterXs),
          Text(
            message,
            style: OffcloudTypography.bodySm(c.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[
            const SizedBox(height: OffcloudMetrics.gutterMd),
            action!,
          ],
        ],
      ),
    );
  }
}

class OffcloudErrorBanner extends StatelessWidget {
  const OffcloudErrorBanner({
    super.key,
    required this.message,
    this.code,
    this.onRetry,
  });

  final String message;
  final String? code;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    return OffcloudCard(
      color: c.errorContainer,
      borderColor: c.error.withValues(alpha: 0.4),
      padding: const EdgeInsets.all(OffcloudMetrics.gutterMd),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 18, color: c.onErrorContainer),
          const SizedBox(width: OffcloudMetrics.gutterSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: OffcloudTypography.bodySm(c.onErrorContainer),
                ),
                if (code != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'code: $code',
                    style: OffcloudTypography.monoSm(
                      c.onErrorContainer.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(width: OffcloudMetrics.gutterSm),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: c.onErrorContainer,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Retry',
                style: OffcloudTypography.labelSm(c.onErrorContainer),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
