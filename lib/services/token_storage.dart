import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';

import '../core/constants.dart';

class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  Future<String?> readToken() async {
    final token = await _storage.read(key: AppConstants.tokenStorageKey);
    try {
      // Log presence without printing actual token
      if (token == null || token.isEmpty) {
        debugPrint('[AUTH] TOKEN READ: none');
      } else {
        debugPrint('[AUTH] TOKEN READ: present');
      }
    } catch (_) {}
    return token;
  }

  Future<void> writeToken(String token) async {
    await _storage.write(key: AppConstants.tokenStorageKey, value: token);
    try {
      debugPrint('[AUTH] TOKEN SAVED');
    } catch (_) {}
  }

  Future<void> deleteToken() async {
    await _storage.delete(key: AppConstants.tokenStorageKey);
    try {
      debugPrint('[AUTH] TOKEN DELETED');
    } catch (_) {}
  }
}
