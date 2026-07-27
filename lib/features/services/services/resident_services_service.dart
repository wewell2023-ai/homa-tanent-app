import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/resident_services_catalog.dart';

final residentServicesServiceProvider =
    Provider<ResidentServicesService>((ref) {
  return ResidentServicesService(ref.watch(dioProvider));
});

class ResidentServicesService {
  ResidentServicesService(this._dio);

  final Dio _dio;

  Future<ResidentServicesCatalog> fetch() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/resident/services');
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return ResidentServicesCatalog.fromJson(data);
    }
    throw const FormatException('Invalid resident services response');
  }
}
