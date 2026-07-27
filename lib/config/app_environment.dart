import 'package:flutter/foundation.dart';

enum AppBuildMode { debug, profile, release }

class AppEnvironment {
  const AppEnvironment({
    required this.buildMode,
    required this.apiBaseUrlDefine,
    required this.allowInsecureDevelopmentApi,
  });

  static const String apiBaseUrlDefineKey = 'API_BASE_URL';
  static const String allowInsecureDevelopmentApiKey =
      'ALLOW_INSECURE_DEVELOPMENT_API';

  static final AppEnvironment current = AppEnvironment(
    buildMode: switch ((kReleaseMode, kProfileMode)) {
      (true, _) => AppBuildMode.release,
      (false, true) => AppBuildMode.profile,
      _ => AppBuildMode.debug,
    },
    apiBaseUrlDefine: const String.fromEnvironment(
      apiBaseUrlDefineKey,
      defaultValue: '',
    ),
    allowInsecureDevelopmentApi: const bool.fromEnvironment(
      allowInsecureDevelopmentApiKey,
      defaultValue: false,
    ),
  );

  final AppBuildMode buildMode;
  final String apiBaseUrlDefine;
  final bool allowInsecureDevelopmentApi;

  bool get isDebug => buildMode == AppBuildMode.debug;
  bool get isProfile => buildMode == AppBuildMode.profile;
  bool get isRelease => buildMode == AppBuildMode.release;
}
