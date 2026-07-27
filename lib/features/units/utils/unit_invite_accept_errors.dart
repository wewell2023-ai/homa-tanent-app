import 'package:dio/dio.dart';
import '../../../core/debug/auth_debug.dart';

import '../../../models/api_error.dart';
import '../../../services/api/dio_provider.dart';

String acceptErrorMessage(Object error) {
  if (error is ApiError) return error.message;
  if (error is DioException) {
    logDioException(error);
    return mapDioException(error).message;
  }
  return error.toString();
}
