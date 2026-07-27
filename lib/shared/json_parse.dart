import 'package:flutter/foundation.dart';

import '../features/onboarding/models/resident_session.dart';

/// Normalizes Laravel JSON shapes (`data`, nested `user`, root fields).
Map<String, dynamic> unwrapDataMap(dynamic json) {
  if (json is! Map<String, dynamic>) {
    throw const FormatException('Expected JSON object');
  }
  final data = json['data'];
  if (data is Map<String, dynamic>) {
    try {
      debugPrint('[unwrapDataMap] returning data map with keys=${data.keys.toList()}');
    } catch (_) {}
    return data;
  }
  try {
    debugPrint('[unwrapDataMap] returning root json with keys=${json.keys.toList()}');
  } catch (_) {}
  return json;
}

ResidentSession parseResidentSession(dynamic json) {
  final map = unwrapDataMap(json);
  try {
    debugPrint('[parseResidentSession] dataMap keys=${map.keys.toList()}');
  } catch (_) {}
  return ResidentSession.fromJson(map);
}

String? parseToken(dynamic json) {
  if (json is! Map<String, dynamic>) return null;
  final rootToken = json['token'];
  if (rootToken is String) return rootToken;

  final data = json['data'];
  if (data is Map<String, dynamic>) {
    final dataToken = data['token'];
    if (dataToken is String) return dataToken;
  }
  return null;
}
