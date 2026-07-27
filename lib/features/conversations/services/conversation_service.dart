import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/service_conversation.dart';

final conversationServiceProvider = Provider<ConversationService>((ref) {
  return ConversationService(ref.watch(dioProvider));
});

class ConversationService {
  ConversationService(this._dio);

  final Dio _dio;

  Future<List<ServiceConversation>> list({String? type}) async {
    final query = type != null ? '?type=$type' : '';
    final response =
        await _dio.get<Map<String, dynamic>>('/conversations$query');
    final data = response.data?['data'];
    if (data is! List) return [];
    return data
        .map((e) => ServiceConversation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ServiceConversation> getById(String id) async {
    final response =
        await _dio.get<Map<String, dynamic>>('/conversations/$id');
    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw StateError('Conversation not found');
    }
    return ServiceConversation.fromJson(data);
  }

  Future<ServiceConversation> create({
    required String buildingId,
    required String type,
    required String subject,
    required String body,
    String? unitId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/conversations',
      data: {
        'building_id': buildingId,
        if (unitId != null) 'unit_id': unitId,
        'type': type,
        'subject': subject,
        'body': body,
      },
    );
    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw StateError('Failed to create conversation');
    }
    return ServiceConversation.fromJson(data);
  }

  Future<void> sendMessage(String conversationId, String body) async {
    await _dio.post('/conversations/$conversationId/messages', data: {
      'body': body,
    });
  }
}
