import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../services/api/dio_provider.dart';
import '../../../services/uploads/file_upload_service.dart';
import '../models/verification.dart';

final verificationApiProvider = Provider<VerificationApi>((ref) {
  return VerificationApi(ref.watch(dioProvider));
});

class VerificationApi {
  VerificationApi(this._dio);

  final Dio _dio;

  Future<String> uploadDocument(XFile file, String category) async {
    final uploaded = await FileUploadService(_dio).uploadXFile(
      file,
      category: category,
      visibility: 'managers',
    );
    return uploaded.id;
  }

  Future<VerificationModel> submitVerification({
    required String verificationType,
    required String buildingId,
    required String unitId,
    required List<String> documentIds,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/verifications',
      data: {
        'verification_type': verificationType,
        'building_id': buildingId,
        'unit_id': unitId,
        'documents': documentIds,
      },
    );

    final json =
        (response.data?['data'] ?? response.data) as Map<String, dynamic>;
    return VerificationModel.fromJson(json);
  }

  Future<VerificationModel> getVerification(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/verifications/$id');
    final json =
        (response.data?['data'] ?? response.data) as Map<String, dynamic>;
    return VerificationModel.fromJson(json);
  }
}
