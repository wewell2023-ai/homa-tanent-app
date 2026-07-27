import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/api_response.dart';
import '../../../../core/debug/trace_401.dart';
import '../../../../core/debug/auth_debug.dart';
import '../models/theme_dto.dart';

class ThemeEngineApiService {
  ThemeEngineApiService(this._dio);

  final Dio _dio;

  Future<ThemeDto?> fetchThemeForBuilding(String buildingId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/buildings/$buildingId/theme',
      );
      if (kDebugMode) {
        debugPrint(
          '[THEME_LIFECYCLE] building=$buildingId '
          'responseStatus=${response.statusCode}',
        );
      }
      final payload = apiPayload(response.data);
      if (payload == null) {
        return null;
      }
      _logThemeDiagnostics(buildingId, payload);
      return ThemeDto.fromJson(payload);
    } on DioException catch (error, stackTrace) {
      final responseData = error.response?.data;
      final errorCode = responseData is Map
          ? responseData['error']?.toString()
          : null;
      if (error.response?.statusCode == 404 &&
          errorCode == 'theme_not_assigned') {
        if (kDebugMode) {
          debugPrint(
            '[THEME_LIFECYCLE] building=$buildingId responseStatus=404 '
            'retryReason=theme_not_assigned',
          );
        }
        return null;
      }
      logDioException(error, stackTrace);
      log401Trace(
        'ThemeEngineApiService.fetchThemeForBuilding',
        error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  void _logThemeDiagnostics(String buildingId, Map<String, dynamic> payload) {
    if (!kDebugMode) return;

    final assets = payload['assets'];
    if (assets is! Map<String, dynamic>) {
      debugPrint('[THEME_DIAGNOSTIC] building=$buildingId assets=invalid');
      return;
    }

    final keys = assets.keys.toList(growable: false);
    debugPrint('[THEME_DIAGNOSTIC] building=$buildingId keys=$keys');
    for (final entry in assets.entries) {
      final value = entry.value;
      final asset = value is Map<String, dynamic> ? value : null;
      final path = asset?['path']?.toString();
      final url = asset?['url']?.toString();
      final uri = url == null ? null : Uri.tryParse(url);
      final extension = uri?.pathSegments.isNotEmpty == true
          ? uri!.pathSegments.last.split('.').last
          : '';
      debugPrint(
        '[THEME_DIAGNOSTIC] building=$buildingId asset=${entry.key} '
        'hasPath=${path?.trim().isNotEmpty == true} '
        'hasUrl=${url?.trim().isNotEmpty == true} '
        'scheme=${uri?.scheme ?? '-'} host=${uri?.host ?? '-'} '
        'extension=${extension.isEmpty ? '-' : extension}',
      );
    }
  }

  Future<List<ThemeDto>> fetchThemes() async {
    final response = await _dio.get<Map<String, dynamic>>('/themes');
    final body = response.data;
    final list = body?['data'] is List ? body!['data'] : body;
    if (list is! List) return const [];

    return list
        .whereType<Map<String, dynamic>>()
        .map(ThemeDto.fromJson)
        .toList(growable: false);
  }

  Future<void> assignThemeToBuilding({
    required String buildingId,
    required int themeId,
  }) async {
    await _dio.post<void>(
      '/buildings/$buildingId/theme',
      data: {'theme_id': themeId},
    );
  }
}
