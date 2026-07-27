import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/dio_provider.dart';

final communicationPreferencesServiceProvider =
    Provider<CommunicationPreferencesService>((ref) {
  return CommunicationPreferencesService(ref.watch(dioProvider));
});

class CommunicationPreferences {
  const CommunicationPreferences({
    required this.pushEnabled,
    required this.inAppEnabled,
    required this.announcementsEnabled,
    required this.conversationsEnabled,
    required this.maintenanceUpdates,
    required this.workOrdersEnabled,
    required this.visitorsEnabled,
    required this.reservations,
    required this.householdUpdates,
    required this.inspectionsEnabled,
    required this.complianceEnabled,
    required this.lostFoundEnabled,
    required this.securityAlerts,
    required this.emailMaintenance,
    required this.emailAnnouncements,
    required this.emailReservations,
    required this.emailHousehold,
    required this.emailSecurity,
  });

  final bool pushEnabled;
  final bool inAppEnabled;
  final bool announcementsEnabled;
  final bool conversationsEnabled;
  final bool maintenanceUpdates;
  final bool workOrdersEnabled;
  final bool visitorsEnabled;
  final bool reservations;
  final bool householdUpdates;
  final bool inspectionsEnabled;
  final bool complianceEnabled;
  final bool lostFoundEnabled;
  final bool securityAlerts;
  final bool emailMaintenance;
  final bool emailAnnouncements;
  final bool emailReservations;
  final bool emailHousehold;
  final bool emailSecurity;

  factory CommunicationPreferences.fromJson(Map<String, dynamic> json) {
    return CommunicationPreferences(
      pushEnabled: json['push_enabled'] as bool? ?? true,
      inAppEnabled: json['in_app_enabled'] as bool? ?? true,
      announcementsEnabled: json['announcements_enabled'] as bool? ??
          json['announcements'] as bool? ??
          true,
      conversationsEnabled: json['conversations_enabled'] as bool? ??
          json['conversations'] as bool? ??
          true,
      maintenanceUpdates: json['maintenance_updates'] as bool? ?? true,
      workOrdersEnabled: json['work_orders_enabled'] as bool? ?? true,
      visitorsEnabled: json['visitors_enabled'] as bool? ?? true,
      reservations: json['reservations'] as bool? ?? true,
      householdUpdates: json['household_updates'] as bool? ?? true,
      inspectionsEnabled: json['inspections_enabled'] as bool? ?? true,
      complianceEnabled: json['compliance_enabled'] as bool? ?? true,
      lostFoundEnabled: json['lost_found_enabled'] as bool? ?? true,
      securityAlerts: json['security_alerts'] as bool? ?? true,
      emailMaintenance: json['email_maintenance'] as bool? ?? false,
      emailAnnouncements: json['email_announcements'] as bool? ?? false,
      emailReservations: json['email_reservations'] as bool? ?? false,
      emailHousehold: json['email_household'] as bool? ?? false,
      emailSecurity: json['email_security'] as bool? ?? false,
    );
  }

  CommunicationPreferences copyWith({
    bool? pushEnabled,
    bool? inAppEnabled,
    bool? announcementsEnabled,
    bool? conversationsEnabled,
    bool? maintenanceUpdates,
    bool? workOrdersEnabled,
    bool? visitorsEnabled,
    bool? reservations,
    bool? householdUpdates,
    bool? inspectionsEnabled,
    bool? complianceEnabled,
    bool? lostFoundEnabled,
    bool? securityAlerts,
    bool? emailMaintenance,
    bool? emailAnnouncements,
    bool? emailReservations,
    bool? emailHousehold,
    bool? emailSecurity,
  }) {
    return CommunicationPreferences(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      inAppEnabled: inAppEnabled ?? this.inAppEnabled,
      announcementsEnabled: announcementsEnabled ?? this.announcementsEnabled,
      conversationsEnabled: conversationsEnabled ?? this.conversationsEnabled,
      maintenanceUpdates: maintenanceUpdates ?? this.maintenanceUpdates,
      workOrdersEnabled: workOrdersEnabled ?? this.workOrdersEnabled,
      visitorsEnabled: visitorsEnabled ?? this.visitorsEnabled,
      reservations: reservations ?? this.reservations,
      householdUpdates: householdUpdates ?? this.householdUpdates,
      inspectionsEnabled: inspectionsEnabled ?? this.inspectionsEnabled,
      complianceEnabled: complianceEnabled ?? this.complianceEnabled,
      lostFoundEnabled: lostFoundEnabled ?? this.lostFoundEnabled,
      securityAlerts: securityAlerts ?? this.securityAlerts,
      emailMaintenance: emailMaintenance ?? this.emailMaintenance,
      emailAnnouncements: emailAnnouncements ?? this.emailAnnouncements,
      emailReservations: emailReservations ?? this.emailReservations,
      emailHousehold: emailHousehold ?? this.emailHousehold,
      emailSecurity: emailSecurity ?? this.emailSecurity,
    );
  }

  Map<String, dynamic> toNotificationPreferencesPayload() => {
        'push_enabled': pushEnabled,
        'in_app_enabled': inAppEnabled,
        'announcements_enabled': announcementsEnabled,
        'conversations_enabled': conversationsEnabled,
        'work_orders_enabled': workOrdersEnabled,
        'visitors_enabled': visitorsEnabled,
        'inspections_enabled': inspectionsEnabled,
        'compliance_enabled': complianceEnabled,
        'lost_found_enabled': lostFoundEnabled,
      };

  Map<String, dynamic> toPushSettingsPayload() => {
        'push_enabled': pushEnabled,
        'in_app_enabled': inAppEnabled,
        'announcements': announcementsEnabled,
        'conversations': conversationsEnabled,
        'maintenance_updates': maintenanceUpdates,
        'work_orders_enabled': workOrdersEnabled,
        'announcements_enabled': announcementsEnabled,
        'conversations_enabled': conversationsEnabled,
        'visitors_enabled': visitorsEnabled,
        'lost_found_enabled': lostFoundEnabled,
        'reservations': reservations,
        'household_updates': householdUpdates,
        'security_alerts': securityAlerts,
        'email_maintenance': emailMaintenance,
        'email_announcements': emailAnnouncements,
        'email_reservations': emailReservations,
        'email_household': emailHousehold,
        'email_security': emailSecurity,
      };
}

class CommunicationPreferencesService {
  CommunicationPreferencesService(this._dio);

  final Dio _dio;

  Future<CommunicationPreferences> fetch() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/notification-preferences');
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return CommunicationPreferences.fromJson(data);
    }

    final legacy =
        await _dio.get<Map<String, dynamic>>('/push/settings');
    final legacyData = legacy.data?['data'];
    if (legacyData is Map<String, dynamic>) {
      return CommunicationPreferences.fromJson(legacyData);
    }

    throw StateError('Unable to load communication preferences');
  }

  Future<CommunicationPreferences> save(
    CommunicationPreferences preferences,
  ) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/notification-preferences',
      data: preferences.toNotificationPreferencesPayload(),
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      final saved = CommunicationPreferences.fromJson(data);
      await _dio.patch<Map<String, dynamic>>(
        '/push/settings',
        data: preferences.toPushSettingsPayload(),
      );
      return saved;
    }

    final patchResponse = await _dio.patch<Map<String, dynamic>>(
      '/push/settings',
      data: preferences.toPushSettingsPayload(),
    );
    final patchData = patchResponse.data?['data'];
    if (patchData is Map<String, dynamic>) {
      return CommunicationPreferences.fromJson(patchData);
    }

    return preferences;
  }
}
