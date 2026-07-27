import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/timeline_item.dart';
import 'api/dio_provider.dart';

final timelineServiceProvider = Provider<TimelineService>((ref) {
  return TimelineService(ref.watch(dioProvider));
});

class TimelineService {
  TimelineService(this._dio);

  final Dio _dio;

  Future<List<TimelineItem>> maintenanceTimeline(String requestId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/maintenance-requests/$requestId/timeline',
      queryParameters: {'per_page': 20},
    );
    return _parseList(response.data);
  }

  Future<List<TimelineItem>> unitTimeline(String unitId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/units/$unitId/timeline',
      queryParameters: {'per_page': 20},
    );
    return _parseList(response.data);
  }

  Future<List<TimelineItem>> reservationTimeline(String reservationId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/amenity-reservations/$reservationId/timeline',
      queryParameters: {'per_page': 20},
    );
    return _parseList(response.data);
  }

  List<TimelineItem> _parseList(Map<String, dynamic>? body) {
    final data = body?['data'] as List<dynamic>? ?? [];
    return data
        .map((e) => TimelineItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
