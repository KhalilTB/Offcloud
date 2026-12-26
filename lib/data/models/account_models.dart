/// Account details from `GET /api/account/info`.
class AccountInfo {
  const AccountInfo({
    required this.userId,
    required this.email,
    required this.isPremium,
    required this.expirationDate,
    required this.canDownload,
  });

  final String userId;
  final String email;
  final bool isPremium;
  final String? expirationDate;
  final bool canDownload;

  factory AccountInfo.fromJson(Map<String, dynamic> json) {
    return AccountInfo(
      userId: (json['user_id'] ?? '').toString(),
      email: (json['email'] as String?) ?? '',
      isPremium: json['is_premium'] == true,
      expirationDate: json['expiration_date'] as String?,
      canDownload: json['can_download'] == true,
    );
  }
}

enum SiteStatus {
  up,
  down;

  static SiteStatus fromApi(String? raw) {
    return raw?.toLowerCase() == 'up' ? SiteStatus.up : SiteStatus.down;
  }
}

/// Supported video site entry from `GET /api/sites`.
class SupportedSite {
  const SupportedSite({
    required this.name,
    required this.status,
    required this.aliases,
  });

  final String name;
  final SiteStatus status;
  final List<String> aliases;

  bool get isUp => status == SiteStatus.up;

  bool matchesQuery(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return true;
    if (name.toLowerCase().contains(normalized)) return true;
    return aliases.any((a) => a.toLowerCase().contains(normalized));
  }

  factory SupportedSite.fromJson(Map<String, dynamic> json) {
    final rawAliases = json['aliases'];
    final aliases = rawAliases is List
        ? rawAliases.map((e) => e.toString()).toList()
        : <String>[];
    final name = (json['name'] as String?) ?? '';
    return SupportedSite(
      name: name,
      status: SiteStatus.fromApi(json['status'] as String?),
      aliases: aliases.isEmpty && name.isNotEmpty ? [name] : aliases,
    );
  }
}
