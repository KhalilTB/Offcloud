/// Utility formatters for sizes, dates, durations, and magnet display labels.
class OffcloudFormatters {
  const OffcloudFormatters._();

  /// Formats a byte count into a concise human-readable unit string using
  /// decimal KB/MB/GB/TB units (matching Offcloud API examples: 5000 -> 5.0 KB,
  /// 1024000000 -> 1.02 GB).
  static String formatBytes(int? bytes) {
    if (bytes == null || bytes < 0) return '—';
    if (bytes < 1000) return '$bytes B';
    if (bytes < 1000 * 1000) {
      return '${(bytes / 1000).toStringAsFixed(1)} KB';
    }
    if (bytes < 1000 * 1000 * 1000) {
      return '${(bytes / (1000 * 1000)).toStringAsFixed(1)} MB';
    }
    if (bytes < 1000 * 1000 * 1000 * 1000) {
      return '${(bytes / (1000 * 1000 * 1000)).toStringAsFixed(2)} GB';
    }
    return '${(bytes / (1000 * 1000 * 1000 * 1000)).toStringAsFixed(2)} TB';
  }

  /// Formats an ISO-8601 timestamp relative to [now] (e.g. "just now", "10m ago", "3h ago", "2d ago").
  static String formatRelativeTime(DateTime? dateTime, {DateTime? now}) {
    if (dateTime == null) return '';
    final reference = (now ?? DateTime.now()).toUtc();
    final diff = reference.difference(dateTime.toUtc());
    if (diff.isNegative || diff.inSeconds < 60) {
      return 'just now';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    }
    if (diff.inDays < 30) {
      return '${diff.inDays}d ago';
    }
    return formatIsoDate(dateTime);
  }

  /// Formats a DateTime as YYYY-MM-DD.
  static String formatIsoDate(DateTime dateTime) {
    final y = dateTime.year.toString().padLeft(4, '0');
    final m = dateTime.month.toString().padLeft(2, '0');
    final d = dateTime.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Formats a countdown in seconds as MM:SS (e.g. 582 -> "09:42").
  static String formatCountdown(int seconds) {
    final clamped = seconds < 0 ? 0 : seconds;
    final mins = (clamped ~/ 60).toString().padLeft(2, '0');
    final secs = (clamped % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  /// Formats progress [0.0..1.0] as integer percentage string (e.g. "42%").
  static String formatPercent(double? progress) {
    if (progress == null) return '0%';
    final pct = (progress.clamp(0.0, 1.0) * 100).round();
    return '$pct%';
  }

  /// Produces a compact display label for a magnet link or URL.
  /// Prefers the `dn=` display name if present, otherwise shortens the magnet URI.
  static String formatMagnetTitle(String uri) {
    final trimmed = uri.trim();
    try {
      final parsed = Uri.parse(trimmed);
      final dn = parsed.queryParameters['dn'];
      if (dn != null && dn.trim().isNotEmpty) {
        return dn.trim();
      }
    } catch (_) {
      // Fallback to raw truncation
    }
    if (trimmed.length <= 32) return trimmed;
    return '${trimmed.substring(0, 29)}…';
  }

  /// Strips protocol prefix for compact display (e.g. "https://offcloud.com/activate" -> "offcloud.com/activate").
  static String stripProtocol(String url) {
    return url.replaceFirst(RegExp(r'^https?://'), '');
  }
}
