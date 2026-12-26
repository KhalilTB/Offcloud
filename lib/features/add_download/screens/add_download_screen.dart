import 'package:file_picker/file_picker.dart';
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
import 'package:offcloud_client/core/widgets/offcloud_segmented_tabs.dart';
import 'package:offcloud_client/features/add_download/providers/add_download_provider.dart';

class AddDownloadScreen extends ConsumerStatefulWidget {
  const AddDownloadScreen({super.key});

  @override
  ConsumerState<AddDownloadScreen> createState() => _AddDownloadScreenState();
}

class _AddDownloadScreenState extends ConsumerState<AddDownloadScreen> {
  final _urlController = TextEditingController();

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    final state = ref.watch(addDownloadProvider);
    final notifier = ref.read(addDownloadProvider.notifier);

    ref.listen<AddDownloadState>(addDownloadProvider, (prev, next) {
      if (next.prefilledUrl != null &&
          next.prefilledUrl != prev?.prefilledUrl) {
        _urlController.text = next.prefilledUrl!;
        notifier.clearPrefillFlag();
      }
    });

    if (state.prefilledUrl != null &&
        _urlController.text != state.prefilledUrl) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _urlController.text = state.prefilledUrl!;
        notifier.clearPrefillFlag();
      });
    }

    return Column(
      children: [
        AppShellHeader(
          title: 'Add Download',
          trailing: OffcloudIconButton(
            icon: Icons.language,
            tooltip: 'View supported sites',
            onPressed: () => context.go('/account'),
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
                OffcloudSegmentedTabs(
                  items: const [
                    OffcloudSegmentItem(label: 'Paste URL', icon: Icons.link),
                    OffcloudSegmentItem(
                      label: 'Upload File',
                      icon: Icons.upload_file_outlined,
                    ),
                  ],
                  selectedIndex: state.selectedTabIndex,
                  onChanged: notifier.setTab,
                ),
                const SizedBox(height: OffcloudMetrics.gutterLg),
                if (state.selectedTabIndex == 0)
                  _buildPasteUrlPanel(c, state, notifier)
                else
                  _buildUploadFilePanel(c, state, notifier),
                if (state.statusBanner != null) ...[
                  const SizedBox(height: OffcloudMetrics.gutterMd),
                  _SuccessBanner(
                    message: state.statusBanner!,
                    onViewTransfers: () => context.go('/transfers'),
                  ),
                ],
                if (state.error != null) ...[
                  const SizedBox(height: OffcloudMetrics.gutterMd),
                  OffcloudErrorBanner(
                    message: state.error!.displayMessage,
                    code: state.error!.code.apiValue,
                  ),
                ],
                if (state.containerLinks.isNotEmpty) ...[
                  const SizedBox(height: OffcloudMetrics.gutterXl),
                  _ContainerLinksSection(
                    links: state.containerLinks,
                    selectedLinks: state.selectedContainerLinks,
                    isQueueing: state.isQueueingBatch,
                    onToggle: notifier.toggleContainerLink,
                    onQueueSelected: notifier.queueSelectedContainerLinks,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPasteUrlPanel(
    OffcloudColors c,
    AddDownloadState state,
    AddDownloadNotifier notifier,
  ) {
    return OffcloudCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Source URL',
            style: OffcloudTypography.labelLg(c.onSurface),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _urlController,
            minLines: 3,
            maxLines: 5,
            autocorrect: false,
            enableSuggestions: false,
            style: OffcloudTypography.monoSm(c.onSurface),
            decoration: InputDecoration(
              hintText: 'magnet:?xt=urn:btih:... or https://...',
              hintStyle: OffcloudTypography.monoSm(c.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Accepts magnet, torrent URL, NZB, HTTP, HTTPS, or FTP.',
            style: OffcloudTypography.bodySm(c.onSurfaceVariant),
          ),
          const SizedBox(height: OffcloudMetrics.gutterMd),
          FilledButton(
            onPressed: state.isSubmitting
                ? null
                : () async {
                    final ok = await notifier.queueUrl(_urlController.text);
                    if (ok && mounted) {
                      _urlController.clear();
                    }
                  },
            child: state.isSubmitting
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: c.onPrimary,
                    ),
                  )
                : const Text('Queue Download'),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadFilePanel(
    OffcloudColors c,
    AddDownloadState state,
    AddDownloadNotifier notifier,
  ) {
    final picked = state.pickedFile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DashedBorderBox(
          borderColor: c.outline,
          backgroundColor: c.surfaceContainerLow,
          onTap: state.isSubmitting ? null : () => _pickTorrentOrNzb(notifier),
          child: Padding(
            padding: const EdgeInsets.all(OffcloudMetrics.gutterXl),
            child: Column(
              children: [
                Icon(
                  picked != null
                      ? Icons.description_outlined
                      : Icons.cloud_upload_outlined,
                  size: 32,
                  color: c.primary,
                ),
                const SizedBox(height: OffcloudMetrics.gutterSm),
                Text(
                  picked != null ? picked.name : 'Choose .torrent or .nzb file',
                  style: OffcloudTypography.titleMd(c.onSurface),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  picked != null
                      ? '${OffcloudFormatters.formatBytes(picked.size)} · Tap to change file'
                      : 'Uploaded via multipart/form-data to /api/cloud',
                  style: OffcloudTypography.bodySm(c.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
                if (picked != null) ...[
                  const SizedBox(height: OffcloudMetrics.gutterSm),
                  TextButton(
                    onPressed: () => notifier.setPickedFile(null),
                    child: Text(
                      'Clear selection',
                      style: OffcloudTypography.labelSm(c.error),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: OffcloudMetrics.gutterMd),
        FilledButton.icon(
          onPressed: state.isSubmitting || picked == null
              ? null
              : () => notifier.uploadPickedFile(),
          icon: state.isSubmitting
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: c.onPrimary,
                  ),
                )
              : const Icon(Icons.cloud_upload_outlined, size: 17),
          label: const Text('Upload & Queue'),
        ),
      ],
    );
  }

  Future<void> _pickTorrentOrNzb(AddDownloadNotifier notifier) async {
    try {
      PlatformFile? file;
      try {
        file = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: const ['torrent', 'nzb'],
        );
      } catch (_) {
        file = await FilePicker.pickFile(type: FileType.any);
      }

      if (file == null) return;
      final bytes = await file.readAsBytes();
      final length = (await file.length()) ?? bytes.length;
      notifier.setPickedFile(
        PickedCloudFile(
          name: file.name,
          size: length,
          path: file.path,
          bytes: bytes,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not open file picker.')),
        );
    }
  }
}

class _SuccessBanner extends StatelessWidget {
  const _SuccessBanner({
    required this.message,
    required this.onViewTransfers,
  });

  final String message;
  final VoidCallback onViewTransfers;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    return OffcloudCard(
      color: c.successContainer,
      borderColor: c.success.withValues(alpha: 0.35),
      padding: const EdgeInsets.all(OffcloudMetrics.gutterMd),
      child: Row(
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 18,
            color: c.onSuccessContainer,
          ),
          const SizedBox(width: OffcloudMetrics.gutterSm),
          Expanded(
            child: Text(
              message,
              style: OffcloudTypography.bodySm(c.onSuccessContainer),
            ),
          ),
          TextButton(
            onPressed: onViewTransfers,
            style: TextButton.styleFrom(
              foregroundColor: c.onSuccessContainer,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Transfers',
              style: OffcloudTypography.labelSm(c.onSuccessContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContainerLinksSection extends StatelessWidget {
  const _ContainerLinksSection({
    required this.links,
    required this.selectedLinks,
    required this.isQueueing,
    required this.onToggle,
    required this.onQueueSelected,
  });

  final List<String> links;
  final Set<String> selectedLinks;
  final bool isQueueing;
  final ValueChanged<String> onToggle;
  final VoidCallback onQueueSelected;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    final selectedCount = links.where(selectedLinks.contains).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Folder Links Detected',
                style: OffcloudTypography.titleMd(c.onSurface),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: OffcloudMetrics.gutterSm),
            const OffcloudBadge(
              label: 'container_link',
              tone: OffcloudBadgeTone.warning,
              monospace: true,
            ),
          ],
        ),
        const SizedBox(height: OffcloudMetrics.gutterSm),
        Text(
          'Folder and container links (.dlc, .ccf, .rsdf) are not added as one transfer. Select the extracted links to queue individually:',
          style: OffcloudTypography.bodySm(c.onSurfaceVariant),
        ),
        const SizedBox(height: OffcloudMetrics.gutterSm),
        OffcloudCard(
          padding: const EdgeInsets.all(OffcloudMetrics.gutterMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < links.length; i++) ...[
                if (i > 0) Divider(color: c.outlineVariant, height: 1),
                InkWell(
                  onTap: () => onToggle(links[i]),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 22,
                          height: 22,
                          child: Checkbox(
                            value: selectedLinks.contains(links[i]),
                            onChanged: (_) => onToggle(links[i]),
                          ),
                        ),
                        const SizedBox(width: OffcloudMetrics.gutterSm),
                        Expanded(
                          child: Text(
                            links[i],
                            style: OffcloudTypography.monoSm(c.onSurface),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: OffcloudMetrics.gutterSm),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: selectedCount == 0 || isQueueing
                      ? null
                      : onQueueSelected,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 34),
                    textStyle: OffcloudTypography.labelSm(c.onPrimary, true),
                  ),
                  child: isQueueing
                      ? SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: c.onPrimary,
                          ),
                        )
                      : Text('Queue $selectedCount Selected'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DashedBorderBox extends StatelessWidget {
  const _DashedBorderBox({
    required this.borderColor,
    required this.backgroundColor,
    required this.child,
    this.onTap,
  });

  final Color borderColor;
  final Color backgroundColor;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRectPainter(
        color: borderColor,
        radius: OffcloudMetrics.radiusMd,
      ),
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(OffcloudMetrics.radiusMd),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(OffcloudMetrics.radiusMd),
          child: child,
        ),
      ),
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  const _DashedRectPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 5.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
