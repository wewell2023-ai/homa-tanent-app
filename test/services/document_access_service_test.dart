import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/services/documents/document_access_service.dart';

void main() {
  group('DocumentAccessService', () {
    test('fetchBytes returns document bytes from signed URL', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.resolve(
              Response<List<int>>(
                requestOptions: options,
                statusCode: 200,
                data: [0x89, 0x50, 0x4E, 0x47],
              ),
            );
          },
        ),
      );

      final service = DocumentAccessService(dio);
      final bytes = await service.fetchBytes('https://api.test/documents/1/download');

      expect(bytes, isA<Uint8List>());
      expect(bytes.length, 4);
    });

    test('fetchBytes throws on 403 response', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.resolve(
              Response<List<int>>(
                requestOptions: options,
                statusCode: 403,
                data: [],
              ),
            );
          },
        ),
      );

      final service = DocumentAccessService(dio);

      expect(
        () => service.fetchBytes('https://api.test/documents/1/download'),
        throwsA(isA<DioException>()),
      );
    });
  });
}
