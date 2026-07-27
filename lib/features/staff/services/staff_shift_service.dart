import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../analytics/staff_analytics.dart';
import '../models/staff_shift_state.dart';
import '../offline/staff_field_storage.dart';
import 'staff_performance_service.dart';
import 'staff_presence_service.dart';

final staffShiftProvider =
    NotifierProvider<StaffShiftNotifier, StaffShiftRecord>(StaffShiftNotifier.new);

class StaffShiftNotifier extends Notifier<StaffShiftRecord> {
  @override
  StaffShiftRecord build() {
    Future.microtask(_hydrate);
    return const StaffShiftRecord(status: StaffShiftStatus.offDuty);
  }

  Future<void> _hydrate() async {
    state = await ref.read(staffFieldStorageProvider).readShift();
  }

  Future<void> startShift() async {
    final now = DateTime.now();
    state = StaffShiftRecord(
      status: StaffShiftStatus.onShift,
      startTime: now,
      lastActiveAt: now,
    );
    await _persist();
    StaffAnalytics.shiftStarted();
  }

  Future<void> startBreak() async {
    if (!state.isOnShift) return;
    state = state.copyWith(
      status: StaffShiftStatus.onBreak,
      breakTime: DateTime.now(),
      lastActiveAt: DateTime.now(),
    );
    await _persist();
    StaffAnalytics.shiftBreakStarted();
  }

  Future<void> resumeFromBreak() async {
    if (state.status != StaffShiftStatus.onBreak) return;
    state = state.copyWith(
      status: StaffShiftStatus.onShift,
      lastActiveAt: DateTime.now(),
    );
    await _persist();
    StaffAnalytics.shiftResumed();
  }

  Future<void> endShift() async {
    final end = DateTime.now();
    final hours = state.startTime == null
        ? 0.0
        : end.difference(state.startTime!).inMinutes / 60.0;
    state = state.copyWith(
      status: StaffShiftStatus.ended,
      endTime: end,
      lastActiveAt: end,
    );
    await _persist();
    StaffAnalytics.shiftEnded(hours: hours);
    await ref.read(staffPerformanceServiceProvider).addShiftHours(hours);
    state = const StaffShiftRecord(status: StaffShiftStatus.offDuty);
    await _persist();
  }

  Future<void> touchActive() async {
    if (!state.isOnShift) return;
    state = state.copyWith(lastActiveAt: DateTime.now());
    await _persist();
  }

  Future<void> _persist() async {
    await ref.read(staffFieldStorageProvider).writeShift(state);
    await ref.read(staffPresenceServiceProvider).syncFromShift(state);
  }
}
