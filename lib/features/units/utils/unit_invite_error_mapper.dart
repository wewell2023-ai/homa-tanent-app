import 'package:dio/dio.dart';
import '../../../core/debug/auth_debug.dart';

import '../../../models/api_error.dart';
import '../../../services/api/dio_provider.dart';
import 'unit_invite_accept_errors.dart';

const String tenantReplacementInviteMessage =
    "This unit already has an active resident. The new tenant's start date must be after the current occupancy ends, or a building manager must approve an early replacement.";

bool isTenantReplacementInviteError(Object error) {
  final text = _tenantReplacementErrorText(error);
  if (text.isEmpty) {
    return false;
  }

  final normalized = text.toLowerCase();
  return normalized.contains('active resident') ||
      normalized.contains('current occupancy') ||
      normalized.contains('early replacement') ||
      (normalized.contains('new tenant') &&
          normalized.contains('start date')) ||
      (normalized.contains('must be after') &&
          normalized.contains('occupancy') &&
          normalized.contains('end'));
}

String tenantInviteErrorMessage(Object error) {
  if (isTenantReplacementInviteError(error)) {
    return tenantReplacementInviteMessage;
  }

  return acceptErrorMessage(error);
}

String _tenantReplacementErrorText(Object error) {
  if (error is ApiError) {
    final buffer = StringBuffer(error.message);
    for (final values in error.fieldErrors.values) {
      for (final value in values) {
        buffer.write(' ');
        buffer.write(value);
      }
    }
    return buffer.toString();
  }

  if (error is Exception) {
    final apiError = mapDioExceptionIfPossible(error);
    if (apiError != null) {
      final buffer = StringBuffer(apiError.message);
      for (final values in apiError.fieldErrors.values) {
        for (final value in values) {
          buffer.write(' ');
          buffer.write(value);
        }
      }
      return buffer.toString();
    }
  }

  return error.toString();
}

ApiError? mapDioExceptionIfPossible(Object error) {
  if (error is DioException) {
    logDioException(error);
    return mapDioException(error);
  }
  return null;
}
