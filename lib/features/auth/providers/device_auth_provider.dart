import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offcloud_client/data/models/oauth_models.dart';
import 'package:offcloud_client/data/models/offcloud_error.dart';
import 'package:offcloud_client/data/providers/core_providers.dart';
import 'package:offcloud_client/features/auth/providers/auth_provider.dart';

enum DeviceAuthStatus {
  idle,
  loading,
  polling,
  authorized,
  expired,
  denied,
  error,
}

class DeviceAuthState {
  const DeviceAuthState({
    this.status = DeviceAuthStatus.idle,
    this.codeResponse,
    this.remainingSeconds = 0,
    this.pollIntervalSeconds = 5,
    this.errorMessage,
  });

  final DeviceAuthStatus status;
  final DeviceCodeResponse? codeResponse;
  final int remainingSeconds;
  final int pollIntervalSeconds;
  final String? errorMessage;

  DeviceAuthState copyWith({
    DeviceAuthStatus? status,
    DeviceCodeResponse? codeResponse,
    int? remainingSeconds,
    int? pollIntervalSeconds,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DeviceAuthState(
      status: status ?? this.status,
      codeResponse: codeResponse ?? this.codeResponse,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      pollIntervalSeconds: pollIntervalSeconds ?? this.pollIntervalSeconds,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class DeviceAuthNotifier extends Notifier<DeviceAuthState> {
  Timer? _countdownTimer;
  Timer? _pollTimer;
  bool _isPollingRequestInFlight = false;

  @override
  DeviceAuthState build() {
    ref.onDispose(_cancelTimers);
    return const DeviceAuthState();
  }

  void _cancelTimers() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _pollTimer?.cancel();
    _pollTimer = null;
    _isPollingRequestInFlight = false;
  }

  Future<void> startFlow() async {
    _cancelTimers();
    state = const DeviceAuthState(status: DeviceAuthStatus.loading);

    try {
      final response = await ref
          .read(offcloudApiClientProvider)
          .requestDeviceCode();
      if (!ref.mounted) return;

      final interval = response.interval > 0 ? response.interval : 5;
      state = DeviceAuthState(
        status: DeviceAuthStatus.polling,
        codeResponse: response,
        remainingSeconds: response.expiresIn,
        pollIntervalSeconds: interval,
      );

      _startCountdown();
      _scheduleNextPoll(interval);
    } on OffcloudApiException catch (e) {
      if (!ref.mounted) return;
      state = DeviceAuthState(
        status: DeviceAuthStatus.error,
        errorMessage: e.displayMessage,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = const DeviceAuthState(
        status: DeviceAuthStatus.error,
        errorMessage: 'Failed to request device code. Check your connection.',
      );
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!ref.mounted) {
        _cancelTimers();
        return;
      }
      if (state.status != DeviceAuthStatus.polling) {
        _countdownTimer?.cancel();
        return;
      }
      final next = state.remainingSeconds - 1;
      if (next <= 0) {
        _cancelTimers();
        state = state.copyWith(
          status: DeviceAuthStatus.expired,
          remainingSeconds: 0,
        );
      } else {
        state = state.copyWith(remainingSeconds: next);
      }
    });
  }

  void _scheduleNextPoll(int delaySeconds) {
    _pollTimer?.cancel();
    _pollTimer = Timer(Duration(seconds: delaySeconds), _pollOnce);
  }

  Future<void> _pollOnce() async {
    if (!ref.mounted || state.status != DeviceAuthStatus.polling) return;
    final deviceCode = state.codeResponse?.deviceCode;
    if (deviceCode == null || deviceCode.isEmpty) return;
    if (_isPollingRequestInFlight) return;

    _isPollingRequestInFlight = true;
    final result = await ref
        .read(offcloudApiClientProvider)
        .pollDeviceToken(deviceCode);
    _isPollingRequestInFlight = false;

    if (!ref.mounted || state.status != DeviceAuthStatus.polling) return;

    switch (result) {
      case OAuthPollAuthorized(:final token):
        _cancelTimers();
        state = state.copyWith(status: DeviceAuthStatus.authorized);
        await ref
            .read(authProvider.notifier)
            .signInWithDeviceToken(token.accessToken);

      case OAuthPollPending():
        _scheduleNextPoll(state.pollIntervalSeconds);

      case OAuthPollSlowDown():
        final nextInterval = state.pollIntervalSeconds + 5;
        state = state.copyWith(pollIntervalSeconds: nextInterval);
        _scheduleNextPoll(nextInterval);

      case OAuthPollExpired():
        _cancelTimers();
        state = state.copyWith(
          status: DeviceAuthStatus.expired,
          remainingSeconds: 0,
        );

      case OAuthPollDenied(:final description):
        _cancelTimers();
        state = state.copyWith(
          status: DeviceAuthStatus.denied,
          errorMessage:
              description ?? 'Authorization was denied. Generate a new code to try again.',
        );

      case OAuthPollError(:final message):
        // Keep polling on transient network hiccups while code is still valid.
        if (state.remainingSeconds > state.pollIntervalSeconds) {
          state = state.copyWith(errorMessage: message);
          _scheduleNextPoll(state.pollIntervalSeconds);
        } else {
          _cancelTimers();
          state = state.copyWith(
            status: DeviceAuthStatus.error,
            errorMessage: message,
          );
        }
    }
  }

  void stopFlow() {
    _cancelTimers();
  }
}

final deviceAuthProvider =
    NotifierProvider.autoDispose<DeviceAuthNotifier, DeviceAuthState>(
      DeviceAuthNotifier.new,
    );
