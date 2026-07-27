import '../models/staff_task.dart';
import '../models/staff_dashboard.dart';

/// Local cache contract for future offline staff workflows (S9.1 scaffold only).
abstract class StaffDashboardCache {
  Future<StaffDashboard?> read(String buildingId);

  Future<void> write(String buildingId, StaffDashboard dashboard);
}

/// Task list cache for assigned work (not implemented in S9.1).
abstract class StaffTaskListCache {
  Future<List<StaffTask>?> read(String buildingId, StaffTaskKind kind);

  Future<void> write(String buildingId, StaffTaskKind kind, List<StaffTask> tasks);
}
