import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/communication/communication_preferences_service.dart';
import '../../../services/push/push_api_service.dart';

final communicationPreferencesProvider =
    FutureProvider.autoDispose<CommunicationPreferences>((ref) async {
  return ref.read(communicationPreferencesServiceProvider).fetch();
});

/// Legacy provider — resolves unified preferences (same backend truth).
final pushSettingsProvider = communicationPreferencesProvider;

/// @deprecated Use [communicationPreferencesProvider].
final legacyPushSettingsProvider =
    FutureProvider.autoDispose<PushNotificationSettings>((ref) async {
  return ref.read(pushApiServiceProvider).fetchSettings();
});
