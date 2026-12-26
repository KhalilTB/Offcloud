import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offcloud_client/data/models/cloud_models.dart';
import 'package:offcloud_client/data/models/offcloud_error.dart';
import 'package:offcloud_client/data/providers/core_providers.dart';
import 'package:offcloud_client/features/auth/providers/auth_provider.dart';

enum TransferFilter {
  all,
  active,
  ready,
  failed,
}

class TransfersState {
  const TransfersState({
    this.transfers = const [],
    this.isLoading = false,
    this.isRefreshing = false,
    this.isRemoving = false,
    this.filter = TransferFilter.all,
    this.selectedIds = const {},
    this.knownSingleFileIds = const {},
    this.error,
  });

  final List<CloudTransfer> transfers;
  final bool isLoading;
  final bool isRefreshing;
  final bool isRemoving;
  final TransferFilter filter;
  final Set<String> selectedIds;
  final Set<String> knownSingleFileIds;
  final OffcloudApiException? error;

  int get allCount => transfers.length;
  int get activeCount => transfers.where((t) => t.isActive).length;
  int get readyCount => transfers.where((t) => t.isDownloaded).length;
  int get failedCount => transfers.where((t) => t.isError).length;
  bool get hasActiveTransfers => activeCount > 0;

  List<CloudTransfer> get filteredTransfers => switch (filter) {
    TransferFilter.all => transfers,
    TransferFilter.active => transfers.where((t) => t.isActive).toList(),
    TransferFilter.ready => transfers.where((t) => t.isDownloaded).toList(),
    TransferFilter.failed => transfers.where((t) => t.isError).toList(),
  };

  TransfersState copyWith({
    List<CloudTransfer>? transfers,
    bool? isLoading,
    bool? isRefreshing,
    bool? isRemoving,
    TransferFilter? filter,
    Set<String>? selectedIds,
    Set<String>? knownSingleFileIds,
    OffcloudApiException? error,
    bool clearError = false,
  }) {
    return TransfersState(
      transfers: transfers ?? this.transfers,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isRemoving: isRemoving ?? this.isRemoving,
      filter: filter ?? this.filter,
      selectedIds: selectedIds ?? this.selectedIds,
      knownSingleFileIds: knownSingleFileIds ?? this.knownSingleFileIds,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class TransfersNotifier extends Notifier<TransfersState> {
  Timer? _autoRefreshTimer;

  @override
  TransfersState build() {
    ref.onDispose(() {
      _autoRefreshTimer?.cancel();
      _autoRefreshTimer = null;
    });

    final auth = ref.watch(authProvider);
    if (auth.isAuthenticated) {
      Future.microtask(loadTransfers);
      return const TransfersState(isLoading: true);
    }
    return const TransfersState();
  }

  void _syncAutoRefresh() {
    if (state.hasActiveTransfers) {
      _autoRefreshTimer ??= Timer.periodic(
        const Duration(seconds: 8),
        (_) => loadTransfers(silent: true),
      );
    } else {
      _autoRefreshTimer?.cancel();
      _autoRefreshTimer = null;
    }
  }

  Future<void> loadTransfers({bool silent = false}) async {
    if (!ref.read(authProvider).isAuthenticated) return;

    if (!silent) {
      state = state.copyWith(
        isLoading: state.transfers.isEmpty,
        isRefreshing: state.transfers.isNotEmpty,
        clearError: true,
      );
    }

    try {
      final list = await ref.read(offcloudApiClientProvider).getCloudHistory();
      if (!ref.mounted) return;
      final existingIds = list.map((t) => t.requestId).toSet();
      final prunedSelection = state.selectedIds
          .where(existingIds.contains)
          .toSet();
      state = state.copyWith(
        transfers: list,
        selectedIds: prunedSelection,
        isLoading: false,
        isRefreshing: false,
        clearError: true,
      );
      _syncAutoRefresh();
    } on OffcloudApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        error: e,
      );
      if (e.isUnauthorized) {
        await ref.read(authProvider.notifier).disconnect();
      }
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        error: const OffcloudApiException(
          code: OffcloudErrorCode.tryAgainLater,
          message: 'Failed to load transfers.',
        ),
      );
    }
  }

  Future<void> refreshSingleStatus(String requestId) async {
    try {
      final updated = await ref
          .read(offcloudApiClientProvider)
          .getCloudStatus(requestId);
      if (!ref.mounted) return;
      final updatedList = [
        for (final item in state.transfers)
          if (item.requestId == requestId) updated else item,
      ];
      state = state.copyWith(transfers: updatedList);
      _syncAutoRefresh();
    } catch (_) {
      // Ignore individual refresh errors; pull-to-refresh covers full reload.
    }
  }

  void setFilter(TransferFilter filter) {
    state = state.copyWith(filter: filter);
  }

  void toggleSelection(String requestId) {
    final next = Set<String>.from(state.selectedIds);
    if (next.contains(requestId)) {
      next.remove(requestId);
    } else {
      next.add(requestId);
    }
    state = state.copyWith(selectedIds: next);
  }

  void clearSelection() {
    state = state.copyWith(selectedIds: const {});
  }

  void markSingleFile(String requestId) {
    if (state.knownSingleFileIds.contains(requestId)) return;
    state = state.copyWith(
      knownSingleFileIds: {...state.knownSingleFileIds, requestId},
    );
  }

  Future<bool> removeTransfers(List<String> requestIds) async {
    if (requestIds.isEmpty) return true;
    state = state.copyWith(isRemoving: true, clearError: true);
    try {
      await ref
          .read(offcloudApiClientProvider)
          .removeCloudTransfers(requestIds);
      if (!ref.mounted) return false;
      final removedSet = requestIds.toSet();
      final remaining = state.transfers
          .where((t) => !removedSet.contains(t.requestId))
          .toList();
      final nextSelection = state.selectedIds.difference(removedSet);
      state = state.copyWith(
        transfers: remaining,
        selectedIds: nextSelection,
        isRemoving: false,
      );
      _syncAutoRefresh();
      return true;
    } on OffcloudApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(isRemoving: false, error: e);
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isRemoving: false,
        error: const OffcloudApiException(
          code: OffcloudErrorCode.internalError,
          message: 'Failed to remove selected transfers.',
        ),
      );
      return false;
    }
  }

  Future<bool> removeSelected() =>
      removeTransfers(state.selectedIds.toList());
}

final transfersProvider = NotifierProvider<TransfersNotifier, TransfersState>(
  TransfersNotifier.new,
);
