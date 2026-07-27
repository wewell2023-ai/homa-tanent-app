import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../services/api/dio_provider.dart';
import '../../../services/uploads/file_upload_service.dart';
import '../models/lost_found_item.dart';

final lostFoundServiceProvider = Provider<LostFoundService>((ref) {
  return LostFoundService(ref.watch(dioProvider));
});

class LostFoundService {
  LostFoundService(this._dio);

  final Dio _dio;

  Future<List<LostFoundItem>> fetchItems() async {
    final response = await _dio.get<Map<String, dynamic>>('/lost-found');
    final data = response.data?['data'];
    if (data is List) {
      return data
          .map((e) => LostFoundItem.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  Future<List<LostFoundItem>> fetchMyItems() async {
    final response = await _dio.get<Map<String, dynamic>>('/lost-found/my');
    final data = response.data?['data'];
    if (data is List) {
      return data
          .map((e) => LostFoundItem.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  Future<LostFoundItem> fetchItem(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/lost-found/$id');
    return LostFoundItem.fromJson(
      response.data?['data'] as Map<String, dynamic>,
    );
  }

  Future<List<LostFoundTimelineEvent>> fetchTimeline(String id) async {
    final response =
        await _dio.get<Map<String, dynamic>>('/lost-found/$id/timeline');
    final events = response.data?['data']?['events'];
    if (events is List) {
      return events
          .map((e) => LostFoundTimelineEvent.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  Future<LostFoundItem> createItem(Map<String, dynamic> payload) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/lost-found',
      data: payload,
    );
    return LostFoundItem.fromJson(
      response.data?['data'] as Map<String, dynamic>,
    );
  }

  Future<LostFoundItem> claimItem(String id) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/lost-found/$id/claim',
    );
    return LostFoundItem.fromJson(
      response.data?['data'] as Map<String, dynamic>,
    );
  }

  Future<String> uploadPhoto(XFile file) async {
    final uploaded = await FileUploadService(_dio).uploadXFile(
      file,
      category: 'lost_found',
      visibility: 'building_staff',
    );
    return uploaded.id;
  }
}
