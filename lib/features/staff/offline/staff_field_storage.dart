import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/staff_field_note.dart';
import '../models/staff_local_photo.dart';
import '../models/staff_performance_metrics.dart';
import '../models/staff_shift_state.dart';
import 'pending_action_models.dart';

final staffFieldStorageProvider = Provider<StaffFieldStorage>((ref) {
  return StaffFieldStorage();
});

class StaffFieldStorage {
  static const _photosKey = 'staff_local_photos_v1';
  static const _notesKey = 'staff_field_notes_v1';
  static const _shiftKey = 'staff_shift_v1';
  static const _performanceKey = 'staff_performance_v1';
  static const _pendingKey = 'staff_pending_actions_v1';

  Future<List<StaffLocalPhoto>> readPhotos() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_photosKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => StaffLocalPhoto.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> writePhotos(List<StaffLocalPhoto> photos) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _photosKey,
      jsonEncode(photos.map((p) => p.toJson()).toList()),
    );
  }

  Future<List<StaffFieldNote>> readNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_notesKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => StaffFieldNote.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> writeNotes(List<StaffFieldNote> notes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _notesKey,
      jsonEncode(notes.map((n) => n.toJson()).toList()),
    );
  }

  Future<StaffShiftRecord> readShift() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_shiftKey);
    if (raw == null) {
      return const StaffShiftRecord(status: StaffShiftStatus.offDuty);
    }
    return StaffShiftRecord.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> writeShift(StaffShiftRecord shift) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_shiftKey, jsonEncode(shift.toJson()));
  }

  Future<StaffPerformanceMetrics> readPerformance() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_performanceKey);
    if (raw == null) return const StaffPerformanceMetrics();
    return StaffPerformanceMetrics.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  }

  Future<void> writePerformance(StaffPerformanceMetrics metrics) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_performanceKey, jsonEncode(metrics.toJson()));
  }

  Future<List<PendingStaffAction>> readPendingActions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pendingKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => PendingStaffAction.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> writePendingActions(List<PendingStaffAction> actions) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _pendingKey,
      jsonEncode(actions.map((a) => a.toJson()).toList()),
    );
  }
}
