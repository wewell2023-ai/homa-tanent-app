import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api_response.dart';
import '../../../../core/debug/trace_401.dart';
import '../../../../core/debug/auth_debug.dart';
import '../../../../services/api/dio_provider.dart';
import 'local_knowledge_models.dart';

final localKnowledgeApiClientProvider = Provider<LocalKnowledgeApiClient>((
  ref,
) {
  return LocalKnowledgeApiClient(ref.watch(dioProvider));
});

class LocalKnowledgeApiClient {
  LocalKnowledgeApiClient(this._dio);

  final Dio _dio;

  Future<LocalKnowledgePack> fetchPack({
    String? buildingId,
    DateTime? since,
    bool includeEmbeddings = false,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/ai/local-knowledge-pack',
        queryParameters: {
          if (buildingId != null && buildingId.isNotEmpty)
            'building_id': buildingId,
          if (since != null) 'since': since.toIso8601String(),
          'include_embeddings': includeEmbeddings,
        },
      );
      final payload = apiPayload(response.data) ?? response.data ?? const {};
      return LocalKnowledgePack.fromJson(Map<String, dynamic>.from(payload));
    } on DioException catch (error, stackTrace) {
      logDioException(error, stackTrace);
      log401Trace(
        'LocalKnowledgeApiClient.fetchPack',
        error,
        stackTrace: stackTrace,
      );
      throw LocalKnowledgeApiException.fromDioException(error);
    }
  }
}

class LocalKnowledgeApiException implements Exception {
  const LocalKnowledgeApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  factory LocalKnowledgeApiException.fromDioException(DioException error) {
    final statusCode = error.response?.statusCode;
    final message = switch (statusCode) {
      401 => 'Authentication is required to sync the local knowledge pack.',
      403 => 'You do not have access to this building.',
      404 => 'The selected building was not found.',
      422 => 'The local knowledge pack request was invalid.',
      500 ||
      502 ||
      503 ||
      504 => 'The local knowledge pack endpoint is unavailable.',
      _ => error.message ?? 'Unable to load the local knowledge pack.',
    };

    return LocalKnowledgeApiException(message, statusCode: statusCode);
  }

  @override
  String toString() => 'LocalKnowledgeApiException($message)';
}
