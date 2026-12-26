import 'package:offcloud_client/data/models/offcloud_error.dart';

enum TransferStatus {
  created,
  downloaded,
  error;

  static TransferStatus fromApi(String? raw) {
    return switch (raw?.toLowerCase()) {
      'downloaded' => TransferStatus.downloaded,
      'error' => TransferStatus.error,
      _ => TransferStatus.created,
    };
  }
}

/// Active cloud transfer from `GET /api/cloud/history` or `POST /api/cloud/status`.
/// Note: intentionally omits legacy `originalLink` per API guidance.
class CloudTransfer {
  const CloudTransfer({
    required this.requestId,
    required this.fileName,
    required this.status,
    this.progress,
    this.message,
    this.errorCode,
    this.rawErrorCode,
    this.createdOn,
  });

  final String requestId;
  final String fileName;
  final TransferStatus status;
  final double? progress;
  final String? message;
  final DownloadFailureCode? errorCode;
  final String? rawErrorCode;
  final DateTime? createdOn;

  bool get isActive => status == TransferStatus.created;
  bool get isDownloaded => status == TransferStatus.downloaded;
  bool get isError => status == TransferStatus.error;

  String get effectiveErrorMessage {
    if (message != null && message!.trim().isNotEmpty) return message!.trim();
    if (errorCode != null) return errorCode!.defaultDescription;
    return 'Transfer failed.';
  }

  factory CloudTransfer.fromJson(Map<String, dynamic> json) {
    final rawErrorCode = json['errorCode'] as String?;
    final rawCreatedOn = json['createdOn'] as String?;
    return CloudTransfer(
      requestId: (json['requestId'] ?? '').toString(),
      fileName: (json['fileName'] as String?)?.trim().isNotEmpty == true
          ? (json['fileName'] as String).trim()
          : (json['requestId'] ?? 'Untitled transfer').toString(),
      status: TransferStatus.fromApi(json['status'] as String?),
      progress: (json['progress'] as num?)?.toDouble(),
      message: json['message'] as String?,
      errorCode: DownloadFailureCode.fromApi(rawErrorCode),
      rawErrorCode: rawErrorCode,
      createdOn: rawCreatedOn != null ? DateTime.tryParse(rawCreatedOn) : null,
    );
  }
}

/// Response from `POST /api/cloud`.
class CloudCreateResponse {
  const CloudCreateResponse({
    required this.requestId,
    required this.fileName,
    required this.status,
  });

  final String requestId;
  final String fileName;
  final TransferStatus status;

  factory CloudCreateResponse.fromJson(Map<String, dynamic> json) {
    return CloudCreateResponse(
      requestId: (json['requestId'] ?? '').toString(),
      fileName: (json['fileName'] as String?) ?? '',
      status: TransferStatus.fromApi(json['status'] as String?),
    );
  }
}

/// File entry from `GET /api/cloud/explore/{requestId}?format=detailed`.
/// Derives filename and folders strictly from `path` (avoiding legacy `id` and `name`).
class ExploreFile {
  const ExploreFile({
    required this.path,
    required this.url,
    this.size,
  });

  final String path;
  final String url;
  final int? size;

  List<String> get pathSegments =>
      path.split('/').where((segment) => segment.isNotEmpty).toList();

  String get fileName {
    final segments = pathSegments;
    if (segments.isNotEmpty) return segments.last;
    final uri = Uri.tryParse(url);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      return uri.pathSegments.last;
    }
    return 'file';
  }

  List<String> get folderSegments {
    final segments = pathSegments;
    if (segments.length <= 1) return const [];
    return segments.sublist(0, segments.length - 1);
  }

  String get folderDisplay => folderSegments.join(' / ');

  factory ExploreFile.fromJson(Map<String, dynamic> json) {
    final rawPath = (json['path'] as String?) ?? '';
    final fallbackName = (json['name'] as String?) ?? '';
    return ExploreFile(
      path: rawPath.isNotEmpty ? rawPath : fallbackName,
      url: (json['url'] as String?) ?? '',
      size: (json['size'] as num?)?.toInt(),
    );
  }
}

/// Result of exploring a cloud transfer's files.
sealed class ExploreResult {
  const ExploreResult();
}

final class MultiFileExploreResult extends ExploreResult {
  const MultiFileExploreResult(this.files);
  final List<ExploreFile> files;

  int get totalSize => files.fold(0, (sum, f) => sum + (f.size ?? 0));

  /// Longest common folder prefix shared by all files (for the top breadcrumb).
  List<String> get commonFolderPrefix {
    if (files.isEmpty) return const [];
    var prefix = files.first.folderSegments;
    for (var i = 1; i < files.length; i++) {
      final current = files[i].folderSegments;
      final limit = prefix.length < current.length
          ? prefix.length
          : current.length;
      var matched = 0;
      while (matched < limit && prefix[matched] == current[matched]) {
        matched++;
      }
      prefix = prefix.sublist(0, matched);
      if (prefix.isEmpty) break;
    }
    return prefix;
  }
}

/// Returned when `GET /api/cloud/explore/{requestId}` responds with HTTP 400
/// `single_file` / `Bad archive`, indicating a single-file transfer.
final class SingleFileExploreResult extends ExploreResult {
  const SingleFileExploreResult({
    required this.requestId,
    this.message,
  });

  final String requestId;
  final String? message;

  /// Fallback Offcloud direct download URL for a single-file cloud transfer.
  String get directDownloadUrl =>
      'https://offcloud.com/cloud/download/$requestId';
}
