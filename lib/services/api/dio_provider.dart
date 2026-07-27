import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/env.dart';
import '../../core/auth_events.dart';
import '../../core/debug/auth_debug.dart';
import '../../core/constants.dart';
import '../../core/connectivity/connectivity_service.dart';
import '../../core/tenant_context.dart';
import '../../models/api_error.dart';
import '../token_storage.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

final dioProvider = Provider<Dio>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: Env.apiBaseUrl,
      connectTimeout: AppConstants.apiTimeout,
      receiveTimeout: AppConstants.apiTimeout,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await tokenStorage.readToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        final tenant = ref.read(tenantContextProvider);
        options.headers.addAll(tenant.toHeaders());
        final isAuthRelated =
            options.path.toLowerCase().contains('/auth') ||
            _hasHeader(options.headers, 'Authorization');
        if (kDebugMode) {
          if (isAuthRelated) {
            logAuthRequest(options);
          } else {
            debugPrint(
              '[DIO_TRACE_REQUEST] ${options.method} ${options.uri} '
              'auth=${_hasHeader(options.headers, 'Authorization')} '
              'building=${_hasHeader(options.headers, 'X-Building-Id')}',
            );
          }
        }
        handler.next(options);
      },
      onResponse: (response, handler) {
        ref.read(connectivityServiceProvider).markOnline();
        final req = response.requestOptions;
        final isAuthRelated =
            req.path.toLowerCase().contains('/auth') ||
            _hasHeader(req.headers, 'Authorization');
        if (kDebugMode) {
          if (isAuthRelated) {
            logAuthResponse(response);
          } else {
            debugPrint(
              '[DIO_TRACE_RESPONSE] ${req.method} ${req.uri} '
              'status=${response.statusCode} '
              'auth=${_hasHeader(req.headers, 'Authorization')} '
              'building=${_hasHeader(req.headers, 'X-Building-Id')}',
            );
          }
        }
        handler.next(response);
      },
      onError: (error, handler) async {
        if (error.response != null) {
          ref.read(connectivityServiceProvider).markOnline();
        }
        final req = error.requestOptions;
        final isAuthRelated =
            req.path.toLowerCase().contains('/auth') ||
            _hasHeader(req.headers, 'Authorization');
        if (kDebugMode) {
          if (isAuthRelated) {
            logDioException(error);
          } else {
            debugPrint(
              '[DIO_TRACE_ERROR] ${req.method} ${req.uri} '
              'status=${error.response?.statusCode} '
              'auth=${_hasHeader(req.headers, 'Authorization')} '
              'building=${_hasHeader(req.headers, 'X-Building-Id')} '
              'message=${error.message}',
            );
            if (error.response != null) {
              debugPrint(
                '[DIO_TRACE_ERROR] responseBody=${error.response?.data}',
              );
            }
          }
        }
        final hadAuthHeader = _hasHeader(
          error.requestOptions.headers,
          'Authorization',
        );
        if (error.response?.statusCode == 401 && hadAuthHeader) {
          await tokenStorage.deleteToken();
          ref.read(authEventsProvider.notifier).notifyUnauthorized();
        }
        handler.next(error);
      },
    ),
  );

  return dio;
});

bool _hasHeader(Map<String, dynamic> headers, String name) {
  final target = name.toLowerCase();
  for (final key in headers.keys) {
    if (key.toString().toLowerCase() == target) return true;
  }
  return false;
}

ApiError mapDioException(DioException error) {
  final response = error.response;
  if (response != null) {
    return ApiError.fromResponse(
      statusCode: response.statusCode,
      data: response.data,
      fallbackMessage: error.message,
    );
  }

  return ApiError(
    message: switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.sendTimeout =>
        'Connection timed out. Check your network.',
      DioExceptionType.connectionError => 'Unable to reach the server.',
      _ => error.message ?? 'Network error.',
    },
  );
}
