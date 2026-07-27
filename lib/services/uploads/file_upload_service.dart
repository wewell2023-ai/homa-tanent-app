import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../api/dio_provider.dart';
import 'uploaded_document.dart';

final fileUploadServiceProvider = Provider<FileUploadService>((ref) {
  return FileUploadService(ref.watch(dioProvider));
});

class FileUploadService {
  FileUploadService(this._dio);

  final Dio _dio;

  Future<UploadedDocument> uploadXFile(
    XFile file, {
    required String category,
    String? visibility,
    Map<String, dynamic>? metadata,
    void Function(int sent, int total)? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: file.name,
        contentType: DioMediaType.parse(_mimeTypeForPath(file.path)),
      ),
      'category': category,
      if (visibility != null) 'visibility': visibility,
      if (metadata != null) 'metadata': metadata,
    });

    final response = await _dio.post<Map<String, dynamic>>(
      '/documents/upload',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );

    final json = response.data?['data'];
    final payload = json is Map<String, dynamic>
        ? json
        : response.data;
    if (payload == null) {
      throw const FormatException('Invalid upload response');
    }
    return UploadedDocument.fromJson(payload);
  }

  String _mimeTypeForPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.heic')) return 'image/heic';
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.doc')) return 'application/msword';
    if (lower.endsWith('.docx')) {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    return 'image/jpeg';
  }
}
