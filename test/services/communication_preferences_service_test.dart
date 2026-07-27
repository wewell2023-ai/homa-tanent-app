import 'package:building_management_app/services/communication/communication_preferences_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CommunicationPreferences maps unified API payload', () {
    final prefs = CommunicationPreferences.fromJson({
      'push_enabled': false,
      'in_app_enabled': true,
      'announcements_enabled': true,
      'conversations_enabled': false,
      'maintenance_updates': true,
      'work_orders_enabled': true,
      'visitors_enabled': false,
      'reservations': true,
      'household_updates': false,
      'security_alerts': true,
    });

    expect(prefs.pushEnabled, isFalse);
    expect(prefs.inAppEnabled, isTrue);
    expect(prefs.conversationsEnabled, isFalse);
    expect(prefs.visitorsEnabled, isFalse);

    final payload = prefs.toNotificationPreferencesPayload();
    expect(payload['push_enabled'], isFalse);
    expect(payload['conversations_enabled'], isFalse);
  });

  test('CommunicationPreferences falls back to legacy keys', () {
    final prefs = CommunicationPreferences.fromJson({
      'push_enabled': true,
      'announcements': false,
      'conversations': true,
    });

    expect(prefs.announcementsEnabled, isFalse);
    expect(prefs.conversationsEnabled, isTrue);
  });
}
