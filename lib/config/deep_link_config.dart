/// Deep link / Universal Link configuration via `--dart-define`.
abstract final class DeepLinkConfig {
  /// Hostname configured for household invitation links, e.g. `invite.example.com`.
  static const String inviteWebHost = String.fromEnvironment(
    'INVITE_WEB_HOST',
    defaultValue: 'myhoma.ca',
  );

  static const String iosAppStoreUrl = String.fromEnvironment(
    'IOS_APP_STORE_URL',
    defaultValue: '',
  );

  static const String androidPlayStoreUrl = String.fromEnvironment(
    'ANDROID_PLAY_STORE_URL',
    defaultValue: '',
  );

  static bool get hasInviteWebHost => inviteWebHost.isNotEmpty;
}
