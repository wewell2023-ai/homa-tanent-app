import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'auth_debug.dart';

void log401UiTrace(String source, Object error, {StackTrace? stackTrace}) {
  if (!kDebugMode) return;

  if (error is DioException) {
    logDioException(error, stackTrace);
    final requestOptions = error.requestOptions;
    debugPrint(
      '[401_TRACE_UI] source=$source '
      'method=${requestOptions.method} '
      'url=${requestOptions.uri} '
      'status=${error.response?.statusCode} '
      'auth=${requestOptions.headers.containsKey('Authorization')} '
      'building=${requestOptions.headers.containsKey('X-Building-Id')} '
      'body=${error.response?.data}',
    );
  } else {
    debugPrint(
      '[401_TRACE_UI] source=$source '
      'exception=${error.runtimeType} '
      'details=$error',
    );
  }

  if (stackTrace != null) {
    debugPrintStack(stackTrace: stackTrace);
  }
}
