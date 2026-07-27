import '../models/staff_task.dart';
import '../models/staff_dashboard.dart';

abstract class StaffTaskRepository {
  Future<StaffDashboard> fetchDashboard();

  Future<List<StaffTask>> fetchWorkOrders();

  Future<List<StaffTask>> fetchMaintenanceRequests();

  Future<List<StaffTask>> fetchInspections();

  Future<List<StaffTask>> fetchComplianceTasks();

  Future<StaffTask?> fetchTaskDetail({
    required StaffTaskKind kind,
    required String id,
  });
}
