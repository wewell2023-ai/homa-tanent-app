import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/dio_provider.dart';

final aiActionsServiceProvider = Provider<AiActionsService>((ref) {
  return AiActionsService(ref.watch(dioProvider));
});

class AiActionRecord {
  const AiActionRecord({
    required this.id,
    required this.actionType,
    required this.status,
    this.summary,
    this.result,
    this.failureReason,
  });

  final String id;
  final String actionType;
  final String status;
  final String? summary;
  final Map<String, dynamic>? result;
  final String? failureReason;

  factory AiActionRecord.fromJson(Map<String, dynamic> json) {
    return AiActionRecord(
      id: json['id'] as String? ?? '',
      actionType: json['action_type'] as String? ?? '',
      status: json['status'] as String? ?? '',
      summary: json['summary'] as String?,
      result: json['result'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['result'] as Map)
          : null,
      failureReason: json['failure_reason'] as String?,
    );
  }
}

class AiActionModerationResponse {
  const AiActionModerationResponse({required this.action});

  final AiActionRecord action;

  factory AiActionModerationResponse.fromJson(Map<String, dynamic> json) {
    final action = json['action'] as Map<String, dynamic>? ?? {};
    return AiActionModerationResponse(action: AiActionRecord.fromJson(action));
  }
}

class AiActionsService {
  AiActionsService(this._dio);

  final Dio _dio;

  Future<AiActionModerationResponse> approve(String id) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/assistant/actions/$id/approve',
    );
    return AiActionModerationResponse.fromJson(response.data ?? const {});
  }

  Future<AiActionModerationResponse> reject(String id) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/assistant/actions/$id/reject',
    );
    return AiActionModerationResponse.fromJson(response.data ?? const {});
  }
}
