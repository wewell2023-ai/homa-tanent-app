import 'move_checklist_item.dart';

export 'move_checklist_item.dart';

class ResidentMoveRequest {
  const ResidentMoveRequest({
    required this.id,
    required this.moveType,
    required this.moveTypeLabel,
    required this.status,
    required this.requestedDate,
    this.scheduledDate,
    this.residentNotes,
    this.rejectionReason,
    this.checklist = const [],
    this.blockers = const [],
    this.hasOpenBlockers = false,
    this.unitNumber,
    this.elevatorReservationRequested = false,
  });

  final String id;
  final String moveType;
  final String moveTypeLabel;
  final String status;
  final String requestedDate;
  final String? scheduledDate;
  final String? residentNotes;
  final String? rejectionReason;
  final List<Map<String, dynamic>> checklist;
  final List<Map<String, dynamic>> blockers;
  final bool hasOpenBlockers;
  final String? unitNumber;
  final bool elevatorReservationRequested;

  List<MoveChecklistItem> get parsedChecklist => checklist
      .map(MoveChecklistItem.fromJson)
      .toList();

  List<MoveBlockerItem> get parsedBlockers =>
      blockers.map(MoveBlockerItem.fromJson).toList();

  factory ResidentMoveRequest.fromJson(Map<String, dynamic> json) {
    final unit = json['unit'] as Map<String, dynamic>?;

    return ResidentMoveRequest(
      id: json['id'] as String,
      moveType: json['move_type'] as String? ?? 'move_in',
      moveTypeLabel: json['move_type_label'] as String? ?? 'Move',
      status: json['status'] as String? ?? 'pending',
      requestedDate: json['requested_date'] as String? ?? '',
      scheduledDate: json['scheduled_date'] as String?,
      residentNotes: json['resident_notes'] as String?,
      rejectionReason: json['rejection_reason'] as String?,
      checklist: (json['checklist'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      blockers: (json['blockers'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      hasOpenBlockers: json['has_open_blockers'] as bool? ?? false,
      unitNumber: unit?['unit_number'] as String?,
      elevatorReservationRequested:
          json['elevator_reservation_requested'] as bool? ?? false,
    );
  }
}
