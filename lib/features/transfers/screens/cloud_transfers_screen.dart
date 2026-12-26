import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:offcloud_client/core/theme/app_theme.dart';
import 'package:offcloud_client/core/theme/offcloud_colors.dart';
import 'package:offcloud_client/core/theme/offcloud_typography.dart';
import 'package:offcloud_client/core/widgets/app_shell_header.dart';
import 'package:offcloud_client/core/widgets/empty_error_views.dart';
import 'package:offcloud_client/data/providers/core_providers.dart';
import 'package:offcloud_client/features/transfers/providers/transfers_provider.dart';
import 'package:offcloud_client/features/transfers/widgets/transfer_card.dart';

class CloudTransfersScreen extends ConsumerWidget {
  const CloudTransfersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = OffcloudColors.of(context);
    final state = ref.watch(transfersProvider);
    final notifier = ref.read(transfersProvider.notifier);
    final linkActions = ref.read(linkActionsProvider);

    return Column(
      children: [
        AppShellHeader(
          title: 'Cloud Transfers',
          trailing: OffcloudIconButton(
            icon: Icons.refresh,
            tooltip: 'Refresh transfer statuses',
            isLoading: state.isRefreshing,
            onPressed: () => notifier.loadTransfers(),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: c.primary,
            onRefresh: () => notifier.loadTransfers(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                OffcloudMetrics.pageMargin,
                OffcloudMetrics.gutterLg,
                OffcloudMetrics.pageMargin,
                OffcloudMetrics.section,
              ),
              children: [
                _FilterChipsRow(
                  state: state,
                  onSelected: notifier.setFilter,
                ),
                if (state.selectedIds.isNotEmpty) ...[
                  const SizedBox(height: OffcloudMetrics.gutterMd),
                  _BatchRemoveBar(
                    count: state.selectedIds.length,
                    isRemoving: state.isRemoving,
                    onRemove: () async {
                      final count = state.selectedIds.length;
                      final ok = await notifier.removeSelected();
                      if (ok && context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                'Removed $count transfer${count == 1 ? '' : 's'}.',
                              ),
                            ),
                          );
                      }
                    },
                  ),
                ],
                if (state.error != null) ...[
                  const SizedBox(height: OffcloudMetrics.gutterMd),
                  OffcloudErrorBanner(
                    message: state.error!.displayMessage,
                    code: state.error!.code.apiValue,
                    onRetry: () => notifier.loadTransfers(),
                  ),
                ],
                const SizedBox(height: OffcloudMetrics.gutterMd),
                if (state.isLoading && state.transfers.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (state.filteredTransfers.isEmpty)
                  OffcloudEmptyState(
                    icon: Icons.cloud_queue_outlined,
                    title: state.transfers.isEmpty
                        ? 'No active cloud transfers'
                        : 'No transfers match this filter',
                    message: state.transfers.isEmpty
                        ? 'Queue a magnet link, URL, or .torrent/.nzb file to start transferring in the cloud.'
                        : 'Switch back to All to view your other cloud transfers.',
                    action: state.transfers.isEmpty
                        ? FilledButton.icon(
                            onPressed: () => context.go('/add'),
                            icon: const Icon(Icons.add_circle_outline, size: 17),
                            label: const Text('Add Download'),
                          )
                        : OutlinedButton(
                            onPressed: () =>
                                notifier.setFilter(TransferFilter.all),
                            child: const Text('Show All Transfers'),
                          ),
                  )
                else
                  for (var i = 0; i < state.filteredTransfers.length; i++) ...[
                    if (i > 0) const SizedBox(height: OffcloudMetrics.gutterMd),
                    Builder(
                      builder: (context) {
                        final transfer = state.filteredTransfers[i];
                        return TransferCard(
                          transfer: transfer,
                          isSelected: state.selectedIds.contains(
                            transfer.requestId,
                          ),
                          isKnownSingleFile: state.knownSingleFileIds.contains(
                            transfer.requestId,
                          ),
                          onToggleSelected: () =>
                              notifier.toggleSelection(transfer.requestId),
                          onExplore: () =>
                              context.push('/transfers/${transfer.requestId}'),
                          onDownloadSingleFile: () => linkActions.openUrl(
                            context,
                            'https://offcloud.com/cloud/download/${transfer.requestId}',
                            errorMessage: 'Unable to launch direct download.',
                          ),
                          onTapActive: () =>
                              context.push('/transfers/${transfer.requestId}'),
                        );
                      },
                    ),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterChipsRow extends StatelessWidget {
  const _FilterChipsRow({
    required this.state,
    required this.onSelected,
  });

  final TransfersState state;
  final ValueChanged<TransferFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final chips = [
      (TransferFilter.all, 'All (${state.allCount})'),
      (TransferFilter.active, 'Active (${state.activeCount})'),
      (TransferFilter.ready, 'Ready (${state.readyCount})'),
      (TransferFilter.failed, 'Failed (${state.failedCount})'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            _FilterChipButton(
              label: chips[i].$2,
              selected: state.filter == chips[i].$1,
              onTap: () => onSelected(chips[i].$1),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    return Material(
      color: selected ? c.onSurface : c.surfaceContainer,
      borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
            border: selected
                ? null
                : Border.all(color: c.outlineVariant, width: 1),
          ),
          child: Text(
            label,
            style: OffcloudTypography.labelSm(
              selected ? c.surface : c.onSurfaceVariant,
              true,
            ),
          ),
        ),
      ),
    );
  }
}

class _BatchRemoveBar extends StatelessWidget {
  const _BatchRemoveBar({
    required this.count,
    required this.isRemoving,
    required this.onRemove,
  });

  final int count;
  final bool isRemoving;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: OffcloudMetrics.gutterMd,
        vertical: OffcloudMetrics.gutterSm,
      ),
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(OffcloudMetrics.radiusMd),
        border: Border.all(color: c.outlineVariant, width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              '$count selected for removal',
              style: OffcloudTypography.bodySm(c.onSurfaceVariant, true),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: OffcloudMetrics.gutterSm),
          FilledButton.icon(
            onPressed: isRemoving ? null : onRemove,
            style: FilledButton.styleFrom(
              backgroundColor: c.error,
              foregroundColor: c.onError,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 30),
              textStyle: OffcloudTypography.labelSm(c.onError),
            ),
            icon: isRemoving
                ? SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: c.onError,
                    ),
                  )
                : const Icon(Icons.delete_outline, size: 15),
            label: const Text('Remove Selected'),
          ),
        ],
      ),
    );
  }
}
