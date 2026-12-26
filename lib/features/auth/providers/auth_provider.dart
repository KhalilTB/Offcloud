import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offcloud_client/data/models/account_models.dart';
import 'package:offcloud_client/data/models/offcloud_error.dart';
import 'package:offcloud_client/data/providers/core_providers.dart';

enum AuthStatus {
  initializing,
  authenticated,
  unauthenticated,
}

class AuthState {
  const AuthState({
    required this.status,
    this.apiKey,
    this.account,
    this.isVerifying = false,
    this.errorMessage,
  });

  const AuthState.initializing() : this(status: AuthStatus.initializing);

  final AuthStatus status;
  final String? apiKey;
  final AccountInfo? account;
  final bool isVerifying;
  final String? errorMessage;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated &&
      apiKey != null &&
      apiKey!.isNotEmpty;

  AuthState copyWith({
    AuthStatus? status,
    String? apiKey,
    bool clearApiKey = false,
    AccountInfo? account,
    bool clearAccount = false,
    bool? isVerifying,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      apiKey: clearApiKey ? null : (apiKey ?? this.apiKey),
      account: clearAccount ? null : (account ?? this.account),
      isVerifying: isVerifying ?? this.isVerifying,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(restoreSession);
    return const AuthState.initializing();
  }

  Future<void> restoreSession() async {
    final storage = ref.read(authStorageProvider);
    final savedKey = (await storage.readApiKey())?.trim();
    if (!ref.mounted) return;

    if (savedKey == null || savedKey.isEmpty) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }

    // Optimistically authenticate so the app opens immediately, then validate
    // against /api/account/info to catch revoked keys.
    state = AuthState(status: AuthStatus.authenticated, apiKey: savedKey);

    try {
      final account = await ref
          .read(offcloudApiClientProvider)
          .getAccountInfo(overrideApiKey: savedKey);
      if (!ref.mounted) return;
      state = state.copyWith(account: account, clearError: true);
    } on OffcloudApiException catch (e) {
      if (!ref.mounted) return;
      if (e.isUnauthorized) {
        await storage.deleteApiKey();
        if (!ref.mounted) return;
        state = AuthState(
          status: AuthStatus.unauthenticated,
          errorMessage: e.displayMessage,
        );
      }
    } catch (_) {
      // Keep stored session on transient offline startup.
    }
  }

  Future<bool> signInWithApiKey(String rawKey) async {
    final key = rawKey.trim();
    if (key.isEmpty) {
      state = state.copyWith(errorMessage: 'Enter your Offcloud API key.');
      return false;
    }

    state = state.copyWith(isVerifying: true, clearError: true);
    try {
      final account = await ref
          .read(offcloudApiClientProvider)
          .getAccountInfo(overrideApiKey: key);
      await ref.read(authStorageProvider).writeApiKey(key);
      if (!ref.mounted) return false;
      state = AuthState(
        status: AuthStatus.authenticated,
        apiKey: key,
        account: account,
      );
      return true;
    } on OffcloudApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isVerifying: false,
        errorMessage: e.displayMessage,
      );
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isVerifying: false,
        errorMessage: 'Unable to verify API key. Check your connection.',
      );
      return false;
    }
  }

  Future<void> signInWithDeviceToken(String accessToken) async {
    final key = accessToken.trim();
    if (key.isEmpty) return;

    await ref.read(authStorageProvider).writeApiKey(key);
    if (!ref.mounted) return;

    AccountInfo? account;
    try {
      account = await ref
          .read(offcloudApiClientProvider)
          .getAccountInfo(overrideApiKey: key);
    } catch (_) {
      // Proceed even if account profile fetch needs a retry later.
    }

    if (!ref.mounted) return;
    state = AuthState(
      status: AuthStatus.authenticated,
      apiKey: key,
      account: account,
    );
  }

  Future<void> disconnect() async {
    await ref.read(authStorageProvider).deleteApiKey();
    if (!ref.mounted) return;
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
