/// Extracts a building join slug from plain text or QR/deep-link URLs.
String? parseJoinSlug(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  if (trimmed.contains('://') || trimmed.startsWith('/')) {
    try {
      final uri = trimmed.contains('://')
          ? Uri.parse(trimmed)
          : Uri.parse('https://app.local$trimmed');
      final segments =
          uri.pathSegments.where((segment) => segment.isNotEmpty).toList();

      final joinIndex = segments.indexOf('join');
      if (joinIndex >= 0 && joinIndex + 1 < segments.length) {
        return segments[joinIndex + 1];
      }

      if (segments.isNotEmpty) {
        return segments.last;
      }
    } catch (_) {
      return null;
    }
  }

  return trimmed;
}
