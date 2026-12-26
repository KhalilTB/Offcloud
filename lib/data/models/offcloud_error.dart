/// Structured error codes returned in the `code` field of Offcloud API error responses.
enum OffcloudErrorCode {
  invalidLink('invalid_link'),
  fileNotFound('file_not_found'),
  containerLink('container_link'),
  unauthorized('unauthorized'),
  notPremium('not_premium'),
  fairUseLimitReached('fair_use_limit_reached'),
  tooManyDownloads('too_many_downloads'),
  accountBlocked('account_blocked'),
  storageFull('storage_full'),
  tryAgainLater('try_again_later'),
  notReady('not_ready'),
  internalError('internal_error'),
  badRequest('bad_request'),
  notFound('not_found'),
  singleFile('single_file');

  const OffcloudErrorCode(this.apiValue);
  final String apiValue;

  /// Parses an API `code` string; unknown codes default to [internalError]
  /// per the Offcloud API documentation.
  static OffcloudErrorCode fromApi(String? raw, {int? statusCode, String? errorText}) {
    if (raw != null && raw.isNotEmpty) {
      for (final value in values) {
        if (value.apiValue == raw) return value;
      }
      return OffcloudErrorCode.internalError;
    }

    // Fallback inference for legacy responses that only include status/error text.
    final normalized = errorText?.trim().toLowerCase() ?? '';
    if (statusCode == 401 || normalized == 'noauth') {
      return OffcloudErrorCode.unauthorized;
    }
    if (statusCode == 403) return OffcloudErrorCode.notPremium;
    if (statusCode == 404) return OffcloudErrorCode.notFound;
    if (statusCode == 429) return OffcloudErrorCode.fairUseLimitReached;
    if (normalized == 'bad archive') return OffcloudErrorCode.singleFile;
    if (statusCode == 400) return OffcloudErrorCode.badRequest;
    return OffcloudErrorCode.internalError;
  }

  String get userMessage => switch (this) {
    OffcloudErrorCode.invalidLink =>
      'The link or file could not be added. Check that it is valid and supported.',
    OffcloudErrorCode.fileNotFound =>
      'The file behind this link no longer exists.',
    OffcloudErrorCode.containerLink =>
      'This link is a folder or container. Queue individual links below.',
    OffcloudErrorCode.unauthorized =>
      'Invalid or expired API key. Please reconnect your account.',
    OffcloudErrorCode.notPremium =>
      'An active Offcloud premium subscription is required.',
    OffcloudErrorCode.fairUseLimitReached =>
      'Monthly fair use limit reached.',
    OffcloudErrorCode.tooManyDownloads =>
      'Too many active or failed downloads. Remove some transfers and retry.',
    OffcloudErrorCode.accountBlocked =>
      'Your Offcloud account is currently blocked.',
    OffcloudErrorCode.storageFull =>
      'Cloud storage is full. Remove old transfers to free space.',
    OffcloudErrorCode.tryAgainLater =>
      'Service or host is temporarily unavailable. Try again shortly.',
    OffcloudErrorCode.notReady =>
      'Transfer is still downloading and not ready to explore yet.',
    OffcloudErrorCode.badRequest =>
      'Invalid request or duplicate submission.',
    OffcloudErrorCode.notFound =>
      'Transfer not found.',
    OffcloudErrorCode.singleFile =>
      'This transfer is a single file and does not require folder exploration.',
    OffcloudErrorCode.internalError =>
      'An unexpected server error occurred. Please try again.',
  };
}

/// Stable async failure codes returned in `errorCode` for failed cloud transfers.
enum DownloadFailureCode {
  dead(
    'dead',
    'No sources or seeders available before completion.',
    true,
  ),
  damaged(
    'damaged',
    'Content is corrupt, empty, too large, or contains unwanted file types.',
    true,
  ),
  passwordProtected(
    'password_protected',
    'Content is encrypted or password-protected.',
    true,
  ),
  linkUnavailable(
    'link_unavailable',
    'File could not be fetched from the source link or host is temporarily down.',
    true,
  ),
  serverError(
    'server_error',
    'Server-side storage failure. Submitting the transfer again may succeed.',
    false,
  ),
  unknown(
    'unknown',
    'Transfer failed for an unspecified reason.',
    false,
  );

  const DownloadFailureCode(
    this.apiValue,
    this.defaultDescription,
    this.isLikelyUnusable,
  );

  final String apiValue;
  final String defaultDescription;
  final bool isLikelyUnusable;

  static DownloadFailureCode? fromApi(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final value in values) {
      if (value.apiValue == raw) return value;
    }
    return DownloadFailureCode.unknown;
  }
}

/// Exception thrown by [OffcloudApiClient] for structured HTTP/API errors.
class OffcloudApiException implements Exception {
  const OffcloudApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.rawCode,
    this.links = const [],
  });

  final int? statusCode;
  final OffcloudErrorCode code;
  final String? rawCode;
  final String message;

  /// Extracted individual links when [code] is [OffcloudErrorCode.containerLink].
  final List<String> links;

  bool get isUnauthorized => code == OffcloudErrorCode.unauthorized;
  bool get isContainerLink =>
      code == OffcloudErrorCode.containerLink || links.isNotEmpty;
  bool get isSingleFile => code == OffcloudErrorCode.singleFile;

  String get displayMessage =>
      message.trim().isNotEmpty ? message : code.userMessage;

  @override
  String toString() =>
      'OffcloudApiException(statusCode: $statusCode, code: ${code.apiValue}, message: $message)';
}
