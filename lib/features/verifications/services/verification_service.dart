import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../services/api/dio_provider.dart';
import '../../../services/uploads/file_upload_service.dart';
import '../models/verification_models.dart';

final verificationServiceProvider = Provider<VerificationService>((ref) {
  return VerificationService(ref.watch(dioProvider));
});

class VerificationService {
  VerificationService(this._dio);

  final Dio _dio;

  Future<List<OperationalVerification>> listMy() async {
    final response = await _dio.get<Map<String, dynamic>>('/verifications/my');
    final data = response.data?['data'] as List<dynamic>? ?? [];
    return data
        .map((e) => OperationalVerification.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<String> uploadDocument(XFile file, String category) async {
    final uploaded = await FileUploadService(_dio).uploadXFile(
      file,
      category: category,
      visibility: 'managers',
    );
    return uploaded.id;
  }

  Future<OperationalVerification> submit({
    required String verificationType,
    required String documentId,
    String? unitId,
    String? expiresAt,
    String? notes,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/verifications',
      data: {
        'verification_type': verificationType,
        'document_id': documentId,
        if (unitId != null) 'unit_id': unitId,
        if (expiresAt != null) 'expires_at': expiresAt,
        if (notes != null && notes.isNotEmpty) 'submitter_notes': notes,
      },
    );
    final json = response.data?['data'] as Map<String, dynamic>? ?? response.data!;
    return OperationalVerification.fromJson(json);
  }

  Future<OperationalVerification> resubmit({
    required String verificationId,
    required String documentId,
    String? expiresAt,
    String? notes,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/verifications/$verificationId/resubmit',
      data: {
        'document_id': documentId,
        if (expiresAt != null) 'expires_at': expiresAt,
        if (notes != null && notes.isNotEmpty) 'submitter_notes': notes,
      },
    );
    final json = response.data?['data'] as Map<String, dynamic>? ?? response.data!;
    return OperationalVerification.fromJson(json);
  }
}
