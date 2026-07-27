class StaffDashboard {
  const StaffDashboard({
    required this.assignedTasks,
    required this.assignedMaintenanceTasks,
    required this.openWorkOrders,
    required this.overdueWorkOrders,
    required this.pendingInspections,
    required this.unreadMessages,
  });

  final int assignedTasks;
  final int assignedMaintenanceTasks;
  final int openWorkOrders;
  final int overdueWorkOrders;
  final int pendingInspections;
  final int unreadMessages;

  factory StaffDashboard.fromJson(Map<String, dynamic> json) {
    final overdue = json['overdue_assignments'] as Map<String, dynamic>? ?? {};
    final myInspections = json['my_inspections'] as int? ?? 0;
    final overdueInspections = json['overdue_inspections'] as int? ?? 0;

    final workOrders = (json['assigned_work_orders'] as List<dynamic>? ?? []).length;
    final maintenance = (json['assigned_maintenance_tasks'] as List<dynamic>? ?? []).length;
    final pm = json['my_pm_tasks'] as int? ?? 0;

    return StaffDashboard(
      assignedTasks: workOrders + maintenance + pm + myInspections,
      assignedMaintenanceTasks: maintenance + pm,
      openWorkOrders: workOrders,
      overdueWorkOrders: overdue['work_orders'] as int? ?? 0,
      pendingInspections: myInspections + overdueInspections,
      unreadMessages: json['unread_messages'] as int? ?? 0,
    );
  }
}
