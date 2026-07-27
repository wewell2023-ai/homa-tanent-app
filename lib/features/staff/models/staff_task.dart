import 'staff_task_meta.dart';

enum StaffTaskKind {
  workOrder('work_order'),
  maintenance('maintenance'),
  pm('pm'),
  inspection('inspection'),
  compliance('compliance');

  const StaffTaskKind(this.value);

  final String value;

  String get label => switch (this) {
        StaffTaskKind.workOrder => 'Work order',
        StaffTaskKind.maintenance => 'Maintenance',
        StaffTaskKind.pm => 'Preventive maintenance',
        StaffTaskKind.inspection => 'Inspection',
        StaffTaskKind.compliance => 'Compliance',
      };
}

class StaffTask {
  const StaffTask({
    required this.id,
    required this.kind,
    required this.title,
    this.description,
    this.status,
    this.priority,
    this.buildingName,
    this.unitNumber,
    this.residentName,
    this.dueAt,
    this.isOverdue = false,
    this.attachments = const [],
    this.history = const [],
    this.raw = const {},
  });

  final String id;
  final StaffTaskKind kind;
  final String title;
  final String? description;
  final String? status;
  final String? priority;
  final String? buildingName;
  final String? unitNumber;
  final String? residentName;
  final String? dueAt;
  final bool isOverdue;
  final List<StaffTaskAttachment> attachments;
  final List<StaffTaskHistoryEntry> history;
  final Map<String, dynamic> raw;

  bool get isTerminal {
    final s = status?.toLowerCase();
    return switch (kind) {
      StaffTaskKind.workOrder =>
        s == 'completed' || s == 'cancelled',
      StaffTaskKind.maintenance =>
        s == 'closed' || s == 'cancelled' || s == 'resolved',
      StaffTaskKind.pm =>
        s == 'completed' || s == 'missed' || s == 'cancelled',
      StaffTaskKind.inspection => s == 'completed' || s == 'cancelled',
      StaffTaskKind.compliance =>
        s == 'completed' || s == 'compliant' || s == 'expired',
    };
  }

  StaffTask copyWith({
    String? status,
    List<StaffTaskAttachment>? attachments,
    List<StaffTaskHistoryEntry>? history,
    Map<String, dynamic>? raw,
  }) {
    return StaffTask(
      id: id,
      kind: kind,
      title: title,
      description: description,
      status: status ?? this.status,
      priority: priority,
      buildingName: buildingName,
      unitNumber: unitNumber,
      residentName: residentName,
      dueAt: dueAt,
      isOverdue: isOverdue,
      attachments: attachments ?? this.attachments,
      history: history ?? this.history,
      raw: raw ?? this.raw,
    );
  }

  static StaffTask fromWorkOrder(Map<String, dynamic> json) {
    final unit = json['unit'] as Map<String, dynamic>?;
    return StaffTask(
      id: '${json['id']}',
      kind: StaffTaskKind.workOrder,
      title: json['title'] as String? ?? 'Work order',
      description: json['description'] as String?,
      status: json['status'] as String?,
      priority: json['priority'] as String?,
      unitNumber: unit?['unit_number'] as String?,
      attachments: parseAttachments(json['attachments']),
      history: parseHistory(json['history']),
      raw: json,
    );
  }

  static StaffTask fromMaintenance(Map<String, dynamic> json) {
    final unit = json['unit'] as Map<String, dynamic>?;
    final resident = json['resident'] as Map<String, dynamic>?;
    return StaffTask(
      id: '${json['id']}',
      kind: StaffTaskKind.maintenance,
      title: json['title'] as String? ?? 'Maintenance request',
      description: json['description'] as String?,
      status: json['status'] as String?,
      priority: json['priority'] as String?,
      unitNumber: unit?['unit_number'] as String?,
      residentName: resident?['name'] as String?,
      attachments: parseAttachments(json['attachments']),
      raw: json,
    );
  }

  static StaffTask fromInspection(Map<String, dynamic> json) {
    return StaffTask(
      id: '${json['id']}',
      kind: StaffTaskKind.inspection,
      title: json['title'] as String? ?? json['name'] as String? ?? 'Inspection',
      description: json['description'] as String?,
      status: json['status'] as String?,
      priority: json['priority'] as String?,
      dueAt: json['due_date'] as String? ?? json['scheduled_at'] as String?,
      isOverdue: json['is_overdue'] as bool? ?? false,
      attachments: parseAttachments(json['documents']),
      raw: json,
    );
  }

  static StaffTask fromCompliance(Map<String, dynamic> json) {
    return StaffTask(
      id: '${json['id']}',
      kind: StaffTaskKind.compliance,
      title: json['title'] as String? ?? json['name'] as String? ?? 'Compliance task',
      description: json['description'] as String?,
      status: json['status'] as String?,
      dueAt: json['due_date'] as String? ?? json['expires_at'] as String?,
      isOverdue: json['is_overdue'] as bool? ?? false,
      attachments: parseAttachments(json['documents']),
      raw: json,
    );
  }

  static StaffTask fromPmExecution(Map<String, dynamic> json) {
    final plan = json['plan'] as Map<String, dynamic>?;
    return StaffTask(
      id: '${json['id']}',
      kind: StaffTaskKind.pm,
      title: plan?['name'] as String? ?? 'Preventive maintenance',
      description: json['notes'] as String?,
      status: json['status'] as String?,
      priority: plan?['priority'] as String?,
      dueAt: json['scheduled_date'] as String?,
      raw: json,
    );
  }

  static StaffTask fromDashboardMaintenance(Map<String, dynamic> json) {
    final executionId = json['execution_id'];
    return StaffTask(
      id: '${executionId ?? json['work_order_id'] ?? json['id']}',
      kind: executionId != null ? StaffTaskKind.pm : StaffTaskKind.maintenance,
      title: json['plan_name'] as String? ?? json['title'] as String? ?? 'PM task',
      description: json['notes'] as String?,
      status: json['status'] as String?,
      priority: json['priority'] as String?,
      dueAt: json['due_date'] as String?,
      isOverdue: json['is_overdue'] as bool? ?? false,
      raw: json,
    );
  }

  static StaffTask fromDashboardWorkOrder(Map<String, dynamic> json) {
    return StaffTask(
      id: '${json['id']}',
      kind: StaffTaskKind.workOrder,
      title: json['title'] as String? ?? 'Work order',
      status: json['status'] as String?,
      priority: json['priority'] as String?,
      dueAt: json['due_date'] as String?,
      isOverdue: json['is_overdue'] as bool? ?? false,
      raw: json,
    );
  }
}
