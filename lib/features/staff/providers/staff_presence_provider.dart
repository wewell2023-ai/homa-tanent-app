import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../services/staff_shift_service.dart';

class StaffPresenceView {
  const StaffPresenceView({
    required this.isOnShift,
    required this.statusLabel,
    this.lastActiveAt,
    this.assignedBuildingName,
  });

  final bool isOnShift;
  final String statusLabel;
  final DateTime? lastActiveAt;
  final String? assignedBuildingName;
}

final staffPresenceProvider = Provider<StaffPresenceView>((ref) {
  final shift = ref.watch(staffShiftProvider);
  final session = ref.watch(authProvider).resident;
  final building = session?.staffBuildings.firstOrNull;

  return StaffPresenceView(
    isOnShift: shift.isOnShift,
    statusLabel: shift.status.label,
    lastActiveAt: shift.lastActiveAt ?? shift.startTime,
    assignedBuildingName: building?.name,
  );
});
