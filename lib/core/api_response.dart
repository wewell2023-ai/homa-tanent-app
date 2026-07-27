Map<String, dynamic>? apiPayload(Map<String, dynamic>? body) {
  if (body == null) return null;
  final data = body['data'];
  if (data is Map<String, dynamic>) {
    return data;
  }
  return body;
}
