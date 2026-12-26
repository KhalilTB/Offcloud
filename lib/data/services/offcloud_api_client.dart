import 'package:dio/dio.dart';
import 'package:offcloud_client/data/models/account_models.dart';
import 'package:offcloud_client/data/models/cache_models.dart';
import 'package:offcloud_client/data/models/cloud_models.dart';
import 'package:offcloud_client/data/models/oauth_models.dart';
import 'package:offcloud_client/data/models/offcloud_error.dart';

/// REST client for the Offcloud API (`https://offcloud.com/api`) and
/// OAuth 2.0 Device Authorization Grant endpoints (`https://offcloud.com/oauth`).
class OffcloudApiClient {
  OffcloudApiClient({
    required this.apiKeyGetter,
    Dio? dio,
    this.hostBaseUrl = defaultHostBaseUrl,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 20),
               receiveTimeout: const Duration(seconds: 30),
               sendTimeout: const Duration(seconds: 30),
               headers: const {'Accept': 'application/json'},
             ),
           );

  static const String defaultHostBaseUrl = 'https://offcloud.com';
  static const String deviceGrantType =
      'urn:ietf:params:oauth:grant-type:device_code';

  final String hostBaseUrl;
  final String? Function() apiKeyGetter;
  final Dio _dio;

  String get apiBaseUrl => '$hostBaseUrl/api';

  Options _authOptions({
    String? overrideApiKey,
    String? contentType = Headers.jsonContentType,
  }) {
    final key = (overrideApiKey ?? apiKeyGetter())?.trim();
    final headers = <String, dynamic>{
      'Accept': 'application/json',
      if (key != null && key.isNotEmpty) 'Authorization': 'Bearer $key',
    };
    return Options(
      headers: headers,
      contentType: contentType,
      // Let us inspect HTTP 4xx/5xx JSON payloads consistently.
      validateStatus: (status) => status != null && status < 600,
    );
  }

  // ---------------------------------------------------------------------------
  // OAuth 2.0 Device Authorization Flow (RFC 8628)
  // ---------------------------------------------------------------------------

  /// `POST /oauth/device/code`
  Future<DeviceCodeResponse> requestDeviceCode() async {
    try {
      final response = await _dio.post<dynamic>(
        '$hostBaseUrl/oauth/device/code',
        data: const <String, dynamic>{},
        options: Options(
          contentType: Headers.jsonContentType,
          headers: const {'Accept': 'application/json'},
          validateStatus: (status) => status != null && status < 600,
        ),
      );
      final map = _requireMapResponse(response);
      if (_isSuccess(response.statusCode)) {
        return DeviceCodeResponse.fromJson(map);
      }
      throw _parseApiException(response.statusCode, map);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  /// `POST /oauth/token`
  Future<OAuthPollResult> pollDeviceToken(String deviceCode) async {
    try {
      final response = await _dio.post<dynamic>(
        '$hostBaseUrl/oauth/token',
        data: <String, dynamic>{
          'grant_type': deviceGrantType,
          'device_code': deviceCode,
        },
        options: Options(
          contentType: Headers.jsonContentType,
          headers: const {'Accept': 'application/json'},
          validateStatus: (status) => status != null && status < 600,
        ),
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        if (_isSuccess(response.statusCode) &&
            data['access_token'] is String &&
            (data['access_token'] as String).isNotEmpty) {
          return OAuthPollAuthorized(OAuthTokenResponse.fromJson(data));
        }

        final error = (data['error'] as String?)?.toLowerCase();
        final description = data['error_description'] as String?;
        return switch (error) {
          'authorization_pending' => const OAuthPollPending(),
          'slow_down' => const OAuthPollSlowDown(),
          'expired_token' => const OAuthPollExpired(),
          'access_denied' => OAuthPollDenied(description),
          _ => OAuthPollError(
            description ?? error ?? 'Authorization polling failed.',
          ),
        };
      }

      return OAuthPollError(
        'Unexpected response (${response.statusCode ?? 'unknown'}) while polling.',
      );
    } on DioException catch (e) {
      return OAuthPollError(_networkMessage(e));
    }
  }

  // ---------------------------------------------------------------------------
  // Account & Supported Sites
  // ---------------------------------------------------------------------------

  /// `GET /api/account/info`
  Future<AccountInfo> getAccountInfo({String? overrideApiKey}) async {
    try {
      final response = await _dio.get<dynamic>(
        '$apiBaseUrl/account/info',
        options: _authOptions(overrideApiKey: overrideApiKey),
      );
      final map = _requireMapResponse(response);
      if (_isSuccess(response.statusCode) && !map.containsKey('error')) {
        return AccountInfo.fromJson(map);
      }
      throw _parseApiException(response.statusCode, map);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  /// `GET /api/sites`
  Future<List<SupportedSite>> getSupportedSites() async {
    try {
      final response = await _dio.get<dynamic>(
        '$apiBaseUrl/sites',
        options: _authOptions(),
      );
      _throwIfErrorResponse(response);
      final data = response.data;
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(SupportedSite.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Cache Endpoints
  // ---------------------------------------------------------------------------

  /// `POST /api/cache/info`
  Future<List<CacheInfoItem>> checkCacheInfo(
    List<String> urls, {
    bool includeFiles = true,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '$apiBaseUrl/cache/info',
        data: <String, dynamic>{
          'urls': urls,
          'includeFiles': includeFiles,
        },
        options: _authOptions(),
      );
      _throwIfErrorResponse(response);
      final data = response.data;
      if (data is List) {
        final results = <CacheInfoItem>[];
        for (var i = 0; i < data.length; i++) {
          final item = data[i];
          if (item is Map<String, dynamic>) {
            final sourceUrl = i < urls.length ? urls[i] : '';
            results.add(CacheInfoItem.fromJson(item, sourceUrl: sourceUrl));
          }
        }
        return results;
      }
      return const [];
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  /// `POST /api/cache/download`
  Future<List<CacheDownloadFile>> getCacheDownloadLinks(String url) async {
    try {
      final response = await _dio.post<dynamic>(
        '$apiBaseUrl/cache/download',
        data: <String, dynamic>{'url': url},
        options: _authOptions(),
      );
      _throwIfErrorResponse(response);
      final data = response.data;
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(CacheDownloadFile.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Cloud Transfer Endpoints
  // ---------------------------------------------------------------------------

  /// `POST /api/cloud` with JSON `{ "url": "..." }`
  Future<CloudCreateResponse> addCloudUrl(String url) async {
    try {
      final response = await _dio.post<dynamic>(
        '$apiBaseUrl/cloud',
        data: <String, dynamic>{'url': url},
        options: _authOptions(),
      );
      final map = _requireMapResponse(response);
      if (_isSuccess(response.statusCode) && !map.containsKey('error')) {
        return CloudCreateResponse.fromJson(map);
      }
      throw _parseApiException(response.statusCode, map);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  /// `POST /api/cloud` with `multipart/form-data` `.torrent` / `.nzb` upload.
  Future<CloudCreateResponse> addCloudFile({
    required String fileName,
    List<int>? bytes,
    String? filePath,
  }) async {
    try {
      final MultipartFile multipartFile;
      if (bytes != null) {
        multipartFile = MultipartFile.fromBytes(bytes, filename: fileName);
      } else if (filePath != null && filePath.isNotEmpty) {
        multipartFile = await MultipartFile.fromFile(
          filePath,
          filename: fileName,
        );
      } else {
        throw const OffcloudApiException(
          code: OffcloudErrorCode.badRequest,
          message: 'No file selected to upload.',
        );
      }

      final formData = FormData.fromMap(<String, dynamic>{
        'file': multipartFile,
      });

      final response = await _dio.post<dynamic>(
        '$apiBaseUrl/cloud',
        data: formData,
        options: _authOptions(contentType: null),
      );
      final map = _requireMapResponse(response);
      if (_isSuccess(response.statusCode) && !map.containsKey('error')) {
        return CloudCreateResponse.fromJson(map);
      }
      throw _parseApiException(response.statusCode, map);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  /// `POST /api/cloud/status`
  Future<CloudTransfer> getCloudStatus(String requestId) async {
    try {
      final response = await _dio.post<dynamic>(
        '$apiBaseUrl/cloud/status',
        data: <String, dynamic>{'requestId': requestId},
        options: _authOptions(),
      );
      final map = _requireMapResponse(response);
      if (_isSuccess(response.statusCode) && !map.containsKey('error')) {
        // Response is nested inside a `status` object per API specification.
        final nested = map['status'];
        if (nested is Map<String, dynamic>) {
          return CloudTransfer.fromJson(nested);
        }
        return CloudTransfer.fromJson(map);
      }
      throw _parseApiException(response.statusCode, map);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  /// `GET /api/cloud/explore/{requestId}?format=detailed`
  Future<ExploreResult> exploreCloudTransfer(String requestId) async {
    try {
      final response = await _dio.get<dynamic>(
        '$apiBaseUrl/cloud/explore/$requestId',
        queryParameters: const {'format': 'detailed'},
        options: _authOptions(),
      );

      final data = response.data;
      if (!_isSuccess(response.statusCode) ||
          (data is Map<String, dynamic> && data.containsKey('error'))) {
        final exception = _parseApiException(
          response.statusCode,
          data is Map<String, dynamic> ? data : const <String, dynamic>{},
        );
        if (exception.isSingleFile) {
          return SingleFileExploreResult(
            requestId: requestId,
            message: exception.message,
          );
        }
        throw exception;
      }

      if (data is Map<String, dynamic> && data['files'] is List) {
        final files = (data['files'] as List)
            .whereType<Map<String, dynamic>>()
            .map(ExploreFile.fromJson)
            .toList();
        return MultiFileExploreResult(files);
      }

      // Defensive support if backend returns a flat list of URLs.
      if (data is List) {
        final files = data
            .map((e) => e.toString())
            .where((u) => u.isNotEmpty)
            .map((u) => ExploreFile(path: '', url: u))
            .toList();
        return MultiFileExploreResult(files);
      }

      return const MultiFileExploreResult([]);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  /// `GET /api/cloud/history`
  Future<List<CloudTransfer>> getCloudHistory() async {
    try {
      final response = await _dio.get<dynamic>(
        '$apiBaseUrl/cloud/history',
        options: _authOptions(),
      );
      _throwIfErrorResponse(response);
      final data = response.data;
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(CloudTransfer.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  /// `POST /api/cloud/remove`
  Future<bool> removeCloudTransfers(List<String> requestIds) async {
    if (requestIds.isEmpty) return true;
    try {
      final response = await _dio.post<dynamic>(
        '$apiBaseUrl/cloud/remove',
        data: <String, dynamic>{'requests': requestIds},
        options: _authOptions(),
      );
      final map = _requireMapResponse(response);
      if (_isSuccess(response.statusCode) && !map.containsKey('error')) {
        return map['success'] != false;
      }
      throw _parseApiException(response.statusCode, map);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Internal Helpers
  // ---------------------------------------------------------------------------

  bool _isSuccess(int? statusCode) =>
      statusCode != null && statusCode >= 200 && statusCode < 300;

  Map<String, dynamic> _requireMapResponse(Response<dynamic> response) {
    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    if (!_isSuccess(response.statusCode)) {
      throw _parseApiException(response.statusCode, const <String, dynamic>{});
    }
    throw OffcloudApiException(
      statusCode: response.statusCode,
      code: OffcloudErrorCode.internalError,
      message: 'Unexpected response format from Offcloud API.',
    );
  }

  void _throwIfErrorResponse(Response<dynamic> response) {
    final data = response.data;
    if (!_isSuccess(response.statusCode)) {
      throw _parseApiException(
        response.statusCode,
        data is Map<String, dynamic> ? data : const <String, dynamic>{},
      );
    }
    if (data is Map<String, dynamic> && data.containsKey('error')) {
      throw _parseApiException(response.statusCode, data);
    }
  }

  OffcloudApiException _parseApiException(
    int? statusCode,
    Map<String, dynamic> body,
  ) {
    final rawCode = body['code'] as String?;
    final rawError = body['error'] as String?;
    final rawLinks = body['links'];
    final links = rawLinks is List
        ? rawLinks.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const <String>[];

    final code = links.isNotEmpty && rawCode == null
        ? OffcloudErrorCode.containerLink
        : OffcloudErrorCode.fromApi(
            rawCode,
            statusCode: statusCode,
            errorText: rawError,
          );

    return OffcloudApiException(
      statusCode: statusCode,
      code: code,
      rawCode: rawCode,
      message: (rawError != null && rawError.trim().isNotEmpty)
          ? rawError.trim()
          : code.userMessage,
      links: links,
    );
  }

  OffcloudApiException _handleDioException(DioException e) {
    final response = e.response;
    if (response != null) {
      final data = response.data;
      return _parseApiException(
        response.statusCode,
        data is Map<String, dynamic> ? data : const <String, dynamic>{},
      );
    }
    return OffcloudApiException(
      code: OffcloudErrorCode.tryAgainLater,
      message: _networkMessage(e),
    );
  }

  String _networkMessage(DioException e) {
    return switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout =>
        'Connection to Offcloud timed out. Check your network and try again.',
      DioExceptionType.connectionError =>
        'Unable to reach offcloud.com. Check your internet connection.',
      _ => e.message ?? 'Network error while communicating with Offcloud.',
    };
  }
}
