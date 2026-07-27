import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/resident_calendar_reminder.dart';

class ResidentCalendarReminderStorage {
  static const _prefix = 'resident_calendar_reminders';

  String _key({required String userId, required String buildingId}) {
    return '$_prefix:$userId:$buildingId';
  }

  Future<List<ResidentCalendarReminder>> read({
    required String userId,
    required String buildingId,
  }) async {
    if (userId.isEmpty || buildingId.isEmpty) return const [];
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(
      _key(userId: userId, buildingId: buildingId),
    );
    if (raw == null || raw.isEmpty) return const [];
    return raw
        .map(ResidentCalendarReminder.fromStorageString)
        .whereType<ResidentCalendarReminder>()
        .toList();
  }

  Future<void> write({
    required String userId,
    required String buildingId,
    required List<ResidentCalendarReminder> reminders,
  }) async {
    if (userId.isEmpty || buildingId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key(userId: userId, buildingId: buildingId),
      reminders.map((reminder) => jsonEncode(reminder.toJson())).toList(),
    );
  }
}
