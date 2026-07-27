import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/contractor.dart';

final contractorServiceProvider = Provider<ContractorService>((ref) {
  return ContractorService(ref.watch(dioProvider));
});

class ContractorService {
  ContractorService(this._dio);

  final Dio _dio;

  Future<List<ContractorModel>> list({String? search}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/contractors',
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final data = response.data?['data'] as List<dynamic>? ?? [];
    return data.map((row) => ContractorModel.fromJson(row as Map<String, dynamic>)).toList();
  }

  Future<ContractorModel> getById(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/contractors/$id');
    return ContractorModel.fromJson(response.data?['data'] as Map<String, dynamic>);
  }
}
