import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/staff_dashboard.dart';
import '../models/staff_task.dart';
import '../services/staff_messaging_service.dart';
import '../services/staff_task_service.dart';

final staffDashboardProvider = FutureProvider.autoDispose<StaffDashboard>((ref) {
  return ref.watch(staffTaskRepositoryProvider).fetchDashboard();
});

class StaffTasksBundle {
  const StaffTasksBundle({
    required this.workOrders,
    required this.maintenance,
    required this.inspections,
    required this.compliance,
  });

  final List<StaffTask> workOrders;
  final List<StaffTask> maintenance;
  final List<StaffTask> inspections;
  final List<StaffTask> compliance;
}

final staffTasksBundleProvider =
    FutureProvider.autoDispose<StaffTasksBundle>((ref) async {
  final repo = ref.watch(staffTaskRepositoryProvider);
  final results = await Future.wait([
    repo.fetchWorkOrders(),
    repo.fetchMaintenanceRequests(),
    repo.fetchInspections(),
    repo.fetchComplianceTasks(),
  ]);
  return StaffTasksBundle(
    workOrders: results[0],
    maintenance: results[1],
    inspections: results[2],
    compliance: results[3],
  );
});

final staffTaskDetailProvider = FutureProvider.autoDispose
    .family<StaffTask?, ({StaffTaskKind kind, String id})>((ref, args) {
  return ref
      .watch(staffTaskRepositoryProvider)
      .fetchTaskDetail(kind: args.kind, id: args.id);
});

final staffMessageBucketsProvider =
    FutureProvider.autoDispose<StaffMessageBuckets>((ref) {
  return ref.watch(staffMessagingServiceProvider).listAssignedConversations();
});
