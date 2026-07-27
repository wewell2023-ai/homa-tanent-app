import 'app_environment.dart';

class ResolvedApiConfig {
  const ResolvedApiConfig({
    required this.baseUrl,
    required this.usedProductionDefault,
  });

  final String baseUrl;
  final bool usedProductionDefault;
}

abstract final class ApiConfig {
  static const String productionBaseUrl =
      'https://management-api.myhoma.ca/api/v1';

  static final ResolvedApiConfig current = resolve(AppEnvironment.current);

  static ResolvedApiConfig resolve(AppEnvironment environment) {
    final configuredBaseUrl = environment.apiBaseUrlDefine.trim();
    if (configuredBaseUrl.isNotEmpty) {
      return ResolvedApiConfig(
        baseUrl: validateApiBaseUrl(
          configuredBaseUrl,
          allowInsecure: environment.allowInsecureDevelopmentApi,
          releaseMode: environment.isRelease,
          profileMode: environment.isProfile,
        ),
        usedProductionDefault: false,
      );
    }

    if (environment.isDebug) {
      throw StateError(
        'API_BASE_URL is required in debug builds. '
        'Pass --dart-define=${AppEnvironment.apiBaseUrlDefineKey}=...',
      );
    }

    return ResolvedApiConfig(
      baseUrl: validateApiBaseUrl(
        productionBaseUrl,
      ),
      usedProductionDefault: true,
    );
  }

  static String validateApiBaseUrl(
    String raw, {
    bool allowInsecure = false,
    bool releaseMode = false,
    bool profileMode = false,
  }) {
    final value = raw.trim().replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(value);
    if (value.isEmpty || uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw StateError('API_BASE_URL must be a complete API URL.');
    }

    final host = uri.host.toLowerCase();
    final isPrivateHost =
        host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '::1' ||
        host == '10.0.2.2' ||
        host == '10.0.3.2' ||
        host.startsWith('192.168.') ||
        host.startsWith('10.') ||
        host.startsWith('172.16.') ||
        host.startsWith('172.17.') ||
        host.startsWith('172.18.') ||
        host.startsWith('172.19.') ||
        host.startsWith('172.2') ||
        host.startsWith('172.30.') ||
        host.startsWith('172.31.');

    final isRawIp = uri.host.replaceAll('.', '').runes.every(
      (rune) => rune >= 48 && rune <= 57,
    );
    final insecureEndpoint = uri.scheme != 'https' || isRawIp || isPrivateHost;
    if (insecureEndpoint && (!allowInsecure || releaseMode || profileMode)) {
      throw StateError(
        'Insecure development API requires '
        '--dart-define=${AppEnvironment.allowInsecureDevelopmentApiKey}=true '
        'in debug only. Release/profile builds require HTTPS.',
      );
    }

    return value;
  }
}
