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
import 'package:offcloud_client/data/models/cache_models.dart';
import 'package:offcloud_client/data/providers/core_providers.dart';
import 'package:offcloud_client/features/add_download/providers/add_download_provider.dart';
import 'package:offcloud_client/features/cache/providers/cache_lookup_provider.dart';

class CacheLookupScreen extends ConsumerStatefulWidget {
  const CacheLookupScreen({super.key});

  @override
  ConsumerState<CacheLookupScreen> createState() => _CacheLookupScreenState();
}

class _CacheLookupScreenState extends ConsumerState<CacheLookupScreen> {
  final _inputController = TextEditingController();

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    final state = ref.watch(cacheLookupProvider);
    final notifier = ref.read(cacheLookupProvider.notifier);

    return Column(
      children: [
        AppShellHeader(
          title: 'Cache Lookup',
          trailing: InkWell(
            onTap: notifier.toggleIncludeFiles,
            borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Text(
                'includeFiles: ${state.includeFiles}',
                style: OffcloudTypography.monoSm(c.onSurfaceVariant),
              ),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              OffcloudMetrics.pageMargin,
              OffcloudMetrics.gutterLg,
              OffcloudMetrics.pageMargin,
              OffcloudMetrics.section,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OffcloudCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Magnet Links (one per line)',
                        style: OffcloudTypography.labelLg(c.onSurface),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _inputController,
                        minLines: 3,
                        maxLines: 6,
                        autocorrect: false,
                        enableSuggestions: false,
                        style: OffcloudTypography.monoSm(c.onSurface),
                        decoration: InputDecoration(
                          hintText: 'magnet:?xt=urn:btih:...',
                          hintStyle: OffcloudTypography.monoSm(
                            c.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: OffcloudMetrics.gutterMd),
                      FilledButton(
                        onPressed: state.isChecking
                            ? null
                            : () => notifier.checkCache(_inputController.text),
                        child: state.isChecking
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: c.onPrimary,
                                ),
                              )
                            : const Text('Check Cache'),
                      ),
                    ],
                  ),
                ),
                if (state.error != null) ...[
                  const SizedBox(height: OffcloudMetrics.gutterMd),
                  OffcloudErrorBanner(
                    message: state.error!.displayMessage,
                    code: state.error!.code.apiValue,
                  ),
                ],
                if (state.results.isNotEmpty) ...[
                  const SizedBox(height: OffcloudMetrics.gutterXl),
                  Text(
                    'Results (${state.results.length})',
                    style: OffcloudTypography.titleMd(c.onSurface),
                  ),
                  const SizedBox(height: OffcloudMetrics.gutterMd),
                  for (var i = 0; i < state.results.length; i++) ...[
                    if (i > 0) const SizedBox(height: OffcloudMetrics.gutterMd),
                    _CacheResultCard(
                      item: state.results[i],
                      isLoadingDownload: state.loadingDownloadUrls.contains(
                        state.results[i].sourceUrl,
                      ),
                      downloadFiles:
                          state.downloadLinksByUrl[state.results[i].sourceUrl],
                      downloadError:
                          state.downloadErrorByUrl[state.results[i].sourceUrl],
                      onGetDownloadLinks: () => notifier.fetchDownloadLinks(
                        state.results[i].sourceUrl,
                      ),
                      onQueueToCloud: () {
                        ref
                            .read(addDownloadProvider.notifier)
                            .prefillUrl(state.results[i].sourceUrl);
                        context.go('/add');
                      },
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CacheResultCard extends ConsumerWidget {
  const _CacheResultCard({
    required this.item,
    required this.isLoadingDownload,
    required this.downloadFiles,
    required this.downloadError,
    required this.onGetDownloadLinks,
    required this.onQueueToCloud,
  });

  final CacheInfoItem item;
  final bool isLoadingDownload;
  final List<CacheDownloadFile>? downloadFiles;
  final String? downloadError;
  final VoidCallback onGetDownloadLinks;
  final VoidCallback onQueueToCloud;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = OffcloudColors.of(context);
    final linkActions = ref.read(linkActionsProvider);
    final title = OffcloudFormatters.formatMagnetTitle(item.sourceUrl);

    if (!item.cached) {
      return OffcloudCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: OffcloudTypography.titleMd(c.onSurface),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Not currently cached on Offcloud.',
                        style: OffcloudTypography.bodySm(c.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: OffcloudMetrics.gutterSm),
                const OffcloudBadge(
                  label: 'Not Cached',
                  tone: OffcloudBadgeTone.neutral,
                ),
              ],
            ),
            const SizedBox(height: OffcloudMetrics.gutterMd),
            Divider(color: c.outlineVariant, height: 1),
            const SizedBox(height: OffcloudMetrics.gutterSm),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                onPressed: onQueueToCloud,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 32),
                  textStyle: OffcloudTypography.labelSm(c.onSurface),
                ),
                child: const Text('Queue to Cloud'),
              ),
            ),
          ],
        ),
      );
    }

    final fileCount = downloadFiles?.length ?? item.files.length;
    final totalBytes = downloadFiles != null
        ? downloadFiles!.fold<int>(0, (sum, f) => sum + f.size)
        : item.totalSize;

    return OffcloudCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: OffcloudTypography.titleMd(c.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      fileCount > 0
                          ? '$fileCount file${fileCount == 1 ? '' : 's'} · ${OffcloudFormatters.formatBytes(totalBytes)} total'
                          : 'Cached and ready for direct download',
                      style: OffcloudTypography.monoSm(c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: OffcloudMetrics.gutterSm),
              const OffcloudBadge(
                label: 'CACHED',
                tone: OffcloudBadgeTone.success,
              ),
            ],
          ),
          if (downloadFiles != null && downloadFiles!.isNotEmpty) ...[
            const SizedBox(height: OffcloudMetrics.gutterMd),
            Container(
              padding: const EdgeInsets.all(OffcloudMetrics.gutterSm),
              decoration: BoxDecoration(
                color: c.surfaceContainerLow,
                borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
                border: Border.all(color: c.outlineVariant, width: 1),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < downloadFiles!.length; i++) ...[
                    if (i > 0)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Divider(color: c.outlineVariant, height: 1),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                downloadFiles![i].fullPath,
                                style: OffcloudTypography.monoSm(c.onSurface),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                OffcloudFormatters.formatBytes(
                                  downloadFiles![i].size,
                                ),
                                style: OffcloudTypography.monoSm(
                                  c.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: OffcloudMetrics.gutterSm),
                        OffcloudIconButton(
                          icon: Icons.content_copy_outlined,
                          tooltip:
                              'Copy download URL for ${downloadFiles![i].filename}',
                          backgroundColor: c.surfaceContainerLowest,
                          onPressed: () => linkActions.copy(
                            context,
                            downloadFiles![i].url,
                            successMessage: 'Direct download URL copied',
                          ),
                        ),
                        const SizedBox(width: 6),
                        OffcloudIconButton(
                          icon: Icons.download_outlined,
                          tooltip: 'Download ${downloadFiles![i].filename}',
                          isPrimary: true,
                          onPressed: () => linkActions.openUrl(
                            context,
                            downloadFiles![i].url,
                            errorMessage: 'Unable to open download URL.',
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ] else if (item.files.isNotEmpty) ...[
            const SizedBox(height: OffcloudMetrics.gutterMd),
            Container(
              padding: const EdgeInsets.all(OffcloudMetrics.gutterSm),
              decoration: BoxDecoration(
                color: c.surfaceContainerLow,
                borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
                border: Border.all(color: c.outlineVariant, width: 1),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < item.files.length; i++) ...[
                    if (i > 0) const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.files[i].fullPath,
                            style: OffcloudTypography.monoSm(c.onSurface),
                          ),
                        ),
                        const SizedBox(width: OffcloudMetrics.gutterSm),
                        Text(
                          OffcloudFormatters.formatBytes(item.files[i].size),
                          style: OffcloudTypography.monoSm(c.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (downloadError != null) ...[
            const SizedBox(height: OffcloudMetrics.gutterSm),
            OffcloudErrorBanner(message: downloadError!),
          ],
          const SizedBox(height: OffcloudMetrics.gutterMd),
          Divider(color: c.outlineVariant, height: 1),
          const SizedBox(height: OffcloudMetrics.gutterSm),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: isLoadingDownload ? null : onGetDownloadLinks,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                minimumSize: const Size(0, 32),
                textStyle: OffcloudTypography.labelSm(c.onPrimary),
              ),
              icon: isLoadingDownload
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: c.onPrimary,
                      ),
                    )
                  : const Icon(Icons.bolt, size: 15),
              label: Text(
                downloadFiles != null
                    ? 'Refresh Download Links'
                    : 'Get Download Links',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
