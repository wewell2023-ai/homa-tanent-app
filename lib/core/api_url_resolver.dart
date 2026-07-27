import '../config/env.dart';

abstract final class ApiUrlResolver {
  static String get apiOrigin {
    final base = Env.apiBaseUrl;
    if (base.endsWith('/api/v1')) {
      return base.substring(0, base.length - '/api/v1'.length);
    }
    if (base.endsWith('/api/v1/')) {
      return base.substring(0, base.length - '/api/v1/'.length);
    }
    return base;
  }

  static String? resolvePublicUrl(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      final uri = Uri.tryParse(raw);
      if (uri != null &&
          (uri.host == 'localhost' || uri.host == '127.0.0.1') &&
          uri.path.startsWith('/storage/')) {
        return '$apiOrigin${uri.path}';
      }
      return raw;
    }
    if (raw.startsWith('//')) {
      return 'https:$raw';
    }

    final path = raw.startsWith('/') ? raw : '/$raw';
    if (path.startsWith('/storage/')) {
      return '$apiOrigin$path';
    }

    return '$apiOrigin/storage/$raw';
  }
}
