/// Parses QR payloads for building assets (`asset:{token}`).
String? parseAssetQrToken(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  const prefix = 'asset:';
  if (trimmed.startsWith(prefix)) {
    final token = trimmed.substring(prefix.length).trim();
    return token.isEmpty ? null : token;
  }

  final uri = Uri.tryParse(trimmed);
  if (uri != null) {
    final token = uri.queryParameters['token'];
    if (token != null && token.isNotEmpty) return token;
    final segments = uri.pathSegments;
    if (segments.length >= 2 && segments[segments.length - 2] == 'assets') {
      return segments.last;
    }
  }

  return null;
}
