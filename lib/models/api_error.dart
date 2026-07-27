import 'package:freezed_annotation/freezed_annotation.dart';

part 'api_error.freezed.dart';

@freezed
abstract class ApiError with _$ApiError {
  const factory ApiError({
    required String message,
    int? statusCode,
    @Default({}) Map<String, List<String>> fieldErrors,
  }) = _ApiError;

  const ApiError._();

  factory ApiError.fromResponse({
    required int? statusCode,
    dynamic data,
    String? fallbackMessage,
  }) {
    var message = fallbackMessage ?? 'Something went wrong.';
    final fieldErrors = <String, List<String>>{};

    if (data is Map<String, dynamic>) {
      final rawMessage = data['message'];
      if (rawMessage is String && rawMessage.isNotEmpty) {
        message = rawMessage;
      }

      final errors = data['errors'];
      if (errors is Map<String, dynamic>) {
        for (final entry in errors.entries) {
          final value = entry.value;
          if (value is List) {
            fieldErrors[entry.key] =
                value.map((e) => e.toString()).toList(growable: false);
          } else if (value != null) {
            fieldErrors[entry.key] = [value.toString()];
          }
        }
      }
    }

    return ApiError(
      message: message,
      statusCode: statusCode,
      fieldErrors: fieldErrors,
    );
  }
}
