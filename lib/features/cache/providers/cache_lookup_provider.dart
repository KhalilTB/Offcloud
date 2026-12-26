import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offcloud_client/data/models/cache_models.dart';
import 'package:offcloud_client/data/models/offcloud_error.dart';
import 'package:offcloud_client/data/providers/core_providers.dart';

class CacheLookupState {
  const CacheLookupState({
    this.includeFiles = true,
    this.isChecking = false,
    this.results = const [],
    this.loadingDownloadUrls = const {},
    this.downloadLinksByUrl = const {},
    this.downloadErrorByUrl = const {},
    this.error,
  });

  final bool includeFiles;
  final bool isChecking;
  final List<CacheInfoItem> results;
  final Set<String> loadingDownloadUrls;
  final Map<String, List<CacheDownloadFile>> downloadLinksByUrl;
  final Map<String, String> downloadErrorByUrl;
  final OffcloudApiException? error;

  CacheLookupState copyWith({
    bool? includeFiles,
    bool? isChecking,
    List<CacheInfoItem>? results,
    Set<String>? loadingDownloadUrls,
    Map<String, List<CacheDownloadFile>>? downloadLinksByUrl,
    Map<String, String>? downloadErrorByUrl,
    OffcloudApiException? error,
    bool clearError = false,
  }) {
    return CacheLookupState(
      includeFiles: includeFiles ?? this.includeFiles,
      isChecking: isChecking ?? this.isChecking,
      results: results ?? this.results,
      loadingDownloadUrls: loadingDownloadUrls ?? this.loadingDownloadUrls,
      downloadLinksByUrl: downloadLinksByUrl ?? this.downloadLinksByUrl,
      downloadErrorByUrl: downloadErrorByUrl ?? this.downloadErrorByUrl,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class CacheLookupNotifier extends Notifier<CacheLookupState> {
  @override
  CacheLookupState build() => const CacheLookupState();

  void toggleIncludeFiles() {
    state = state.copyWith(includeFiles: !state.includeFiles);
  }

  Future<void> checkCache(String rawInput) async {
    final urls = rawInput
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    if (urls.isEmpty) {
      state = state.copyWith(
        error: const OffcloudApiException(
          code: OffcloudErrorCode.badRequest,
          message: 'Enter at least one magnet link to check.',
        ),
      );
      return;
    }

    state = state.copyWith(
      isChecking: true,
      clearError: true,
      downloadLinksByUrl: const {},
      downloadErrorByUrl: const {},
    );

    try {
      final results = await ref
          .read(offcloudApiClientProvider)
          .checkCacheInfo(urls, includeFiles: state.includeFiles);
      if (!ref.mounted) return;
      state = state.copyWith(
        isChecking: false,
        results: results,
        clearError: true,
      );
    } on OffcloudApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isChecking: false, error: e);
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isChecking: false,
        error: const OffcloudApiException(
          code: OffcloudErrorCode.tryAgainLater,
          message: 'Failed to check cache status.',
        ),
      );
    }
  }

  Future<void> fetchDownloadLinks(String magnetUrl) async {
    if (state.loadingDownloadUrls.contains(magnetUrl)) return;

    final nextLoading = {...state.loadingDownloadUrls, magnetUrl};
    final nextErrors = Map<String, String>.from(state.downloadErrorByUrl)
      ..remove(magnetUrl);
    state = state.copyWith(
      loadingDownloadUrls: nextLoading,
      downloadErrorByUrl: nextErrors,
    );

    try {
      final files = await ref
          .read(offcloudApiClientProvider)
          .getCacheDownloadLinks(magnetUrl);
      if (!ref.mounted) return;

      final doneLoading = Set<String>.from(state.loadingDownloadUrls)
        ..remove(magnetUrl);
      final updatedMap = Map<String, List<CacheDownloadFile>>.from(
        state.downloadLinksByUrl,
      )..[magnetUrl] = files;

      state = state.copyWith(
        loadingDownloadUrls: doneLoading,
        downloadLinksByUrl: updatedMap,
      );
    } on OffcloudApiException catch (e) {
      if (!ref.mounted) return;
      final doneLoading = Set<String>.from(state.loadingDownloadUrls)
        ..remove(magnetUrl);
      final updatedErrors = Map<String, String>.from(state.downloadErrorByUrl)
        ..[magnetUrl] = e.displayMessage;
      state = state.copyWith(
        loadingDownloadUrls: doneLoading,
        downloadErrorByUrl: updatedErrors,
      );
    } catch (_) {
      if (!ref.mounted) return;
      final doneLoading = Set<String>.from(state.loadingDownloadUrls)
        ..remove(magnetUrl);
      final updatedErrors = Map<String, String>.from(state.downloadErrorByUrl)
        ..[magnetUrl] = 'Failed to fetch direct download links.';
      state = state.copyWith(
        loadingDownloadUrls: doneLoading,
        downloadErrorByUrl: updatedErrors,
      );
    }
  }
}

final cacheLookupProvider =
    NotifierProvider<CacheLookupNotifier, CacheLookupState>(
      CacheLookupNotifier.new,
    );
