import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/asset_detail.dart';

final assetServiceProvider = Provider<AssetService>((ref) {
  return AssetService(ref.watch(dioProvider));
});

class AssetService {
  AssetService(this._dio);

  final Dio _dio;

  Future<AssetDetailModel> getById(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/assets/$id');
    final body = response.data ?? {};
    final data = body['data'] as Map<String, dynamic>? ?? body;
    if (body['relationships'] != null) {
      data['relationships'] = body['relationships'];
    }
    return AssetDetailModel.fromJson(data);
  }

  Future<AssetDetailModel> lookupByQrToken(String token) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/assets/lookup',
      queryParameters: {'token': token},
    );
    final body = response.data ?? {};
    final data = body['data'] as Map<String, dynamic>? ?? {};
    if (body['relationships'] != null) {
      data['relationships'] = body['relationships'];
    }
    return AssetDetailModel.fromJson(data);
  }
}
