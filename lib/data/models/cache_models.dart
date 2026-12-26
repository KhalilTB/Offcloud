/// File metadata returned by `POST /api/cache/info` when `includeFiles: true`.
class CacheFile {
  const CacheFile({
    required this.folder,
    required this.filename,
    required this.size,
  });

  final List<String> folder;
  final String filename;
  final int size;

  String get fullPath =>
      folder.isEmpty ? filename : '${folder.join('/')}/$filename';

  factory CacheFile.fromJson(Map<String, dynamic> json) {
    final rawFolder = json['folder'];
    return CacheFile(
      folder: rawFolder is List
          ? rawFolder.map((e) => e.toString()).toList()
          : const [],
      filename: (json['filename'] as String?) ?? '',
      size: (json['size'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Per-URL cache status item returned by `POST /api/cache/info`.
class CacheInfoItem {
  const CacheInfoItem({
    required this.sourceUrl,
    required this.cached,
    this.files = const [],
  });

  final String sourceUrl;
  final bool cached;
  final List<CacheFile> files;

  int get totalSize => files.fold(0, (sum, f) => sum + f.size);

  factory CacheInfoItem.fromJson(
    Map<String, dynamic> json, {
    required String sourceUrl,
  }) {
    final rawFiles = json['files'];
    return CacheInfoItem(
      sourceUrl: sourceUrl,
      cached: json['cached'] == true,
      files: rawFiles is List
          ? rawFiles
                .whereType<Map<String, dynamic>>()
                .map(CacheFile.fromJson)
                .toList()
          : const [],
    );
  }
}

/// File with direct download link returned by `POST /api/cache/download`.
class CacheDownloadFile {
  const CacheDownloadFile({
    required this.folder,
    required this.filename,
    required this.size,
    required this.url,
  });

  final List<String> folder;
  final String filename;
  final int size;
  final String url;

  String get fullPath =>
      folder.isEmpty ? filename : '${folder.join('/')}/$filename';

  factory CacheDownloadFile.fromJson(Map<String, dynamic> json) {
    final rawFolder = json['folder'];
    return CacheDownloadFile(
      folder: rawFolder is List
          ? rawFolder.map((e) => e.toString()).toList()
          : const [],
      filename: (json['filename'] as String?) ?? '',
      size: (json['size'] as num?)?.toInt() ?? 0,
      url: (json['url'] as String?) ?? '',
    );
  }
}
