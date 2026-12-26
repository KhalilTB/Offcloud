import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offcloud_client/data/models/cloud_models.dart';
import 'package:offcloud_client/data/models/offcloud_error.dart';
import 'package:offcloud_client/data/providers/core_providers.dart';
import 'package:offcloud_client/features/transfers/providers/transfers_provider.dart';

class PickedCloudFile {
  const PickedCloudFile({
    required this.name,
    required this.size,
    this.path,
    this.bytes,
  });

  final String name;
  final int size;
  final String? path;
  final Uint8List? bytes;
}

class AddDownloadState {
  const AddDownloadState({
    this.selectedTabIndex = 0,
    this.prefilledUrl,
    this.pickedFile,
    this.isSubmitting = false,
    this.isQueueingBatch = false,
    this.containerLinks = const [],
    this.selectedContainerLinks = const {},
    this.lastCreated,
    this.statusBanner,
    this.error,
  });

  final int selectedTabIndex;
  final String? prefilledUrl;
  final PickedCloudFile? pickedFile;
  final bool isSubmitting;
  final bool isQueueingBatch;
  final List<String> containerLinks;
  final Set<String> selectedContainerLinks;
  final CloudCreateResponse? lastCreated;
  final String? statusBanner;
  final OffcloudApiException? error;

  AddDownloadState copyWith({
    int? selectedTabIndex,
    String? prefilledUrl,
    bool clearPrefilledUrl = false,
    PickedCloudFile? pickedFile,
    bool clearPickedFile = false,
    bool? isSubmitting,
    bool? isQueueingBatch,
    List<String>? containerLinks,
    Set<String>? selectedContainerLinks,
    CloudCreateResponse? lastCreated,
    bool clearLastCreated = false,
    String? statusBanner,
    bool clearStatusBanner = false,
    OffcloudApiException? error,
    bool clearError = false,
  }) {
    return AddDownloadState(
      selectedTabIndex: selectedTabIndex ?? this.selectedTabIndex,
      prefilledUrl: clearPrefilledUrl
          ? null
          : (prefilledUrl ?? this.prefilledUrl),
      pickedFile: clearPickedFile ? null : (pickedFile ?? this.pickedFile),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isQueueingBatch: isQueueingBatch ?? this.isQueueingBatch,
      containerLinks: containerLinks ?? this.containerLinks,
      selectedContainerLinks:
          selectedContainerLinks ?? this.selectedContainerLinks,
      lastCreated: clearLastCreated ? null : (lastCreated ?? this.lastCreated),
      statusBanner: clearStatusBanner
          ? null
          : (statusBanner ?? this.statusBanner),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AddDownloadNotifier extends Notifier<AddDownloadState> {
  @override
  AddDownloadState build() => const AddDownloadState();

  void setTab(int index) {
    state = state.copyWith(selectedTabIndex: index, clearError: true);
  }

  void prefillUrl(String url) {
    state = state.copyWith(
      selectedTabIndex: 0,
      prefilledUrl: url,
      clearError: true,
      clearStatusBanner: true,
    );
  }

  void clearPrefillFlag() {
    state = state.copyWith(clearPrefilledUrl: true);
  }

  void setPickedFile(PickedCloudFile? file) {
    state = state.copyWith(
      pickedFile: file,
      clearPickedFile: file == null,
      clearError: true,
      clearStatusBanner: true,
    );
  }

  void toggleContainerLink(String link) {
    final next = Set<String>.from(state.selectedContainerLinks);
    if (next.contains(link)) {
      next.remove(link);
    } else {
      next.add(link);
    }
    state = state.copyWith(selectedContainerLinks: next);
  }

  Future<bool> queueUrl(String rawUrl) async {
    final url = rawUrl.trim();
    if (url.isEmpty) {
      state = state.copyWith(
        error: const OffcloudApiException(
          code: OffcloudErrorCode.badRequest,
          message: 'Paste a magnet, torrent, NZB, HTTP, HTTPS, or FTP URL.',
        ),
      );
      return false;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearStatusBanner: true,
      clearLastCreated: true,
      containerLinks: const [],
      selectedContainerLinks: const {},
    );

    try {
      final created = await ref
          .read(offcloudApiClientProvider)
          .addCloudUrl(url);
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        lastCreated: created,
        statusBanner:
            'Queued "${created.fileName.isNotEmpty ? created.fileName : created.requestId}" (${created.requestId}).',
      );
      unawaitedRefreshTransfers();
      return true;
    } on OffcloudApiException catch (e) {
      if (!ref.mounted) return false;
      if (e.isContainerLink && e.links.isNotEmpty) {
        state = state.copyWith(
          isSubmitting: false,
          containerLinks: e.links,
          selectedContainerLinks: e.links.toSet(),
          clearError: true,
        );
      } else {
        state = state.copyWith(isSubmitting: false, error: e);
      }
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        error: const OffcloudApiException(
          code: OffcloudErrorCode.tryAgainLater,
          message: 'Failed to queue download.',
        ),
      );
      return false;
    }
  }

  Future<bool> uploadPickedFile() async {
    final file = state.pickedFile;
    if (file == null) {
      state = state.copyWith(
        error: const OffcloudApiException(
          code: OffcloudErrorCode.badRequest,
          message: 'Choose a .torrent or .nzb file first.',
        ),
      );
      return false;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearStatusBanner: true,
      clearLastCreated: true,
      containerLinks: const [],
      selectedContainerLinks: const {},
    );

    try {
      final created = await ref
          .read(offcloudApiClientProvider)
          .addCloudFile(
            fileName: file.name,
            bytes: file.bytes,
            filePath: file.path,
          );
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        clearPickedFile: true,
        lastCreated: created,
        statusBanner:
            'Uploaded & queued "${created.fileName.isNotEmpty ? created.fileName : file.name}" (${created.requestId}).',
      );
      unawaitedRefreshTransfers();
      return true;
    } on OffcloudApiException catch (e) {
      if (!ref.mounted) return false;
      if (e.isContainerLink && e.links.isNotEmpty) {
        state = state.copyWith(
          isSubmitting: false,
          containerLinks: e.links,
          selectedContainerLinks: e.links.toSet(),
        );
      } else {
        state = state.copyWith(isSubmitting: false, error: e);
      }
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        error: const OffcloudApiException(
          code: OffcloudErrorCode.tryAgainLater,
          message: 'Failed to upload file.',
        ),
      );
      return false;
    }
  }

  Future<int> queueSelectedContainerLinks() async {
    final linksToQueue = state.containerLinks
        .where(state.selectedContainerLinks.contains)
        .toList();
    if (linksToQueue.isEmpty) return 0;

    state = state.copyWith(
      isQueueingBatch: true,
      clearError: true,
      clearStatusBanner: true,
    );

    final api = ref.read(offcloudApiClientProvider);
    var succeeded = 0;
    final failed = <String>[];
    OffcloudApiException? lastError;

    for (final link in linksToQueue) {
      try {
        await api.addCloudUrl(link);
        succeeded++;
      } on OffcloudApiException catch (e) {
        failed.add(link);
        lastError = e;
      } catch (_) {
        failed.add(link);
      }
    }

    if (!ref.mounted) return succeeded;

    final remaining = state.containerLinks
        .where((l) => !linksToQueue.contains(l) || failed.contains(l))
        .toList();
    final remainingSelected = state.selectedContainerLinks
        .where(remaining.contains)
        .toSet();

    state = state.copyWith(
      isQueueingBatch: false,
      containerLinks: remaining,
      selectedContainerLinks: remainingSelected,
      statusBanner: succeeded > 0
          ? 'Queued $succeeded of ${linksToQueue.length} extracted link${linksToQueue.length == 1 ? '' : 's'}.'
          : null,
      error: failed.isNotEmpty
          ? (lastError ??
                OffcloudApiException(
                  code: OffcloudErrorCode.internalError,
                  message: '${failed.length} link(s) could not be queued.',
                ))
          : null,
      clearError: failed.isEmpty,
    );

    if (succeeded > 0) {
      unawaitedRefreshTransfers();
    }
    return succeeded;
  }

  void unawaitedRefreshTransfers() {
    Future.microtask(
      () => ref.read(transfersProvider.notifier).loadTransfers(silent: true),
    );
  }
}

final addDownloadProvider =
    NotifierProvider<AddDownloadNotifier, AddDownloadState>(
      AddDownloadNotifier.new,
    );
