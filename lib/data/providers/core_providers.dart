import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offcloud_client/core/utils/link_actions.dart';
import 'package:offcloud_client/data/services/auth_storage.dart';
import 'package:offcloud_client/data/services/offcloud_api_client.dart';
import 'package:offcloud_client/features/auth/providers/auth_provider.dart';

final authStorageProvider = Provider<AuthStorage>((ref) {
  return SecureAuthStorage();
});

final linkActionsProvider = Provider<LinkActions>((ref) {
  return const LinkActions();
});

final offcloudApiClientProvider = Provider<OffcloudApiClient>((ref) {
  return OffcloudApiClient(
    apiKeyGetter: () => ref.read(authProvider).apiKey,
  );
});
