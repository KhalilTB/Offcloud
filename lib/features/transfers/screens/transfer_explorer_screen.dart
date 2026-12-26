import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:offcloud_client/core/theme/app_theme.dart';
import 'package:offcloud_client/core/theme/offcloud_colors.dart';
import 'package:offcloud_client/core/theme/offcloud_typography.dart';
import 'package:offcloud_client/core/utils/formatters.dart';
import 'package:offcloud_client/core/widgets/app_shell_header.dart';
import 'package:offcloud_client/core/widgets/empty_error_views.dart';
import 'package:offcloud_client/core/widgets/offcloud_badge.dart';
import 'package:offcloud_client/core/widgets/offcloud_card.dart';
import 'package:offcloud_client/data/models/cloud_models.dart';
import 'package:offcloud_client/data/providers/core_providers.dart';
import 'package:offcloud_client/features/transfers/providers/transfer_explorer_provider.dart';

class TransferExplorerScreen extends ConsumerWidget {
  const TransferExplorerScreen({
    super.key,
    required this.requestId,
  });

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = OffcloudColors.of(context);
    final state = ref.watch(transferExplorerProvider(requestId));
    final notifier = ref.read(transferExplorerProvider(requestId).notifier);
    final linkActions = ref.read(linkActionsProvider);

    final transfer = state.transfer;
    final exploreResult = state.exploreResult;

    return Column(
      children: [
        AppShellHeader(
          title: 'Transfer Explorer',
          leading: OffcloudIconButton(
            icon: Icons.arrow_back,
            tooltip: 'Back to Cloud Transfers',
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/transfers');
              }
            },
          ),
          trailing: OffcloudIconButton(
            icon: Icons.delete_outline,
            tooltip: 'Remove transfer',
            isDestructive: true,
            isLoading: state.isRemoving,
            onPressed: () => _confirmDelete(context, notifier),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: c.primary,
            onRefresh: notifier.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                OffcloudMetrics.pageMargin,
                OffcloudMetrics.gutterLg,
                OffcloudMetrics.pageMargin,
                OffcloudMetrics.section,
              ),
              children: [
                if (transfer != null)
                  _MetadataSummaryCard(
                    transfer: transfer,
                    exploreResult: exploreResult,
                  ),
                if (state.error != null) ...[
                  const SizedBox(height: OffcloudMetrics.gutterMd),
                  OffcloudErrorBanner(
                    message: state.error!.displayMessage,
                    code: state.error!.code.apiValue,
                    onRetry: notifier.load,
                  ),
                ],
                const SizedBox(height: OffcloudMetrics.gutterLg),
                if (state.isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (transfer != null && transfer.isActive)
                  _ActiveTransferPanel(
                    transfer: transfer,
                    onRefresh: notifier.load,
                  )
                else if (transfer != null && transfer.isError)
                  OffcloudErrorBanner(
                    message: transfer.effectiveErrorMessage,
                    code: transfer.rawErrorCode,
                  )
                else if (exploreResult is SingleFileExploreResult)
                  _SingleFileCard(
                    fileName: transfer?.fileName ?? requestId,
                    result: exploreResult,
                    onCopy: () => linkActions.copy(
                      context,
                      exploreResult.directDownloadUrl,
                      successMessage: 'Download URL copied',
                    ),
                    onDownload: () => linkActions.openUrl(
                      context,
                      exploreResult.directDownloadUrl,
                      errorMessage: 'Could not launch file download.',
                    ),
                  )
                else if (exploreResult is MultiFileExploreResult) ...[
                  _buildMultiFileView(
                    context,
                    c,
                    exploreResult,
                    transfer?.fileName,
                    linkActions,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMultiFileView(
    BuildContext context,
    OffcloudColors c,
    MultiFileExploreResult result,
    String? fallbackRootName,
    dynamic linkActions,
  ) {
    if (result.files.isEmpty) {
      return const OffcloudEmptyState(
        icon: Icons.folder_off_outlined,
        title: 'No files returned',
        message: 'This transfer has no explorable files available.',
      );
    }

    final prefix = result.commonFolderPrefix;
    final breadcrumbText = prefix.isNotEmpty
        ? prefix.join(' / ')
        : (fallbackRootName ?? 'Root');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: OffcloudMetrics.gutterMd,
            vertical: OffcloudMetrics.gutterSm,
          ),
          decoration: BoxDecoration(
            color: c.surfaceContainer,
            borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
            border: Border.all(color: c.outlineVariant, width: 1),
          ),
          child: Row(
            children: [
              Icon(
                Icons.folder_outlined,
                size: 16,
                color: c.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  breadcrumbText,
                  style: OffcloudTypography.monoSm(c.onSurface),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: OffcloudMetrics.gutterMd),
        for (var i = 0; i < result.files.length; i++) ...[
          if (i > 0) const SizedBox(height: OffcloudMetrics.gutterSm),
          _ExploreFileRow(
            file: result.files[i],
            commonPrefixLength: prefix.length,
            onCopy: () => linkActions.copy(
              context,
              result.files[i].url,
              successMessage: 'Direct URL copied',
            ),
            onDownload: () => linkActions.openUrl(
              context,
              result.files[i].url,
              errorMessage: 'Unable to open download URL.',
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    TransferExplorerNotifier notifier,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final c = OffcloudColors.of(ctx);
        return AlertDialog(
          title: const Text('Remove transfer?'),
          content: const Text(
            'This will remove the transfer from your active Offcloud cloud list.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: c.error,
                foregroundColor: c.onError,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;
    final ok = await notifier.removeTransfer();
    if (ok && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Transfer removed.')));
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/transfers');
      }
    }
  }
}

class _MetadataSummaryCard extends StatelessWidget {
  const _MetadataSummaryCard({
    required this.transfer,
    required this.exploreResult,
  });

  final CloudTransfer transfer;
  final ExploreResult? exploreResult;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    final Widget badge = switch (transfer.status) {
      TransferStatus.downloaded => const OffcloudBadge(
        label: 'Downloaded',
        tone: OffcloudBadgeTone.success,
      ),
      TransferStatus.created => OffcloudBadge(
        label: OffcloudFormatters.formatPercent(transfer.progress),
        tone: OffcloudBadgeTone.secondary,
      ),
      TransferStatus.error => const OffcloudBadge(
        label: 'Failed',
        tone: OffcloudBadgeTone.error,
      ),
    };

    String? statsText;
    if (exploreResult is MultiFileExploreResult) {
      final multi = exploreResult as MultiFileExploreResult;
      statsText =
          '${multi.files.length} file${multi.files.length == 1 ? '' : 's'} · ${OffcloudFormatters.formatBytes(multi.totalSize)}';
    } else if (exploreResult is SingleFileExploreResult) {
      statsText = 'Single file';
    }

    return OffcloudCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  transfer.fileName,
                  style: OffcloudTypography.titleMd(c.onSurface),
                ),
              ),
              const SizedBox(width: OffcloudMetrics.gutterSm),
              badge,
            ],
          ),
          const SizedBox(height: OffcloudMetrics.gutterSm),
          Wrap(
            spacing: OffcloudMetrics.gutterMd,
            runSpacing: 4,
            children: [
              Text(
                transfer.requestId,
                style: OffcloudTypography.monoSm(c.onSurfaceVariant),
              ),
              if (statsText != null)
                Text(
                  statsText,
                  style: OffcloudTypography.monoSm(c.onSurfaceVariant),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActiveTransferPanel extends StatelessWidget {
  const _ActiveTransferPanel({
    required this.transfer,
    required this.onRefresh,
  });

  final CloudTransfer transfer;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    return OffcloudCard(
      color: c.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Transfer in progress',
            style: OffcloudTypography.titleMd(c.onSurface),
          ),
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
          const SizedBox(height: OffcloudMetrics.gutterSm),
          Text(
            transfer.message ?? 'Files will appear once the transfer finishes.',
            style: OffcloudTypography.bodySm(c.onSurfaceVariant),
          ),
          const SizedBox(height: OffcloudMetrics.gutterMd),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Check Status'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SingleFileCard extends StatelessWidget {
  const _SingleFileCard({
    required this.fileName,
    required this.result,
    required this.onCopy,
    required this.onDownload,
  });

  final String fileName;
  final SingleFileExploreResult result;
  final VoidCallback onCopy;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    return OffcloudCard(
      padding: const EdgeInsets.all(OffcloudMetrics.gutterMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _iconForFileName(fileName),
                size: 20,
                color: c.secondary,
              ),
              const SizedBox(width: OffcloudMetrics.gutterSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fileName,
                      style: OffcloudTypography.bodyMd(c.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Single-file cloud transfer',
                      style: OffcloudTypography.bodySm(c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: OffcloudMetrics.gutterSm),
              OffcloudIconButton(
                icon: Icons.content_copy_outlined,
                tooltip: 'Copy direct URL for $fileName',
                backgroundColor: c.surfaceContainerLow,
                onPressed: onCopy,
              ),
              const SizedBox(width: 6),
              OffcloudIconButton(
                icon: Icons.download_outlined,
                tooltip: 'Download $fileName',
                isPrimary: true,
                onPressed: onDownload,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExploreFileRow extends StatelessWidget {
  const _ExploreFileRow({
    required this.file,
    required this.commonPrefixLength,
    required this.onCopy,
    required this.onDownload,
  });

  final ExploreFile file;
  final int commonPrefixLength;
  final VoidCallback onCopy;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    final remainingFolders = file.folderSegments.length > commonPrefixLength
        ? file.folderSegments.sublist(commonPrefixLength)
        : const <String>[];
    final iconData = _iconForFileName(file.fileName);
    final isMedia = _isVideoFile(file.fileName);

    return OffcloudCard(
      padding: const EdgeInsets.all(OffcloudMetrics.gutterMd),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            iconData,
            size: 20,
            color: isMedia ? c.secondary : c.onSurfaceVariant,
          ),
          const SizedBox(width: OffcloudMetrics.gutterSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.fileName,
                  style: OffcloudTypography.bodyMd(c.onSurface),
                ),
                if (remainingFolders.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    remainingFolders.join(' / '),
                    style: OffcloudTypography.monoSm(c.onSurfaceVariant),
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  OffcloudFormatters.formatBytes(file.size),
                  style: OffcloudTypography.monoSm(c.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: OffcloudMetrics.gutterSm),
          OffcloudIconButton(
            icon: Icons.content_copy_outlined,
            tooltip: 'Copy direct URL for ${file.fileName}',
            backgroundColor: c.surfaceContainerLow,
            onPressed: onCopy,
          ),
          const SizedBox(width: 6),
          OffcloudIconButton(
            icon: Icons.download_outlined,
            tooltip: 'Download ${file.fileName}',
            isPrimary: true,
            onPressed: onDownload,
          ),
        ],
      ),
    );
  }
}

bool _isVideoFile(String name) {
  final lower = name.toLowerCase();
  return lower.endsWith('.mkv') ||
      lower.endsWith('.mp4') ||
      lower.endsWith('.avi') ||
      lower.endsWith('.mov') ||
      lower.endsWith('.webm') ||
      lower.endsWith('.m4v');
}

IconData _iconForFileName(String name) {
  final lower = name.toLowerCase();
  if (_isVideoFile(lower)) return Icons.movie_outlined;
  if (lower.endsWith('.srt') ||
      lower.endsWith('.ass') ||
      lower.endsWith('.vtt') ||
      lower.endsWith('.sub') ||
      lower.contains('subtitle')) {
    return Icons.subtitles_outlined;
  }
  if (lower.endsWith('.mp3') ||
      lower.endsWith('.flac') ||
      lower.endsWith('.aac') ||
      lower.endsWith('.wav')) {
    return Icons.audiotrack_outlined;
  }
  if (lower.endsWith('.zip') ||
      lower.endsWith('.rar') ||
      lower.endsWith('.tar') ||
      lower.endsWith('.gz') ||
      lower.endsWith('.7z')) {
    return Icons.folder_zip_outlined;
  }
  return Icons.insert_drive_file_outlined;
}
