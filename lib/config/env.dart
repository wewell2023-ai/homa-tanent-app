import 'api_config.dart';
import 'app_environment.dart';

/// Backwards-compatible facade for environment access.
abstract final class Env {
  static bool get allowInsecureDevelopmentApi =>
      AppEnvironment.current.allowInsecureDevelopmentApi;

  static String get apiBaseUrl => ApiConfig.current.baseUrl;

  static String validateApiBaseUrl(
    String raw, {
    bool allowInsecure = false,
    bool releaseMode = false,
    bool profileMode = false,
  }) => ApiConfig.validateApiBaseUrl(
    raw,
    allowInsecure: allowInsecure,
    releaseMode: releaseMode,
    profileMode: profileMode,
  );
}
