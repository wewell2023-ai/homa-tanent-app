/// Set via `--dart-define=FIREBASE_ENABLED=true` after Firebase project setup.
abstract final class PushConfig {
  static const bool enabled = bool.fromEnvironment(
    'FIREBASE_ENABLED',
    defaultValue: false,
  );
}
