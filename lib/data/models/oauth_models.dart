/// Response from `POST /oauth/device/code` (RFC 8628).
class DeviceCodeResponse {
  const DeviceCodeResponse({
    required this.deviceCode,
    required this.userCode,
    required this.verificationUri,
    required this.verificationUriComplete,
    required this.expiresIn,
    required this.interval,
  });

  final String deviceCode;
  final String userCode;
  final String verificationUri;
  final String verificationUriComplete;
  final int expiresIn;
  final int interval;

  factory DeviceCodeResponse.fromJson(Map<String, dynamic> json) {
    final verificationUri =
        (json['verification_uri'] as String?) ?? 'https://offcloud.com/activate';
    final userCode = (json['user_code'] as String?) ?? '';
    return DeviceCodeResponse(
      deviceCode: (json['device_code'] as String?) ?? '',
      userCode: userCode,
      verificationUri: verificationUri,
      verificationUriComplete:
          (json['verification_uri_complete'] as String?) ??
          '$verificationUri?code=$userCode',
      expiresIn: (json['expires_in'] as num?)?.toInt() ?? 600,
      interval: (json['interval'] as num?)?.toInt() ?? 5,
    );
  }
}

/// Success response from `POST /oauth/token`.
class OAuthTokenResponse {
  const OAuthTokenResponse({
    required this.accessToken,
    required this.tokenType,
    required this.expiresIn,
  });

  final String accessToken;
  final String tokenType;
  final int expiresIn;

  factory OAuthTokenResponse.fromJson(Map<String, dynamic> json) {
    return OAuthTokenResponse(
      accessToken: (json['access_token'] as String?) ?? '',
      tokenType: (json['token_type'] as String?) ?? 'Bearer',
      expiresIn: (json['expires_in'] as num?)?.toInt() ?? 2592000,
    );
  }
}

/// Typed outcome of polling `POST /oauth/token`.
sealed class OAuthPollResult {
  const OAuthPollResult();
}

final class OAuthPollAuthorized extends OAuthPollResult {
  const OAuthPollAuthorized(this.token);
  final OAuthTokenResponse token;
}

final class OAuthPollPending extends OAuthPollResult {
  const OAuthPollPending();
}

final class OAuthPollSlowDown extends OAuthPollResult {
  const OAuthPollSlowDown();
}

final class OAuthPollExpired extends OAuthPollResult {
  const OAuthPollExpired();
}

final class OAuthPollDenied extends OAuthPollResult {
  const OAuthPollDenied([this.description]);
  final String? description;
}

final class OAuthPollError extends OAuthPollResult {
  const OAuthPollError(this.message);
  final String message;
}
