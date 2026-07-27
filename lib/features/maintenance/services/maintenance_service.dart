import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../../../services/api/dio_provider.dart';
import '../../../services/uploads/file_upload_service.dart';
import '../models/maintenance_request.dart';

final maintenanceServiceProvider = Provider<MaintenanceService>((ref) {
  return MaintenanceService(ref.watch(dioProvider));
});

class MaintenanceService {
  MaintenanceService(this._dio);

  final Dio _dio;

  Future<List<MaintenanceRequest>> listMy({
    bool includeLegacyBuildingIssues = false,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/maintenance-requests/my',
      queryParameters: {
        if (includeLegacyBuildingIssues) 'include_legacy_building_issues': true,
      },
    );
    final data = response.data?['data'] as List<dynamic>? ?? [];
    return data
        .map((e) => MaintenanceRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<MaintenanceRequest> getById(String id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/maintenance-requests/$id',
      );
      final json =
          response.data?['data'] as Map<String, dynamic>? ?? response.data!;
      return MaintenanceRequest.fromJson(json);
    } on DioException catch (e, stackTrace) {
      logDioException(e, stackTrace);
      log401Trace('MaintenanceService.getById', e, stackTrace: stackTrace);
      throw mapDioException(e);
    }
  }

  Future<MaintenanceRequest> create({
    required MaintenanceRequestCreateModel request,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/maintenance-requests',
      data: request.toJson(),
    );
    final json =
        response.data?['data'] as Map<String, dynamic>? ?? response.data!;
    return MaintenanceRequest.fromJson(json);
  }

  Future<MaintenanceRequest> addComment({
    required String id,
    String? message,
    List<Map<String, dynamic>> attachments = const [],
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/maintenance-requests/$id/comments',
      data: {
        if (message != null && message.trim().isNotEmpty)
          'message': message.trim(),
        if (attachments.isNotEmpty) 'attachments': attachments,
      },
    );
    final json =
        response.data?['data'] as Map<String, dynamic>? ?? response.data!;
    return MaintenanceRequest.fromJson(json);
  }

  Future<List<MaintenanceRequestAsset>> listBuildingAssets(
    String buildingId,
  ) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/assets',
      options: Options(headers: {'X-Building-Id': buildingId}),
    );
    final data = response.data?['data'] as List<dynamic>? ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(MaintenanceRequestAsset.fromJson)
        .toList();
  }

  Future<List<MaintenanceRequestAsset>> searchBuildingAssets(
    String buildingId,
    String query,
  ) async {
    if (query.trim().isEmpty) return const [];

    final response = await _dio.get<Map<String, dynamic>>(
      '/assets',
      queryParameters: {'q': query.trim(), 'per_page': 20},
      options: Options(headers: {'X-Building-Id': buildingId}),
    );

    final data = response.data?['data'] as List<dynamic>? ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(MaintenanceRequestAsset.fromJson)
        .toList();
  }

  Future<Map<String, String>> uploadAttachment(XFile file) async {
    final uploaded = await FileUploadService(_dio).uploadXFile(
      file,
      category: 'maintenance',
      visibility: 'building_staff',
    );
    final url = uploaded.renderUrl;
    if (url == null || url.isEmpty) {
      throw const FormatException('Upload response did not contain a URL');
    }
    return {
      'document_id': uploaded.id,
      'file_url': url,
      'file_type': uploaded.mimeType,
    };
  }
}
