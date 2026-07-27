import '../models/staff_task.dart';

class StaffTaskAction {
  const StaffTaskAction({
    required this.id,
    required this.label,
    required this.payload,
  });

  final String id;
  final String label;
  final Map<String, dynamic> payload;
}

List<StaffTaskAction> staffActionsForTask(StaffTask task) {
  if (task.isTerminal) return const [];

  return switch (task.kind) {
    StaffTaskKind.workOrder => _workOrderActions(task.status),
    StaffTaskKind.maintenance => _maintenanceActions(task.status),
    StaffTaskKind.pm => _pmActions(task.status),
    StaffTaskKind.inspection => _inspectionActions(),
    StaffTaskKind.compliance => _complianceActions(),
  };
}

List<StaffTaskAction> _pmActions(String? status) {
  final s = status?.toLowerCase();
  if (s == 'completed' || s == 'missed' || s == 'cancelled') return const [];

  final actions = <StaffTaskAction>[];
  if (s == 'scheduled') {
    actions.add(
      const StaffTaskAction(
        id: 'start',
        label: 'Start task',
        payload: {'status': 'in_progress'},
      ),
    );
  }
  if (s == 'scheduled' || s == 'in_progress') {
    actions.add(
      const StaffTaskAction(
        id: 'complete',
        label: 'Complete PM',
        payload: {},
      ),
    );
  }
  return actions;
}

List<StaffTaskAction> _workOrderActions(String? status) {
  final s = status?.toLowerCase();
  final actions = <StaffTaskAction>[];

  if (s == 'assigned' || s == 'open') {
    actions.add(
      const StaffTaskAction(
        id: 'start',
        label: 'Start work',
        payload: {'status': 'in_progress'},
      ),
    );
  }
  if (s == 'in_progress') {
    actions.addAll([
      const StaffTaskAction(
        id: 'hold',
        label: 'Put on hold',
        payload: {'status': 'on_hold'},
      ),
      const StaffTaskAction(
        id: 'complete',
        label: 'Mark completed',
        payload: {'status': 'completed'},
      ),
    ]);
  }
  if (s == 'on_hold') {
    actions.add(
      const StaffTaskAction(
        id: 'resume',
        label: 'Resume work',
        payload: {'status': 'in_progress'},
      ),
    );
  }
  if (s == 'assigned') {
    actions.add(
      const StaffTaskAction(
        id: 'complete',
        label: 'Mark completed',
        payload: {'status': 'completed'},
      ),
    );
  }

  return actions;
}

List<StaffTaskAction> _maintenanceActions(String? status) {
  final s = status?.toLowerCase();
  if (s == 'open') return const [];

  final actions = <StaffTaskAction>[];
  if (s == 'assigned' || s == 'in_progress' || s == 'waiting_parts') {
    if (s != 'in_progress') {
      actions.add(
        const StaffTaskAction(
          id: 'start',
          label: 'Start work',
          payload: {'status': 'in_progress'},
        ),
      );
    }
    actions.addAll([
      const StaffTaskAction(
        id: 'waiting_parts',
        label: 'Waiting for parts',
        payload: {'status': 'waiting_parts'},
      ),
      const StaffTaskAction(
        id: 'resolved',
        label: 'Mark resolved',
        payload: {'status': 'resolved'},
      ),
    ]);
  }
  return actions;
}

List<StaffTaskAction> _inspectionActions() {
  return [
    const StaffTaskAction(
      id: 'complete_pass',
      label: 'Complete — Pass',
      payload: {'result': 'pass'},
    ),
    const StaffTaskAction(
      id: 'complete_deficiencies',
      label: 'Complete — Pass with deficiencies',
      payload: {'result': 'pass_with_deficiencies'},
    ),
    const StaffTaskAction(
      id: 'complete_fail',
      label: 'Complete — Fail',
      payload: {'result': 'fail'},
    ),
  ];
}

List<StaffTaskAction> _complianceActions() {
  return [
    const StaffTaskAction(
      id: 'complete_compliant',
      label: 'Mark compliant',
      payload: {'result': 'compliant'},
    ),
    const StaffTaskAction(
      id: 'complete_non_compliant',
      label: 'Mark non-compliant',
      payload: {'result': 'non_compliant'},
    ),
  ];
}
