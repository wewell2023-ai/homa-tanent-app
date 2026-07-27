import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/dio_provider.dart';

final pushApiServiceProvider = Provider<PushApiService>((ref) {
  return PushApiService(ref.watch(dioProvider));
});

class PushNotificationSettings {
  const PushNotificationSettings({
    required this.pushEnabled,
    required this.maintenanceUpdates,
    required this.announcements,
    required this.reservations,
    required this.householdUpdates,
    required this.securityAlerts,
    required this.emailMaintenance,
    required this.emailAnnouncements,
    required this.emailReservations,
    required this.emailHousehold,
    required this.emailSecurity,
  });

  final bool pushEnabled;
  final bool maintenanceUpdates;
  final bool announcements;
  final bool reservations;
  final bool householdUpdates;
  final bool securityAlerts;
  final bool emailMaintenance;
  final bool emailAnnouncements;
  final bool emailReservations;
  final bool emailHousehold;
  final bool emailSecurity;

  factory PushNotificationSettings.fromJson(Map<String, dynamic> json) {
    return PushNotificationSettings(
      pushEnabled: json['push_enabled'] as bool? ?? true,
      maintenanceUpdates: json['maintenance_updates'] as bool? ?? true,
      announcements: json['announcements'] as bool? ?? true,
      reservations: json['reservations'] as bool? ?? true,
      householdUpdates: json['household_updates'] as bool? ?? true,
      securityAlerts: json['security_alerts'] as bool? ?? true,
      emailMaintenance: json['email_maintenance'] as bool? ?? false,
      emailAnnouncements: json['email_announcements'] as bool? ?? false,
      emailReservations: json['email_reservations'] as bool? ?? false,
      emailHousehold: json['email_household'] as bool? ?? false,
      emailSecurity: json['email_security'] as bool? ?? false,
    );
  }

  PushNotificationSettings copyWith({
    bool? pushEnabled,
    bool? maintenanceUpdates,
    bool? announcements,
    bool? reservations,
    bool? householdUpdates,
    bool? securityAlerts,
    bool? emailMaintenance,
    bool? emailAnnouncements,
    bool? emailReservations,
    bool? emailHousehold,
    bool? emailSecurity,
  }) {
    return PushNotificationSettings(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      maintenanceUpdates: maintenanceUpdates ?? this.maintenanceUpdates,
      announcements: announcements ?? this.announcements,
      reservations: reservations ?? this.reservations,
      householdUpdates: householdUpdates ?? this.householdUpdates,
      securityAlerts: securityAlerts ?? this.securityAlerts,
      emailMaintenance: emailMaintenance ?? this.emailMaintenance,
      emailAnnouncements: emailAnnouncements ?? this.emailAnnouncements,
      emailReservations: emailReservations ?? this.emailReservations,
      emailHousehold: emailHousehold ?? this.emailHousehold,
      emailSecurity: emailSecurity ?? this.emailSecurity,
    );
  }

  Map<String, dynamic> toJson() => {
        'push_enabled': pushEnabled,
        'maintenance_updates': maintenanceUpdates,
        'announcements': announcements,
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

class PushApiService {
  PushApiService(this._dio);

  final Dio _dio;

  Future<void> registerToken(String token, {String? deviceName}) async {
    await _dio.post<void>(
      '/push/register-token',
      data: {
        'token': token,
        'platform': Platform.isIOS ? 'ios' : 'android',
        if (deviceName != null && deviceName.isNotEmpty)
          'device_name': deviceName,
      },
    );
  }

  Future<void> removeToken(String token) async {
    await _dio.post<void>(
      '/push/remove-token',
      data: {'token': token},
    );
  }

  Future<PushNotificationSettings> fetchSettings() async {
    final response = await _dio.get<Map<String, dynamic>>('/push/settings');
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return PushNotificationSettings.fromJson(data);
    }
    return const PushNotificationSettings(
      pushEnabled: true,
      maintenanceUpdates: true,
      announcements: true,
      reservations: true,
      householdUpdates: true,
      securityAlerts: true,
      emailMaintenance: false,
      emailAnnouncements: false,
      emailReservations: false,
      emailHousehold: false,
      emailSecurity: false,
    );
  }

  Future<PushNotificationSettings> updateSettings(
    PushNotificationSettings settings,
  ) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/push/settings',
      data: settings.toJson(),
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return PushNotificationSettings.fromJson(data);
    }
    return settings;
  }
}
