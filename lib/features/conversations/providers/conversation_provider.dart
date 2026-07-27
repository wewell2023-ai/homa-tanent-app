import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dio/dio.dart';

import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../models/service_conversation.dart';
import '../services/conversation_service.dart';

final conversationsByTypeProvider = FutureProvider.autoDispose
    .family<List<ServiceConversation>, String?>((ref, type) async {
      try {
        return await ref.watch(conversationServiceProvider).list(type: type);
      } on DioException catch (error, stackTrace) {
        logDioException(error, stackTrace);
        log401Trace(
          'conversationsByTypeProvider',
          error,
          stackTrace: stackTrace,
        );
        rethrow;
      }
    });

final conversationDetailProvider = FutureProvider.autoDispose
    .family<ServiceConversation, String>((ref, id) async {
      try {
        return await ref.watch(conversationServiceProvider).getById(id);
      } on DioException catch (error, stackTrace) {
        logDioException(error, stackTrace);
        log401Trace(
          'conversationDetailProvider',
          error,
          stackTrace: stackTrace,
        );
        rethrow;
      }
    });
