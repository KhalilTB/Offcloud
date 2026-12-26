import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persistence interface for the user's Offcloud Bearer API key.
abstract class AuthStorage {
  Future<String?> readApiKey();
  Future<void> writeApiKey(String apiKey);
  Future<void> deleteApiKey();
}

/// Production implementation backed by platform Keychain / EncryptedSharedPreferences.
class SecureAuthStorage implements AuthStorage {
  SecureAuthStorage({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  static const _apiKeyStorageKey = 'offcloud_api_key';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> readApiKey() => _storage.read(key: _apiKeyStorageKey);

  @override
  Future<void> writeApiKey(String apiKey) =>
      _storage.write(key: _apiKeyStorageKey, value: apiKey);

  @override
  Future<void> deleteApiKey() => _storage.delete(key: _apiKeyStorageKey);
}

/// In-memory implementation for unit and widget testing.
class InMemoryAuthStorage implements AuthStorage {
  InMemoryAuthStorage([this._apiKey]);

  String? _apiKey;

  @override
  Future<String?> readApiKey() async => _apiKey;

  @override
  Future<void> writeApiKey(String apiKey) async {
    _apiKey = apiKey;
  }

  @override
  Future<void> deleteApiKey() async {
    _apiKey = null;
  }
}
