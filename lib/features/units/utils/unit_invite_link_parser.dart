import '../../../config/deep_link_config.dart';

/// Parses a household invitation token from app / universal links.
String? parseUnitInviteTokenFromUri(Uri uri) {
  final pathToken = _tokenFromJoinUnitPath(uri.path);
  if (pathToken != null) {
    return pathToken;
  }

  if (uri.path == '/units/accept-invite') {
    final queryToken = uri.queryParameters['token']?.trim();
    if (_isValidToken(queryToken)) {
      return queryToken;
    }
  }

  return null;
}

bool isConfiguredInviteUri(Uri uri) {
  if (!DeepLinkConfig.hasInviteWebHost) {
    return uri.path.startsWith('/join/unit/') ||
        uri.path == '/units/accept-invite';
  }

  final hostMatches = uri.host.toLowerCase() ==
      DeepLinkConfig.inviteWebHost.toLowerCase();

  if (!hostMatches) {
    return false;
  }

  return uri.path.startsWith('/join/unit/') ||
      uri.path == '/units/accept-invite';
}

String? _tokenFromJoinUnitPath(String path) {
  const prefix = '/join/unit/';
  if (!path.startsWith(prefix)) {
    return null;
  }

  final token = path.substring(prefix.length).trim();
  return _isValidToken(token) ? token : null;
}

bool _isValidToken(String? token) =>
    token != null && token.length == 64;

/// Parses a household invitation token from pasted text, URLs, or QR payloads.
String? parseUnitInviteTokenFromInput(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  final uri = Uri.tryParse(trimmed);
  if (uri != null && uri.hasScheme) {
    return parseUnitInviteTokenFromUri(uri);
  }

  if (trimmed.startsWith('/join/unit/') || trimmed.startsWith('/units/accept-invite')) {
    final pathUri = Uri.parse('https://invite.local$trimmed');
    return parseUnitInviteTokenFromUri(pathUri);
  }

  if (_isValidToken(trimmed) && RegExp(r'^[a-f0-9]+$').hasMatch(trimmed)) {
    return trimmed;
  }

  return null;
}
