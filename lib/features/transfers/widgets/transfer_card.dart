import 'package:material_ui/material_ui.dart';
import 'package:offcloud_client/core/theme/app_theme.dart';
import 'package:offcloud_client/core/theme/offcloud_colors.dart';
import 'package:offcloud_client/core/theme/offcloud_typography.dart';
import 'package:offcloud_client/core/utils/formatters.dart';
import 'package:offcloud_client/core/widgets/offcloud_badge.dart';
import 'package:offcloud_client/core/widgets/offcloud_card.dart';
import 'package:offcloud_client/data/models/cloud_models.dart';

/// Card representing an active, downloaded, or failed cloud transfer.
class TransferCard extends StatelessWidget {
  const TransferCard({
    super.key,
    required this.transfer,
    required this.isSelected,
    required this.isKnownSingleFile,
    required this.onToggleSelected,
    required this.onExplore,
    required this.onDownloadSingleFile,
    this.onTapActive,
  });

  final CloudTransfer transfer;
  final bool isSelected;
  final bool isKnownSingleFile;
  final VoidCallback onToggleSelected;
  final VoidCallback onExplore;
  final VoidCallback onDownloadSingleFile;
  final VoidCallback? onTapActive;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    final relativeTime = OffcloudFormatters.formatRelativeTime(
      transfer.createdOn,
    );

    final subtitle = switch (transfer.status) {
      TransferStatus.error when transfer.rawErrorCode != null =>
        '${transfer.requestId} · errorCode: ${transfer.rawErrorCode}',
      _ when relativeTime.isNotEmpty =>
        '${transfer.requestId} · $relativeTime',
      _ => transfer.requestId,
    };

    final Widget statusBadge = switch (transfer.status) {
      TransferStatus.created => OffcloudBadge(
        label: OffcloudFormatters.formatPercent(transfer.progress),
        tone: OffcloudBadgeTone.secondary,
      ),
      TransferStatus.downloaded => const OffcloudBadge(
        label: 'Downloaded',
        tone: OffcloudBadgeTone.success,
      ),
      TransferStatus.error => const OffcloudBadge(
        label: 'Failed',
        tone: OffcloudBadgeTone.error,
      ),
    };

    return OffcloudCard(
      onTap: transfer.isActive
          ? onTapActive
          : transfer.isDownloaded
          ? onExplore
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: Checkbox(
                    value: isSelected,
                    onChanged: (_) => onToggleSelected(),
                    semanticLabel: 'Select ${transfer.fileName}',
                  ),
                ),
              ),
              const SizedBox(width: OffcloudMetrics.gutterSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transfer.fileName,
                      style: OffcloudTypography.titleMd(c.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: OffcloudTypography.monoSm(c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: OffcloudMetrics.gutterSm),
              statusBadge,
            ],
          ),
          if (transfer.isActive) ...[
            const SizedBox(height: OffcloudMetrics.gutterSm),
            ClipRRect(
              borderRadius: BorderRadius.circular(OffcloudMetrics.radiusFull),
              child: SizedBox(
                height: 6,
                child: LinearProgressIndicator(
                  value: transfer.progress?.clamp(0.0, 1.0),
                  backgroundColor: c.surfaceContainerHigh,
                  valueColor: AlwaysStoppedAnimation<Color>(c.secondary),
                ),
              ),
            ),
            if (transfer.message != null &&
                transfer.message!.trim().isNotEmpty) ...[
              const SizedBox(height: OffcloudMetrics.gutterSm),
              Text(
                transfer.message!.trim(),
                style: OffcloudTypography.bodySm(c.onSurfaceVariant),
              ),
            ],
          ],
          if (transfer.isDownloaded) ...[
            const SizedBox(height: OffcloudMetrics.gutterMd),
            Divider(color: c.outlineVariant, height: 1),
            const SizedBox(height: OffcloudMetrics.gutterSm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    isKnownSingleFile ? 'Single file' : 'Multi-file folder',
                    style: OffcloudTypography.bodySm(c.onSurfaceVariant),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: OffcloudMetrics.gutterSm),
                if (isKnownSingleFile)
                  OutlinedButton.icon(
                    onPressed: onDownloadSingleFile,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 32),
                      textStyle: OffcloudTypography.labelSm(c.onSurface),
                    ),
                    icon: const Icon(Icons.download_outlined, size: 15),
                    label: const Text('Download File'),
                  )
                else
                  FilledButton.icon(
                    onPressed: onExplore,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 32),
                      textStyle: OffcloudTypography.labelSm(c.onPrimary),
                    ),
                    icon: const Icon(Icons.folder_open_outlined, size: 15),
                    label: const Text('Explore Files'),
                  ),
              ],
            ),
          ],
          if (transfer.isError) ...[
            const SizedBox(height: OffcloudMetrics.gutterSm),
            Text(
              transfer.effectiveErrorMessage,
              style: OffcloudTypography.bodySm(c.error),
            ),
          ],
        ],
      ),
    );
  }
}
