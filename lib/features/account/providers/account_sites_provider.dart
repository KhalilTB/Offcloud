import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offcloud_client/data/models/account_models.dart';
import 'package:offcloud_client/data/models/offcloud_error.dart';
import 'package:offcloud_client/data/providers/core_providers.dart';
import 'package:offcloud_client/features/auth/providers/auth_provider.dart';

class AccountSitesState {
  const AccountSitesState({
    this.account,
    this.sites = const [],
    this.searchQuery = '',
    this.isLoading = false,
    this.error,
  });

  final AccountInfo? account;
  final List<SupportedSite> sites;
  final String searchQuery;
  final bool isLoading;
  final OffcloudApiException? error;

  int get upCount => sites.where((s) => s.isUp).length;
  int get downCount => sites.where((s) => !s.isUp).length;

  List<SupportedSite> get filteredSites =>
      sites.where((s) => s.matchesQuery(searchQuery)).toList();

  AccountSitesState copyWith({
    AccountInfo? account,
    List<SupportedSite>? sites,
    String? searchQuery,
    bool? isLoading,
    OffcloudApiException? error,
    bool clearError = false,
  }) {
    return AccountSitesState(
      account: account ?? this.account,
      sites: sites ?? this.sites,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AccountSitesNotifier extends Notifier<AccountSitesState> {
  @override
  AccountSitesState build() {
    final auth = ref.watch(authProvider);
    if (auth.isAuthenticated) {
      Future.microtask(load);
      return AccountSitesState(account: auth.account, isLoading: true);
    }
    return const AccountSitesState();
  }

  Future<void> load() async {
    if (!ref.read(authProvider).isAuthenticated) return;
    state = state.copyWith(isLoading: true, clearError: true);

    final api = ref.read(offcloudApiClientProvider);
    try {
      final results = await Future.wait<dynamic>([
        api.getAccountInfo(),
        api.getSupportedSites(),
      ]);
      if (!ref.mounted) return;
      state = state.copyWith(
        account: results[0] as AccountInfo,
        sites: results[1] as List<SupportedSite>,
        isLoading: false,
        clearError: true,
      );
    } on OffcloudApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, error: e);
      if (e.isUnauthorized) {
        await ref.read(authProvider.notifier).disconnect();
      }
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        error: const OffcloudApiException(
          code: OffcloudErrorCode.tryAgainLater,
          message: 'Failed to load account and supported sites.',
        ),
      );
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }
}

final accountSitesProvider =
    NotifierProvider<AccountSitesNotifier, AccountSitesState>(
      AccountSitesNotifier.new,
    );
