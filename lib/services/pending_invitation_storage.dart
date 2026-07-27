import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/constants.dart';

class PendingInvitationStorage {
  PendingInvitationStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  Future<String?> readToken() =>
      _storage.read(key: AppConstants.pendingInvitationStorageKey);

  Future<void> writeToken(String token) => _storage.write(
        key: AppConstants.pendingInvitationStorageKey,
        value: token,
      );

  Future<void> deleteToken() =>
      _storage.delete(key: AppConstants.pendingInvitationStorageKey);
}
