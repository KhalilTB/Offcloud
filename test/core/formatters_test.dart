import 'package:flutter_test/flutter_test.dart';
import 'package:offcloud_client/core/utils/formatters.dart';

void main() {
  group('OffcloudFormatters', () {
    test('formatBytes formats bytes across decimal units', () {
      expect(OffcloudFormatters.formatBytes(null), '—');
      expect(OffcloudFormatters.formatBytes(-1), '—');
      expect(OffcloudFormatters.formatBytes(512), '512 B');
      expect(OffcloudFormatters.formatBytes(5000), '5.0 KB');
      expect(OffcloudFormatters.formatBytes(8000), '8.0 KB');
      expect(OffcloudFormatters.formatBytes(284000000), '284.0 MB');
      expect(OffcloudFormatters.formatBytes(1024000000), '1.02 GB');
      expect(OffcloudFormatters.formatBytes(1500000000000), '1.50 TB');
    });

    test('formatRelativeTime formats minutes, hours, days, and fallback dates', () {
      final now = DateTime.utc(2026, 6, 10, 18, 0, 0);
      expect(
        OffcloudFormatters.formatRelativeTime(
          DateTime.utc(2026, 6, 10, 17, 59, 30),
          now: now,
        ),
        'just now',
      );
      expect(
        OffcloudFormatters.formatRelativeTime(
          DateTime.utc(2026, 6, 10, 17, 50, 0),
          now: now,
        ),
        '10m ago',
      );
      expect(
        OffcloudFormatters.formatRelativeTime(
          DateTime.utc(2026, 6, 10, 15, 0, 0),
          now: now,
        ),
        '3h ago',
      );
      expect(
        OffcloudFormatters.formatRelativeTime(
          DateTime.utc(2026, 6, 8, 18, 0, 0),
          now: now,
        ),
        '2d ago',
      );
      expect(
        OffcloudFormatters.formatRelativeTime(
          DateTime.utc(2026, 1, 15, 12, 0, 0),
          now: now,
        ),
        '2026-01-15',
      );
    });

    test('formatCountdown formats seconds as MM:SS', () {
      expect(OffcloudFormatters.formatCountdown(582), '09:42');
      expect(OffcloudFormatters.formatCountdown(5), '00:05');
      expect(OffcloudFormatters.formatCountdown(0), '00:00');
      expect(OffcloudFormatters.formatCountdown(-10), '00:00');
    });

    test('formatPercent formats progress floats', () {
      expect(OffcloudFormatters.formatPercent(null), '0%');
      expect(OffcloudFormatters.formatPercent(0.42), '42%');
      expect(OffcloudFormatters.formatPercent(0.874), '87%');
      expect(OffcloudFormatters.formatPercent(1.5), '100%');
    });

    test('formatMagnetTitle extracts dn query param or truncates cleanly', () {
      expect(
        OffcloudFormatters.formatMagnetTitle(
          'magnet:?xt=urn:btih:3A9F2C8E1B4D&dn=Ubuntu+24.04+ISO',
        ),
        'Ubuntu 24.04 ISO',
      );
      expect(
        OffcloudFormatters.formatMagnetTitle(
          'magnet:?xt=urn:btih:3A9F2C8E1B4D99887766554433221100',
        ),
        'magnet:?xt=urn:btih:3A9F2C8E1…',
      );
    });

    test('stripProtocol removes http and https prefixes', () {
      expect(
        OffcloudFormatters.stripProtocol('https://offcloud.com/activate'),
        'offcloud.com/activate',
      );
      expect(
        OffcloudFormatters.stripProtocol('http://example.com/file'),
        'example.com/file',
      );
    });
  });
}
