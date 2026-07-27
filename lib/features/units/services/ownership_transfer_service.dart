import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../services/api/dio_provider.dart';
import '../../../services/uploads/file_upload_service.dart';
import '../models/ownership_transfer_request.dart';

final ownershipTransferServiceProvider =
    Provider<OwnershipTransferService>((ref) {
      return OwnershipTransferService(ref.watch(dioProvider));
    });

final ownershipTransferRequestStateProvider =
    StateProvider.family<OwnershipTransferRequest?, String>((ref, _) {
      return null;
    });

class OwnershipTransferService {
  OwnershipTransferService(this._dio);

  final Dio _dio;

  Future<String> uploadProofDocument(XFile file) async {
    final uploaded = await FileUploadService(_dio).uploadXFile(
      file,
      category: 'other',
      visibility: 'managers',
      metadata: const {'document_purpose': 'ownership'},
    );
    return uploaded.id;
  }

  Future<OwnershipTransferRequest> createRequest({
    required String unitId,
    required String newOwnerUserId,
    required DateTime effectiveDate,
    String? notes,
    List<String> documentIds = const [],
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/units/$unitId/ownership-transfer',
      data: {
        'new_owner_user_id': int.tryParse(newOwnerUserId) ?? newOwnerUserId,
        'effective_date': _formatDate(effectiveDate),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        if (documentIds.isNotEmpty) 'document_ids': documentIds,
      },
    );

    return _parseRequestResponse(response.data);
  }

  Future<OwnershipTransferRequest> cancelRequest(String requestId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/ownership-transfer/$requestId/cancel',
    );
    return _parseRequestResponse(response.data);
  }

  OwnershipTransferRequest _parseRequestResponse(dynamic data) {
    if (data is Map<String, dynamic>) {
      final payload =
          data['ownership_transfer_request'] ??
          data['data'] ??
          data['request'] ??
          data;
      if (payload is Map<String, dynamic>) {
        return OwnershipTransferRequest.fromJson(payload);
      }
    }

    throw const FormatException('Invalid ownership transfer response');
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
