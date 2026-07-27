import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

Map<String, dynamic> _normalizeHeaders(Map<dynamic, dynamic> headers) {
  final out = <String, dynamic>{};
  for (final entry in headers.entries) {
    out[entry.key.toString()] = entry.value;
  }
  return out;
}

Map<String, dynamic> maskHeaders(Map<dynamic, dynamic> headers) {
  final normalized = _normalizeHeaders(headers);
  final masked = <String, dynamic>{};
  for (final entry in normalized.entries) {
    if (entry.key.toLowerCase() == 'authorization') {
      masked[entry.key] = '***';
    } else {
      masked[entry.key] = entry.value;
    }
  }
  return masked;
}

dynamic maskData(dynamic data) {
  if (data == null) return null;
  try {
    if (data is Map) {
      final out = <String, dynamic>{};
      for (final entry in data.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        if ({
          'password',
          'id_token',
          'token',
          'access_token',
          'refresh_token',
          'authorization',
          'email',
        }.contains(key.toLowerCase())) {
          out[key] = '***';
        } else if (value is Map || value is List) {
          out[key] = maskData(value);
        } else {
          out[key] = value;
        }
      }
      return out;
    }
    if (data is List) return data.map(maskData).toList();
    // FormData and other complex types
    if (data is FormData) return '<FormData>'; // don't attempt to print
    return data;
  } catch (_) {
    return '<unserializable>';
  }
}

String _safeToString(dynamic obj) {
  try {
    if (obj == null) return 'null';
    if (obj is String) return obj;
    return jsonEncode(obj);
  } catch (_) {
    try {
      return obj.toString();
    } catch (_) {
      return '<unable to stringify>';
    }
  }
}

void logAuthRequest(RequestOptions options) {
  if (!kDebugMode) return;
  final maskedHeaders = maskHeaders(options.headers);
  final maskedBody = maskData(options.data);
  debugPrint(
    '[AUTH] REQUEST ${options.method} ${options.uri} headers=${_safeToString(maskedHeaders)} body=${_safeToString(maskedBody)}',
  );
}

void logAuthResponse(Response response) {
  if (!kDebugMode) return;
  final ro = response.requestOptions;
  final maskedReqHeaders = maskHeaders(ro.headers);
  final maskedReqBody = maskData(ro.data);
  final raw = response.data;
  final respHeaders = response.headers.map;
  debugPrint(
    '[AUTH] RESPONSE ${response.statusCode} ${ro.method} ${ro.uri} '
    'request.headers=${_safeToString(maskedReqHeaders)} request.body=${_safeToString(maskedReqBody)} '
    'response.headers=${_safeToString(respHeaders)} response.raw=${_safeToString(raw)}',
  );
}

void logDioException(DioException error, [StackTrace? stackTrace]) {
  if (!kDebugMode) return;
  final ro = error.requestOptions;
  final status = error.response?.statusCode;
  final respData = error.response?.data;
  final respHeaders = error.response?.headers?.map;
  final maskedReqHeaders = maskHeaders(ro.headers);
  final maskedReqData = maskData(ro.data);
  debugPrint(
    '[AUTH] ERROR type=${error.type} status=${status} method=${ro.method} uri=${ro.uri} exception=${error.runtimeType} message=${error.message}',
  );
  debugPrint('[AUTH] ERROR request.headers=${_safeToString(maskedReqHeaders)}');
  debugPrint('[AUTH] ERROR request.data=${_safeToString(maskedReqData)}');
  debugPrint('[AUTH] ERROR response.headers=${_safeToString(respHeaders)}');
  debugPrint('[AUTH] ERROR response.data=${_safeToString(respData)}');
  if (stackTrace != null) debugPrintStack(stackTrace: stackTrace);
}
