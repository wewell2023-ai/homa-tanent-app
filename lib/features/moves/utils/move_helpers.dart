import '../models/move_checklist_item.dart';
import '../models/move_models.dart';

const _terminalStatuses = {'completed', 'rejected', 'cancelled'};

String moveStatusLabel(String status) {
  return switch (status) {
    'pending' => 'Submitted',
    'under_review' => 'Under Review',
    'approved' => 'Approved',
    'scheduled' => 'Scheduled',
    'completed' => 'Completed',
    'rejected' => 'Rejected',
    'cancelled' => 'Cancelled',
    _ => status.replaceAll('_', ' '),
  };
}

String moveApprovalStateLabel(ResidentMoveRequest move) {
  return switch (move.status) {
    'rejected' => 'Rejected',
    'approved' || 'scheduled' || 'completed' => 'Approved',
    'under_review' => 'Under Review',
    _ => 'Pending Approval',
  };
}

String checklistItemStateLabel(String status) {
  return switch (status) {
    'done' => 'Complete',
    'blocked' => 'Blocked',
    _ => 'Pending',
  };
}

({int completed, int total}) moveChecklistProgress(
  List<MoveChecklistItem> checklist, {
  bool requiredOnly = true,
}) {
  final items = requiredOnly
      ? checklist.where((item) => item.required).toList()
      : checklist;
  if (items.isEmpty) {
    return (completed: 0, total: 0);
  }
  final completed = items.where((item) => item.isDone).length;
  return (completed: completed, total: items.length);
}

double moveChecklistProgressRatio(List<MoveChecklistItem> checklist) {
  final progress = moveChecklistProgress(checklist);
  if (progress.total == 0) return 0;
  return progress.completed / progress.total;
}

int moveProgressPercent(List<MoveChecklistItem> checklist) {
  final ratio = moveChecklistProgressRatio(checklist);
  if (ratio <= 0) return 0;
  if (ratio <= 0.25) return 25;
  if (ratio <= 0.5) return 50;
  if (ratio <= 0.75) return 75;
  if (ratio >= 1) return 100;
  return (ratio * 100).round();
}

ResidentMoveRequest? primaryActiveMove(
  List<ResidentMoveRequest> moves, {
  String? unitNumber,
  String? moveType,
}) {
  Iterable<ResidentMoveRequest> candidates = moves.where(
    (move) => !_terminalStatuses.contains(move.status),
  );

  if (unitNumber != null && unitNumber.isNotEmpty) {
    candidates = candidates.where(
      (move) => move.unitNumber == null || move.unitNumber == unitNumber,
    );
  }

  if (moveType != null && moveType.isNotEmpty) {
    candidates = candidates.where((move) => move.moveType == moveType);
  }

  return candidates.isEmpty ? null : candidates.first;
}

List<MoveChecklistItem> moveInPreviewItems(List<MoveChecklistItem> checklist) {
  const preview = [
    ('documents', 'Documents Submitted'),
    ('access', 'Access Ready'),
    ('verification', 'Unit Ready'),
    ('elevator', 'Elevator Booking'),
  ];

  return preview.map((entry) {
    final existing = checklist.where((item) => item.id == entry.$1).firstOrNull;
    return MoveChecklistItem(
      id: entry.$1,
      label: entry.$2,
      status: existing?.status ?? 'pending',
      required: existing?.required ?? entry.$1 != 'elevator',
    );
  }).toList();
}

List<({String id, String label, String state})> moveOutReadinessItems(
  ResidentMoveRequest move,
) {
  const definitions = [
    ('billing', 'Outstanding Balance'),
    ('reservations', 'Amenity Reservations'),
    ('visitor_parking', 'Visitor Parking'),
    ('verification_tenant_lease', 'Documents'),
    ('occupancy', 'Unit Occupancy'),
    ('access', 'Access Devices'),
  ];

  String stateFor(String id) {
    final blocker = move.parsedBlockers.where((item) {
      if (item.id == id) return true;
      if (id == 'verification_tenant_lease') {
        return item.id.startsWith('verification_');
      }
      return false;
    }).firstOrNull;

    if (blocker != null) {
      return blocker.isBlocking ? 'Blocked' : 'Pending';
    }

    final checklist = move.parsedChecklist
        .where((item) => item.id == id)
        .firstOrNull;
    if (checklist != null) {
      return checklistItemStateLabel(checklist.status);
    }

    return 'Complete';
  }

  return definitions
      .map(
        (entry) => (
          id: entry.$1,
          label: entry.$2,
          state: stateFor(entry.$1),
        ),
      )
      .toList();
}

bool moveOutIsReady(ResidentMoveRequest move) {
  return !move.hasOpenBlockers &&
      moveOutReadinessItems(move).every((item) => item.state == 'Complete');
}

String formatMoveDate(String? raw) {
  if (raw == null || raw.isEmpty) {
    return '—';
  }
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) {
    return raw;
  }
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[parsed.month - 1]} ${parsed.day}';
}

String moveHomeCardTitle(ResidentMoveRequest move) {
  if (move.moveType == 'move_in') {
    return 'Upcoming Move-In';
  }
  return move.status == 'pending' || move.status == 'under_review'
      ? 'Move-Out Pending Review'
      : 'Upcoming Move-Out';
}
