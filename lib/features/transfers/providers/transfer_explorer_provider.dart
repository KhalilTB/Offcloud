import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offcloud_client/data/models/cloud_models.dart';
import 'package:offcloud_client/data/models/offcloud_error.dart';
import 'package:offcloud_client/data/providers/core_providers.dart';
import 'package:offcloud_client/features/transfers/providers/transfers_provider.dart';

class TransferExplorerState {
  const TransferExplorerState({
    this.transfer,
    this.exploreResult,
    this.isLoading = true,
    this.isRemoving = false,
    this.error,
  });

  final CloudTransfer? transfer;
  final ExploreResult? exploreResult;
  final bool isLoading;
  final bool isRemoving;
  final OffcloudApiException? error;

  TransferExplorerState copyWith({
    CloudTransfer? transfer,
    ExploreResult? exploreResult,
    bool? isLoading,
    bool? isRemoving,
    OffcloudApiException? error,
    bool clearError = false,
  }) {
    return TransferExplorerState(
      transfer: transfer ?? this.transfer,
      exploreResult: exploreResult ?? this.exploreResult,
      isLoading: isLoading ?? this.isLoading,
      isRemoving: isRemoving ?? this.isRemoving,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class TransferExplorerNotifier extends Notifier<TransferExplorerState> {
  TransferExplorerNotifier(this.requestId);

  final String requestId;

  @override
  TransferExplorerState build() {
    final existing = ref
        .read(transfersProvider)
        .transfers
        .where((t) => t.requestId == requestId)
        .firstOrNull;
    Future.microtask(load);
    return TransferExplorerState(transfer: existing, isLoading: true);
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final api = ref.read(offcloudApiClientProvider);

    try {
      final statusTransfer = await api.getCloudStatus(requestId);
      if (!ref.mounted) return;
      state = state.copyWith(transfer: statusTransfer);

      if (statusTransfer.isDownloaded) {
        final result = await api.exploreCloudTransfer(requestId);
        if (!ref.mounted) return;
        if (result is SingleFileExploreResult) {
          ref.read(transfersProvider.notifier).markSingleFile(requestId);
        }
        state = state.copyWith(
          exploreResult: result,
          isLoading: false,
          clearError: true,
        );
      } else {
        state = state.copyWith(isLoading: false, clearError: true);
      }
    } on OffcloudApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, error: e);
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        error: const OffcloudApiException(
          code: OffcloudErrorCode.tryAgainLater,
          message: 'Failed to load transfer files.',
        ),
      );
    }
  }

  Future<bool> removeTransfer() async {
    state = state.copyWith(isRemoving: true, clearError: true);
    final ok = await ref
        .read(transfersProvider.notifier)
        .removeTransfers([requestId]);
    if (!ref.mounted) return ok;
    state = state.copyWith(isRemoving: false);
    return ok;
  }
}

final transferExplorerProvider = NotifierProvider.autoDispose
    .family<TransferExplorerNotifier, TransferExplorerState, String>(
      TransferExplorerNotifier.new,
    );
