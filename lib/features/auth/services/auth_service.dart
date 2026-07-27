import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../services/token_storage.dart';
import '../../../shared/json_parse.dart';
import '../../onboarding/models/resident_session.dart';

class AuthService {
  AuthService({required Dio dio, required TokenStorage tokenStorage})
    : _dio = dio,
      _tokenStorage = tokenStorage;

  final Dio _dio;
  final TokenStorage _tokenStorage;

  Future<ResidentSession> login({
    required String email,
    required String password,
  }) async {
    if (kDebugMode) debugPrint('[AUTH] CALLING /auth/login');
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    if (kDebugMode) {
      try {
        debugPrint('[AUTH] RESPONSE ${response.statusCode} /auth/login');
      } catch (_) {}
    }
    await _persistToken(response.data);
    if (kDebugMode) debugPrint('[AUTH] TOKEN SAVED');
    if (kDebugMode) debugPrint('[AUTH] CALLING /auth/me');
    return fetchMe();
  }

  Future<ResidentSession> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    if (kDebugMode) debugPrint('[AUTH] CALLING /auth/register');
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/register',
      data: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
    if (kDebugMode) {
      try {
        debugPrint('[AUTH] RESPONSE ${response.statusCode} /auth/register');
      } catch (_) {}
    }
    await _persistToken(response.data);
    if (kDebugMode) debugPrint('[AUTH] TOKEN SAVED');
    if (kDebugMode) debugPrint('[AUTH] CALLING /auth/me');
    return fetchMe();
  }

  Future<ResidentSession> signInWithFirebase({
    required String idToken,
    String? deviceName,
  }) async {
    return _authenticateWithFirebase(
      path: '/auth/firebase/exchange',
      data: {
        'id_token': idToken,
        if (deviceName != null && deviceName.trim().isNotEmpty)
          'device_name': deviceName.trim(),
      },
    );
  }

  Future<ResidentSession> registerWithFirebase({
    required String idToken,
    String? deviceName,
    String? invitationToken,
  }) async {
    return _authenticateWithFirebase(
      path: '/auth/firebase/register',
      data: {
        'id_token': idToken,
        if (deviceName != null && deviceName.trim().isNotEmpty)
          'device_name': deviceName.trim(),
        if (invitationToken != null && invitationToken.trim().isNotEmpty)
          'invitation_token': invitationToken.trim(),
      },
    );
  }

  Future<ResidentSession> fetchMe() async {
    final response = await _dio.get<Map<String, dynamic>>('/auth/me');
    if (kDebugMode) {
      try {} catch (_) {}
    }
    final parsed = parseResidentSession(response.data);
    if (kDebugMode) {
      try {
        debugPrint(
          '[AUTH] parsed ResidentSession: onboarding_state=${parsed.onboardingState}; needsOnboarding=${parsed.needsOnboarding}; isPending=${parsed.isPendingApproval}; isVerified=${parsed.isVerified}; resident_buildings=${parsed.residentBuildings.length}; occupancies=${parsed.occupancies.length}',
        );
      } catch (_) {}
    }
    return parsed;
  }

  Future<void> logout() async {
    try {
      await _dio.post<void>('/auth/logout');
    } on DioException {
      // Log and continue. Clear local session even if the server call fails.
      if (kDebugMode) debugPrint('[AUTH] logout() /auth/logout failed');
    } finally {
      await _tokenStorage.deleteToken();
    }
  }

  Future<void> _persistToken(Map<String, dynamic>? json) async {
    final token = parseToken(json);
    if (token == null || token.isEmpty) {
      throw const FormatException('Auth response did not include a token');
    }
    await _tokenStorage.writeToken(token);
  }

  Future<ResidentSession> _authenticateWithFirebase({
    required String path,
    required Map<String, dynamic> data,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(path, data: data);

    await _persistToken(response.data);
    return fetchMe();
  }
}
