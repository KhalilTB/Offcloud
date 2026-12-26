import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:offcloud_client/app.dart';
import 'package:offcloud_client/core/utils/link_actions.dart';
import 'package:offcloud_client/data/models/account_models.dart';
import 'package:offcloud_client/data/models/cache_models.dart';
import 'package:offcloud_client/data/models/cloud_models.dart';
import 'package:offcloud_client/data/models/oauth_models.dart';
import 'package:offcloud_client/data/models/offcloud_error.dart';
import 'package:offcloud_client/data/providers/core_providers.dart';
import 'package:offcloud_client/data/services/auth_storage.dart';
import 'package:offcloud_client/data/services/offcloud_api_client.dart';

class _MockOffcloudApiClient extends OffcloudApiClient {
  _MockOffcloudApiClient() : super(apiKeyGetter: () => 'test_api_key');

  List<CloudTransfer> transfers = [
    CloudTransfer(
      requestId: 'req_8f2a9c',
      fileName: 'Ubuntu-24.04.1-desktop-amd64.iso',
      status: TransferStatus.created,
      progress: 0.42,
      message: 'Downloading from peers…',
      createdOn: DateTime.now().subtract(const Duration(minutes: 10)),
    ),
    CloudTransfer(
      requestId: 'req_4d91b0',
      fileName: 'Severance.S02.1080p.WEB',
      status: TransferStatus.downloaded,
      createdOn: DateTime.now().subtract(const Duration(hours: 1)),
    ),
    CloudTransfer(
      requestId: 'req_7a22d9',
      fileName: 'Rare.Documentary.1998.DVDRip',
      status: TransferStatus.error,
      errorCode: DownloadFailureCode.dead,
      rawErrorCode: 'dead',
      message: 'No sources or seeders available before completion.',
      createdOn: DateTime.now().subtract(const Duration(hours: 2)),
    ),
  ];

  final List<String> queuedUrls = [];
  final List<String> removedIds = [];

  @override
  Future<DeviceCodeResponse> requestDeviceCode() async {
    return const DeviceCodeResponse(
      deviceCode: 'dc_test_123',
      userCode: 'K7M9-Q2PX',
      verificationUri: 'https://offcloud.com/activate',
      verificationUriComplete: 'https://offcloud.com/activate?code=K7M9-Q2PX',
      expiresIn: 600,
      interval: 5,
    );
  }

  @override
  Future<OAuthPollResult> pollDeviceToken(String deviceCode) async {
    return const OAuthPollPending();
  }

  @override
  Future<AccountInfo> getAccountInfo({String? overrideApiKey}) async {
    if (overrideApiKey == 'bad_key') {
      throw const OffcloudApiException(
        statusCode: 401,
        code: OffcloudErrorCode.unauthorized,
        message: 'NOAUTH',
      );
    }
    return const AccountInfo(
      userId: 'a7f3c9e2',
      email: 'alex.chen@studio.dev',
      isPremium: true,
      expirationDate: '2026-12-31',
      canDownload: true,
    );
  }

  @override
  Future<List<SupportedSite>> getSupportedSites() async {
    return const [
      SupportedSite(
        name: 'vimeo.com',
        status: SiteStatus.up,
        aliases: ['vimeo.com', 'player.vimeo.com'],
      ),
      SupportedSite(
        name: 'dailymotion.com',
        status: SiteStatus.up,
        aliases: ['dailymotion.com', 'dai.ly'],
      ),
      SupportedSite(
        name: 'twitch.tv',
        status: SiteStatus.down,
        aliases: ['twitch.tv', 'clips.twitch.tv'],
      ),
    ];
  }

  @override
  Future<List<CloudTransfer>> getCloudHistory() async {
    return List.unmodifiable(transfers);
  }

  @override
  Future<CloudTransfer> getCloudStatus(String requestId) async {
    return transfers.firstWhere((t) => t.requestId == requestId);
  }

  @override
  Future<ExploreResult> exploreCloudTransfer(String requestId) async {
    return const MultiFileExploreResult([
      ExploreFile(
        path: 'Severance.S02/Season 02/episode1.mkv',
        size: 1120000000,
        url: 'https://de-12.offcloud.com/cloud/download/req_4d91b0/1/ep1.mkv',
      ),
      ExploreFile(
        path: 'Severance.S02/Season 02/episode2.mkv',
        size: 1080000000,
        url: 'https://de-12.offcloud.com/cloud/download/req_4d91b0/2/ep2.mkv',
      ),
    ]);
  }

  @override
  Future<bool> removeCloudTransfers(List<String> requestIds) async {
    removedIds.addAll(requestIds);
    transfers = transfers
        .where((t) => !requestIds.contains(t.requestId))
        .toList();
    return true;
  }

  @override
  Future<CloudCreateResponse> addCloudUrl(String url) async {
    if (url.contains('mega.nz/folder')) {
      throw const OffcloudApiException(
        statusCode: 400,
        code: OffcloudErrorCode.containerLink,
        message: 'Folder link detected.',
        links: [
          'https://mega.nz/file/Ep01_1080p.mkv',
          'https://mega.nz/file/Ep02_1080p.mkv',
        ],
      );
    }
    queuedUrls.add(url);
    return const CloudCreateResponse(
      requestId: 'req_new_1',
      fileName: 'Ep01_1080p.mkv',
      status: TransferStatus.created,
    );
  }

  @override
  Future<List<CacheInfoItem>> checkCacheInfo(
    List<String> urls, {
    bool includeFiles = true,
  }) async {
    return [
      CacheInfoItem(
        sourceUrl: urls.first,
        cached: true,
        files: includeFiles
            ? const [
                CacheFile(folder: [], filename: 'readme.txt', size: 5000),
                CacheFile(
                  folder: ['Season 1'],
                  filename: 'video.mkv',
                  size: 1024000000,
                ),
              ]
            : const [],
      ),
      if (urls.length > 1)
        CacheInfoItem(sourceUrl: urls[1], cached: false),
    ];
  }

  @override
  Future<List<CacheDownloadFile>> getCacheDownloadLinks(String url) async {
    return const [
      CacheDownloadFile(
        folder: ['Season 1'],
        filename: 'video.mkv',
        size: 1024000000,
        url: 'https://cdn.offcloud.com/download/video.mkv',
      ),
    ];
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Unauthenticated user sees Sign In and can connect via API Key', (
    tester,
  ) async {
    final mockApi = _MockOffcloudApiClient();
    final storage = InMemoryAuthStorage();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStorageProvider.overrideWithValue(storage),
          offcloudApiClientProvider.overrideWithValue(mockApi),
        ],
        child: const OffcloudApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Renders Device Code screen with user_code and actions
    expect(find.text('Connect Account'), findsOneWidget);
    expect(find.text('K7M9-Q2PX'), findsOneWidget);
    expect(find.text('Authorize in Browser'), findsOneWidget);

    // Switch to API Key tab
    await tester.tap(find.text('API Key'));
    await tester.pumpAndSettle();

    // Invalid key shows error
    await tester.enterText(find.byType(TextField), 'bad_key');
    await tester.tap(find.text('Verify & Connect'));
    await tester.pumpAndSettle();
    expect(find.text('NOAUTH'), findsOneWidget);

    // Valid key signs in and lands on Cloud Transfers
    await tester.enterText(find.byType(TextField), 'valid_api_key');
    await tester.tap(find.text('Verify & Connect'));
    await tester.pumpAndSettle();

    expect(find.text('Cloud Transfers'), findsOneWidget);
    expect(await storage.readApiKey(), 'valid_api_key');
  });

  testWidgets('Authenticated app navigates all tabs and core flows', (
    tester,
  ) async {
    // Test on the 390x844 mobile viewport from the Stitch design system
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final mockApi = _MockOffcloudApiClient();
    final storage = InMemoryAuthStorage('saved_key');
    final copied = <String>[];
    final opened = <Uri>[];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStorageProvider.overrideWithValue(storage),
          offcloudApiClientProvider.overrideWithValue(mockApi),
          linkActionsProvider.overrideWithValue(
            LinkActions(
              copyToClipboard: (text) async => copied.add(text),
              openExternalUrl: (uri) async {
                opened.add(uri);
                return true;
              },
            ),
          ),
        ],
        child: const OffcloudApp(),
      ),
    );

    await tester.pumpAndSettle();

    // 1. Cloud Transfers screen
    expect(find.text('Cloud Transfers'), findsOneWidget);
    expect(find.text('All (3)'), findsOneWidget);
    expect(find.text('Ubuntu-24.04.1-desktop-amd64.iso'), findsOneWidget);
    expect(find.text('42%'), findsOneWidget);
    expect(find.text('Severance.S02.1080p.WEB'), findsOneWidget);
    expect(find.text('Rare.Documentary.1998.DVDRip'), findsOneWidget);

    // Filter to Failed only
    await tester.ensureVisible(find.text('Failed (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Failed (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Rare.Documentary.1998.DVDRip'), findsOneWidget);
    expect(find.text('Ubuntu-24.04.1-desktop-amd64.iso'), findsNothing);

    // Select failed transfer and batch remove
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(find.text('1 selected for removal'), findsOneWidget);
    await tester.tap(find.text('Remove Selected'));
    await tester.pumpAndSettle();
    expect(mockApi.removedIds, ['req_7a22d9']);

    // Switch back to All and open Transfer Explorer
    await tester.ensureVisible(find.text('All (2)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All (2)'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Explore Files'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explore Files'));
    await tester.pumpAndSettle();

    // 2. Transfer Explorer screen
    expect(find.text('Transfer Explorer'), findsOneWidget);
    expect(find.text('Severance.S02 / Season 02'), findsOneWidget);
    expect(find.text('episode1.mkv'), findsOneWidget);
    expect(find.text('episode2.mkv'), findsOneWidget);

    await tester.tap(find.byTooltip('Copy direct URL for episode1.mkv'));
    await tester.pumpAndSettle();
    expect(
      copied,
      contains('https://de-12.offcloud.com/cloud/download/req_4d91b0/1/ep1.mkv'),
    );

    await tester.tap(find.byTooltip('Download episode1.mkv'));
    await tester.pumpAndSettle();
    expect(opened.last.toString(), contains('ep1.mkv'));

    // 3. Add Download tab + folder container_link extraction
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Add Download'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'https://mega.nz/folder/9kLmX2aR',
    );
    await tester.tap(find.text('Queue Download'));
    await tester.pumpAndSettle();

    expect(find.text('Folder Links Detected'), findsOneWidget);
    expect(find.text('container_link'), findsOneWidget);
    expect(find.text('Queue 2 Selected'), findsOneWidget);

    await tester.ensureVisible(find.text('Queue 2 Selected'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Queue 2 Selected'));
    await tester.pumpAndSettle();
    expect(mockApi.queuedUrls, [
      'https://mega.nz/file/Ep01_1080p.mkv',
      'https://mega.nz/file/Ep02_1080p.mkv',
    ]);

    // Verify Upload File tab renders drop zone
    await tester.ensureVisible(find.text('Upload File'));
    await tester.tap(find.text('Upload File'));
    await tester.pumpAndSettle();
    expect(find.text('Choose .torrent or .nzb file'), findsOneWidget);
    expect(find.text('Upload & Queue'), findsOneWidget);

    // 4. Cache Lookup tab
    await tester.tap(find.text('Cache'));
    await tester.pumpAndSettle();
    expect(find.text('Cache Lookup'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'magnet:?xt=urn:btih:3A9F2C8E\nmagnet:?xt=urn:btih:9F4C10A2',
    );
    await tester.tap(find.text('Check Cache'));
    await tester.pumpAndSettle();

    expect(find.text('Results (2)'), findsOneWidget);
    expect(find.text('CACHED'), findsOneWidget);
    expect(find.text('Not Cached'), findsOneWidget);
    expect(find.text('Season 1/video.mkv'), findsOneWidget);

    await tester.ensureVisible(find.text('Get Download Links'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get Download Links'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Copy download URL for video.mkv'), findsOneWidget);

    // Queue to Cloud from uncached result navigates to Add tab with URL prefilled
    await tester.ensureVisible(find.text('Queue to Cloud'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Queue to Cloud'));
    await tester.pumpAndSettle();
    expect(find.text('Add Download'), findsOneWidget);
    expect(find.text('magnet:?xt=urn:btih:9F4C10A2'), findsOneWidget);

    // 5. Account & Sites tab
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    expect(find.text('Account & Sites'), findsOneWidget);
    expect(find.text('alex.chen@studio.dev'), findsOneWidget);
    expect(find.text('Premium Active'), findsOneWidget);
    expect(find.text('2 up · 1 down'), findsOneWidget);

    // Toggle Dark appearance
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    // Filter sites by alias
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'dai.ly');
    await tester.pumpAndSettle();
    expect(find.text('dailymotion.com'), findsOneWidget);
    expect(find.text('twitch.tv'), findsNothing);

    // Disconnect returns to Sign In screen
    await tester.tap(find.text('Disconnect'));
    await tester.pumpAndSettle();
    expect(find.text('Disconnect account?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Disconnect'));
    await tester.pumpAndSettle();
    expect(find.text('Connect Account'), findsOneWidget);
    expect(await storage.readApiKey(), isNull);
  });
}
