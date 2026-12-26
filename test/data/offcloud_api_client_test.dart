import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offcloud_client/data/models/account_models.dart';
import 'package:offcloud_client/data/models/cloud_models.dart';
import 'package:offcloud_client/data/models/oauth_models.dart';
import 'package:offcloud_client/data/models/offcloud_error.dart';
import 'package:offcloud_client/data/services/offcloud_api_client.dart';

typedef _RouteHandler =
    ResponseBody Function(
      RequestOptions options,
      Uint8List? bodyBytes,
    );

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final _RouteHandler handler;
  final List<RequestOptions> recordedRequests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    recordedRequests.add(options);
    Uint8List? bytes;
    if (requestStream != null) {
      final chunks = <int>[];
      await for (final chunk in requestStream) {
        chunks.addAll(chunk);
      }
      bytes = Uint8List.fromList(chunks);
    }
    return handler(options, bytes);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object payload, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(payload),
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json; charset=utf-8'],
    },
  );
}

void main() {
  group('OffcloudApiClient', () {
    test('OAuth device flow requests code and handles all poll states', () async {
      var pollCall = 0;
      final adapter = _FakeAdapter((options, _) {
        if (options.path.endsWith('/oauth/device/code')) {
          return _jsonResponse({
            'device_code': 'dc_xyz',
            'user_code': 'K7M9-Q2PX',
            'verification_uri': 'https://offcloud.com/activate',
            'verification_uri_complete':
                'https://offcloud.com/activate?code=K7M9-Q2PX',
            'expires_in': 600,
            'interval': 5,
          });
        }
        if (options.path.endsWith('/oauth/token')) {
          pollCall++;
          return switch (pollCall) {
            1 => _jsonResponse({
              'error': 'authorization_pending',
              'error_description': 'Waiting for user',
            }, statusCode: 400),
            2 => _jsonResponse({'error': 'slow_down'}, statusCode: 400),
            3 => _jsonResponse({'error': 'expired_token'}, statusCode: 400),
            4 => _jsonResponse({
              'error': 'access_denied',
              'error_description': 'User denied',
            }, statusCode: 400),
            _ => _jsonResponse({
              'access_token': 'oc_live_token_123',
              'token_type': 'Bearer',
              'expires_in': 2592000,
            }),
          };
        }
        return _jsonResponse({'error': 'not found'}, statusCode: 404);
      });

      final dio = Dio()..httpClientAdapter = adapter;
      final client = OffcloudApiClient(apiKeyGetter: () => null, dio: dio);

      final code = await client.requestDeviceCode();
      expect(code.deviceCode, 'dc_xyz');
      expect(code.userCode, 'K7M9-Q2PX');
      expect(code.expiresIn, 600);
      expect(code.interval, 5);

      expect(await client.pollDeviceToken('dc_xyz'), isA<OAuthPollPending>());
      expect(await client.pollDeviceToken('dc_xyz'), isA<OAuthPollSlowDown>());
      expect(await client.pollDeviceToken('dc_xyz'), isA<OAuthPollExpired>());
      expect(await client.pollDeviceToken('dc_xyz'), isA<OAuthPollDenied>());

      final authorized = await client.pollDeviceToken('dc_xyz');
      expect(authorized, isA<OAuthPollAuthorized>());
      expect(
        (authorized as OAuthPollAuthorized).token.accessToken,
        'oc_live_token_123',
      );
    });

    test('GET /api/account/info sends Bearer header and parses account', () async {
      final adapter = _FakeAdapter((options, _) {
        expect(options.headers['Authorization'], 'Bearer my_secret_key');
        return _jsonResponse({
          'user_id': 'a7f3c9e2',
          'email': 'alex@studio.dev',
          'is_premium': true,
          'expiration_date': '2026-12-31',
          'can_download': true,
        });
      });

      final dio = Dio()..httpClientAdapter = adapter;
      final client = OffcloudApiClient(
        apiKeyGetter: () => 'my_secret_key',
        dio: dio,
      );

      final account = await client.getAccountInfo();
      expect(account.userId, 'a7f3c9e2');
      expect(account.email, 'alex@studio.dev');
      expect(account.isPremium, isTrue);
      expect(account.expirationDate, '2026-12-31');
      expect(account.canDownload, isTrue);
    });

    test('GET /api/sites parses sites and filters by domain or alias', () async {
      final adapter = _FakeAdapter((options, _) {
        return _jsonResponse([
          {
            'name': 'dailymotion.com',
            'status': 'up',
            'aliases': ['dailymotion.com', 'dai.ly'],
          },
          {
            'name': 'twitch.tv',
            'status': 'down',
            'aliases': ['twitch.tv', 'clips.twitch.tv'],
          },
        ]);
      });

      final dio = Dio()..httpClientAdapter = adapter;
      final client = OffcloudApiClient(apiKeyGetter: () => 'k', dio: dio);

      final sites = await client.getSupportedSites();
      expect(sites, hasLength(2));
      expect(sites[0].status, SiteStatus.up);
      expect(sites[0].matchesQuery('dai.ly'), isTrue);
      expect(sites[1].status, SiteStatus.down);
      expect(sites[1].matchesQuery('vimeo'), isFalse);
    });

    test('POST /api/cache/info and /api/cache/download parse files', () async {
      final adapter = _FakeAdapter((options, _) {
        if (options.path.endsWith('/api/cache/info')) {
          return _jsonResponse([
            {
              'cached': true,
              'files': [
                {'folder': <String>[], 'filename': 'readme.txt', 'size': 5000},
                {
                  'folder': ['Season 1'],
                  'filename': 'video.mkv',
                  'size': 1024000000,
                },
              ],
            },
            {'cached': false, 'files': <Object>[]},
          ]);
        }
        return _jsonResponse([
          {
            'folder': ['Season 1'],
            'filename': 'video.mkv',
            'size': 1024000000,
            'url': 'https://cdn.offcloud.com/download/video.mkv',
          },
        ]);
      });

      final dio = Dio()..httpClientAdapter = adapter;
      final client = OffcloudApiClient(apiKeyGetter: () => 'k', dio: dio);

      final info = await client.checkCacheInfo([
        'magnet:?xt=urn:btih:AAA',
        'magnet:?xt=urn:btih:BBB',
      ]);
      expect(info, hasLength(2));
      expect(info[0].cached, isTrue);
      expect(info[0].sourceUrl, 'magnet:?xt=urn:btih:AAA');
      expect(info[0].files[1].fullPath, 'Season 1/video.mkv');
      expect(info[0].totalSize, 1024005000);
      expect(info[1].cached, isFalse);

      final downloads = await client.getCacheDownloadLinks(
        'magnet:?xt=urn:btih:AAA',
      );
      expect(downloads, hasLength(1));
      expect(
        downloads.first.url,
        'https://cdn.offcloud.com/download/video.mkv',
      );
    });

    test('POST /api/cloud handles URL, multipart file, and HTTP 400 container_link', () async {
      final adapter = _FakeAdapter((options, bodyBytes) {
        if (options.data is Map &&
            (options.data as Map)['url'] == 'https://mega.nz/folder/abc') {
          return _jsonResponse({
            'error': 'This link is a folder or container and was not added.',
            'code': 'container_link',
            'links': [
              'https://mega.nz/file/1',
              'https://mega.nz/file/2',
            ],
          }, statusCode: 400);
        }
        return _jsonResponse({
          'requestId': 'req_99',
          'fileName': 'Movie.mkv',
          'status': 'created',
        });
      });

      final dio = Dio()..httpClientAdapter = adapter;
      final client = OffcloudApiClient(apiKeyGetter: () => 'k', dio: dio);

      // URL success
      final created = await client.addCloudUrl('magnet:?xt=urn:btih:123');
      expect(created.requestId, 'req_99');
      expect(created.status, TransferStatus.created);

      // Multipart file upload
      final uploaded = await client.addCloudFile(
        fileName: 'ubuntu.torrent',
        bytes: utf8.encode('d8:announce19:https://example.comee'),
      );
      expect(uploaded.requestId, 'req_99');

      // Container link HTTP 400
      await expectLater(
        () => client.addCloudUrl('https://mega.nz/folder/abc'),
        throwsA(
          isA<OffcloudApiException>()
              .having((e) => e.code, 'code', OffcloudErrorCode.containerLink)
              .having((e) => e.links, 'links', [
                'https://mega.nz/file/1',
                'https://mega.nz/file/2',
              ]),
        ),
      );
    });

    test('POST /api/cloud/status unwraps nested status object', () async {
      final adapter = _FakeAdapter((options, _) {
        return _jsonResponse({
          'status': {
            'status': 'created',
            'requestId': 'abc123',
            'fileName': 'Movie.mkv',
            'progress': 0.42,
            'message': 'Downloading...',
            'errorCode': null,
            'createdOn': '2026-06-10T15:35:30.021Z',
          },
        });
      });

      final dio = Dio()..httpClientAdapter = adapter;
      final client = OffcloudApiClient(apiKeyGetter: () => 'k', dio: dio);

      final transfer = await client.getCloudStatus('abc123');
      expect(transfer.requestId, 'abc123');
      expect(transfer.progress, 0.42);
      expect(transfer.message, 'Downloading...');
      expect(transfer.isActive, isTrue);
    });

    test('GET /api/cloud/explore handles multi-file detailed and single_file', () async {
      final adapter = _FakeAdapter((options, _) {
        if (options.path.endsWith('/explore/single123')) {
          return _jsonResponse({
            'error': 'Bad archive',
            'code': 'single_file',
          }, statusCode: 400);
        }
        return _jsonResponse({
          'files': [
            {
              'id': '1',
              'name': 'ignored_legacy_name',
              'size': 1120000000,
              'path': 'Severance.S02/Season 02/episode1.mkv',
              'url': 'https://de-12.offcloud.com/cloud/download/abc/1/ep1.mkv',
            },
            {
              'id': '2',
              'name': 'ignored_legacy_name_2',
              'size': 1080000000,
              'path': 'Severance.S02/Season 02/episode2.mkv',
              'url': 'https://de-12.offcloud.com/cloud/download/abc/2/ep2.mkv',
            },
          ],
        });
      });

      final dio = Dio()..httpClientAdapter = adapter;
      final client = OffcloudApiClient(apiKeyGetter: () => 'k', dio: dio);

      final multi = await client.exploreCloudTransfer('multi123');
      expect(multi, isA<MultiFileExploreResult>());
      final result = multi as MultiFileExploreResult;
      expect(result.files, hasLength(2));
      expect(result.files.first.fileName, 'episode1.mkv');
      expect(result.commonFolderPrefix, ['Severance.S02', 'Season 02']);
      expect(result.totalSize, 2200000000);

      final single = await client.exploreCloudTransfer('single123');
      expect(single, isA<SingleFileExploreResult>());
    });

    test('GET /api/cloud/history, POST /api/cloud/remove, and error codes', () async {
      final adapter = _FakeAdapter((options, _) {
        if (options.path.endsWith('/api/cloud/history')) {
          return _jsonResponse([
            {
              'requestId': 'req_dead',
              'fileName': 'Rare.1998.DVDRip',
              'status': 'error',
              'progress': null,
              'message': 'No sources available',
              'errorCode': 'dead',
              'createdOn': '2026-06-10T15:35:30.021Z',
            },
          ]);
        }
        if (options.path.endsWith('/api/cloud/remove')) {
          return _jsonResponse({'success': true});
        }
        return _jsonResponse({
          'error': 'Some future error',
          'code': 'future_unrecognized_code',
        }, statusCode: 500);
      });

      final dio = Dio()..httpClientAdapter = adapter;
      final client = OffcloudApiClient(apiKeyGetter: () => 'k', dio: dio);

      final history = await client.getCloudHistory();
      expect(history, hasLength(1));
      expect(history.first.isError, isTrue);
      expect(history.first.errorCode, DownloadFailureCode.dead);

      expect(await client.removeCloudTransfers(['req_dead']), isTrue);

      await expectLater(
        () => client.getAccountInfo(),
        throwsA(
          isA<OffcloudApiException>().having(
            (e) => e.code,
            'code',
            OffcloudErrorCode.internalError,
          ),
        ),
      );
    });
  });
}
