import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';

import '../models/api_error.dart';
import '../routes/route_paths.dart';
import '../services/api/dio_provider.dart' show mapDioException;
import './debug/auth_debug.dart';

extension ApiErrorResilience on ApiError {
  bool get isUnauthorized => statusCode == 401;

  bool get isNotFound => statusCode == 404;

  bool get isForbidden => statusCode == 403;

  bool get isStaleOrGone => isNotFound || isForbidden;
}

ApiError apiErrorFrom(Object error) {
  if (error is DioException) {
    logDioException(error);
    return mapDioException(error);
  }
  if (error is ApiError) {
    return error;
  }
  return ApiError(message: error.toString());
}

void navigateToResourceUnavailable(
  GoRouter router, {
  String? path,
  String? reason,
}) {
  router.go(
    RoutePaths.resourceUnavailable,
    extra: {
      if (path != null) 'path': path,
      if (reason != null) 'reason': reason,
    },
  );
}
