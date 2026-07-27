/// Coerces API values that may be int or String (e.g. Laravel bigint ids) to String.
String jsonString(dynamic value) {
  if (value == null) {
    throw FormatException('Expected non-null string-compatible value');
  }
  return value.toString();
}

String? jsonStringOrNull(dynamic value) {
  if (value == null) return null;
  return value.toString();
}

/// Laravel backed enums may serialize as plain strings or `{ "value": "..." }`.
String jsonEnumString(dynamic value, {String fallback = ''}) {
  if (value is String && value.isNotEmpty) return value;
  if (value is Map && value['value'] is String) {
    return value['value'] as String;
  }
  if (value != null) {
    final asString = value.toString();
    if (asString.isNotEmpty) return asString;
  }
  return fallback;
}
