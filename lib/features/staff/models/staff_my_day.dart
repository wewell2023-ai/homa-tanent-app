import 'staff_task.dart';

class StaffDayItem {
  const StaffDayItem({
    required this.kind,
    required this.id,
    required this.title,
    this.status,
    this.priority,
    this.dueDate,
    this.isOverdue = false,
    this.isHighPriority = false,
  });

  final StaffTaskKind kind;
  final String id;
  final String title;
  final String? status;
  final String? priority;
  final String? dueDate;
  final bool isOverdue;
  final bool isHighPriority;
}

class StaffMyDay {
  const StaffMyDay({
    this.today = const [],
    this.overdue = const [],
    this.upcoming = const [],
    this.highPriority = const [],
    this.scheduledInspections = const [],
    this.complianceItems = const [],
  });

  final List<StaffDayItem> today;
  final List<StaffDayItem> overdue;
  final List<StaffDayItem> upcoming;
  final List<StaffDayItem> highPriority;
  final List<StaffDayItem> scheduledInspections;
  final List<StaffDayItem> complianceItems;

  static bool _isHighPriority(String? priority) {
    final p = priority?.toLowerCase();
    return p == 'urgent' || p == 'emergency' || p == 'high';
  }

  static StaffDayItem _workOrder(Map<String, dynamic> json, String todayStr) {
    final due = json['due_date'] as String?;
    final overdue = due != null && due.compareTo(todayStr) < 0;
    final priority = json['priority'] as String?;
    return StaffDayItem(
      kind: StaffTaskKind.workOrder,
      id: '${json['id']}',
      title: json['title'] as String? ?? 'Work order',
      status: json['status'] as String?,
      priority: priority,
      dueDate: due,
      isOverdue: overdue,
      isHighPriority: _isHighPriority(priority),
    );
  }

  static StaffDayItem _inspection(Map<String, dynamic> json, String todayStr) {
    final due = json['due_date'] as String? ?? json['scheduled_at'] as String?;
    final overdue = json['is_overdue'] as bool? ??
        (due != null && due.compareTo(todayStr) < 0);
    final priority = json['priority'] as String?;
    return StaffDayItem(
      kind: StaffTaskKind.inspection,
      id: '${json['id']}',
      title: json['title'] as String? ?? json['name'] as String? ?? 'Inspection',
      status: json['status'] as String?,
      priority: priority,
      dueDate: due,
      isOverdue: overdue,
      isHighPriority: _isHighPriority(priority),
    );
  }

  static StaffDayItem _maintenanceTask(Map<String, dynamic> json, String todayStr) {
    final due = json['scheduled_date'] as String? ?? json['due_date'] as String?;
    final overdue = json['is_overdue'] as bool? ??
        (due != null && due.compareTo(todayStr) < 0);
    final priority = json['priority'] as String?;
    return StaffDayItem(
      kind: json['execution_id'] != null ? StaffTaskKind.pm : StaffTaskKind.maintenance,
      id: '${json['execution_id'] ?? json['id']}',
      title: json['plan_name'] as String? ?? json['title'] as String? ?? 'Maintenance',
      status: json['status'] as String?,
      priority: priority,
      dueDate: due,
      isOverdue: overdue,
      isHighPriority: _isHighPriority(priority),
    );
  }

  static StaffDayItem _compliance(Map<String, dynamic> json, String todayStr) {
    final due = json['due_date'] as String? ?? json['expires_at'] as String?;
    final overdue = json['is_overdue'] as bool? ??
        (due != null && due.compareTo(todayStr) < 0);
    return StaffDayItem(
      kind: StaffTaskKind.compliance,
      id: '${json['id']}',
      title: json['title'] as String? ?? json['name'] as String? ?? 'Compliance',
      status: json['status'] as String?,
      dueDate: due,
      isOverdue: overdue,
    );
  }

  static void _bucket(
    StaffDayItem item,
    String todayStr,
    List<StaffDayItem> today,
    List<StaffDayItem> overdue,
    List<StaffDayItem> upcoming,
    List<StaffDayItem> highPriority,
    List<StaffDayItem>? inspections,
    List<StaffDayItem>? compliance,
  ) {
    if (item.isHighPriority) highPriority.add(item);
    if (item.kind == StaffTaskKind.inspection && inspections != null) {
      inspections.add(item);
    }
    if (item.kind == StaffTaskKind.compliance && compliance != null) {
      compliance.add(item);
    }
    if (item.isOverdue) {
      overdue.add(item);
      return;
    }
    final due = item.dueDate;
    if (due == null) {
      today.add(item);
      return;
    }
    if (due == todayStr) {
      today.add(item);
    } else if (due.compareTo(todayStr) > 0) {
      upcoming.add(item);
    } else {
      overdue.add(item);
    }
  }

  factory StaffMyDay.fromDashboard(Map<String, dynamic> json) {
    final todayStr = DateTime.now().toIso8601String().split('T').first;
    final today = <StaffDayItem>[];
    final overdue = <StaffDayItem>[];
    final upcoming = <StaffDayItem>[];
    final highPriority = <StaffDayItem>[];
    final inspections = <StaffDayItem>[];
    final compliance = <StaffDayItem>[];

    for (final raw in json['assigned_work_orders'] as List<dynamic>? ?? []) {
      _bucket(
        _workOrder(raw as Map<String, dynamic>, todayStr),
        todayStr,
        today,
        overdue,
        upcoming,
        highPriority,
        inspections,
        compliance,
      );
    }
    for (final raw in json['assigned_inspections'] as List<dynamic>? ?? []) {
      _bucket(
        _inspection(raw as Map<String, dynamic>, todayStr),
        todayStr,
        today,
        overdue,
        upcoming,
        highPriority,
        inspections,
        compliance,
      );
    }
    for (final raw in json['assigned_maintenance_tasks'] as List<dynamic>? ?? []) {
      _bucket(
        _maintenanceTask(raw as Map<String, dynamic>, todayStr),
        todayStr,
        today,
        overdue,
        upcoming,
        highPriority,
        inspections,
        compliance,
      );
    }

    return StaffMyDay(
      today: today,
      overdue: overdue,
      upcoming: upcoming,
      highPriority: highPriority,
      scheduledInspections: inspections,
      complianceItems: compliance,
    );
  }

  factory StaffMyDay.fromQueues({
    required Map<String, dynamic> dashboard,
    List<Map<String, dynamic>>? complianceAssigned,
  }) {
    final base = StaffMyDay.fromDashboard(dashboard);
    if (complianceAssigned == null || complianceAssigned.isEmpty) {
      return base;
    }
    final todayStr = DateTime.now().toIso8601String().split('T').first;
    final today = List<StaffDayItem>.from(base.today);
    final overdue = List<StaffDayItem>.from(base.overdue);
    final upcoming = List<StaffDayItem>.from(base.upcoming);
    final highPriority = List<StaffDayItem>.from(base.highPriority);
    final compliance = List<StaffDayItem>.from(base.complianceItems);

    for (final raw in complianceAssigned) {
      _bucket(
        _compliance(raw, todayStr),
        todayStr,
        today,
        overdue,
        upcoming,
        highPriority,
        null,
        compliance,
      );
    }

    return StaffMyDay(
      today: today,
      overdue: overdue,
      upcoming: upcoming,
      highPriority: highPriority,
      scheduledInspections: base.scheduledInspections,
      complianceItems: compliance,
    );
  }
}
