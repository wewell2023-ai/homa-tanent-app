import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

void log401Trace(String source, DioException error, {StackTrace? stackTrace}) {
  if (!kDebugMode) return;

  final requestOptions = error.requestOptions;
  final authExists = requestOptions.headers.containsKey('Authorization');
  final buildingExists = requestOptions.headers.containsKey('X-Building-Id');

  debugPrint(
    '[401_TRACE] source=$source '
    'method=${requestOptions.method} '
    'url=${requestOptions.uri} '
    'status=${error.response?.statusCode} '
    'auth=$authExists '
    'building=$buildingExists '
    'body=${error.response?.data}',
  );

  if (stackTrace != null) {
    debugPrintStack(stackTrace: stackTrace);
  }
}
