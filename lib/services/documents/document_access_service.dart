import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/dio_provider.dart';

final documentAccessServiceProvider = Provider<DocumentAccessService>((ref) {
  return DocumentAccessService(ref.watch(dioProvider));
});

/// Fetches signed document URLs with the same auth and tenant headers as API calls.
class DocumentAccessService {
  DocumentAccessService(this._dio);

  final Dio _dio;

  Future<Uint8List> fetchBytes(String url) async {
    final response = await _dio.get<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        followRedirects: true,
        validateStatus: (status) => status != null && status < 500,
      ),
    );

    if (response.statusCode != null && response.statusCode! >= 400) {
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: 'Document download failed (${response.statusCode})',
      );
    }

    return Uint8List.fromList(response.data ?? const []);
  }
}
