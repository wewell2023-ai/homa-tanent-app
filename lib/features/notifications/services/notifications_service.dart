import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';

final notificationsServiceProvider = Provider<NotificationsService>((ref) {
  return NotificationsService(ref.watch(dioProvider));
});

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    this.deepLink,
    this.createdAt,
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final bool isRead;
  final String? deepLink;
  final String? createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id']?.toString() ?? '',
      type: json['type'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      isRead: json['is_read'] as bool? ?? false,
      deepLink: json['deep_link'] as String?,
      createdAt: json['created_at'] as String?,
    );
  }
}

class NotificationsService {
  NotificationsService(this._dio);

  final Dio _dio;

  Future<List<AppNotification>> fetchNotifications({bool unreadOnly = false}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/notifications',
      queryParameters: unreadOnly ? {'unread': 1} : null,
    );
    final data = response.data?['data'];
    if (data is List) {
      return data
          .cast<Map<String, dynamic>>()
          .map(AppNotification.fromJson)
          .toList();
    }
    return const [];
  }

  Future<int> unreadCount() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/notifications/unread-count');
    return response.data?['data']?['count'] as int? ??
        response.data?['count'] as int? ??
        0;
  }

  Future<void> markAsRead(String id) async {
    await _dio.post<void>('/notifications/$id/read');
  }

  Future<void> markAllAsRead() async {
    await _dio.post<void>('/notifications/read-all');
  }
}
