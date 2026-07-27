import 'staff_task.dart';

enum StaffNoteType {
  internal('internal', 'Internal note'),
  resolution('resolution', 'Resolution note'),
  inspection('inspection', 'Inspection note');

  const StaffNoteType(this.value, this.label);

  final String value;
  final String label;
}

class StaffFieldNote {
  const StaffFieldNote({
    required this.id,
    required this.taskKind,
    required this.taskId,
    required this.noteType,
    required this.body,
    required this.createdAt,
    this.updatedAt,
    this.synced = false,
    this.remoteId,
  });

  final String id;
  final StaffTaskKind taskKind;
  final String taskId;
  final StaffNoteType noteType;
  final String body;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool synced;
  final String? remoteId;

  bool get canEdit => !synced;

  StaffFieldNote copyWith({
    String? body,
    DateTime? updatedAt,
    bool? synced,
    String? remoteId,
  }) {
    return StaffFieldNote(
      id: id,
      taskKind: taskKind,
      taskId: taskId,
      noteType: noteType,
      body: body ?? this.body,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      synced: synced ?? this.synced,
      remoteId: remoteId ?? this.remoteId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'task_kind': taskKind.value,
        'task_id': taskId,
        'note_type': noteType.value,
        'body': body,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
        'synced': synced,
        'remote_id': remoteId,
      };

  factory StaffFieldNote.fromJson(Map<String, dynamic> json) {
    return StaffFieldNote(
      id: json['id'] as String,
      taskKind: StaffTaskKind.values.firstWhere(
        (k) => k.value == json['task_kind'],
        orElse: () => StaffTaskKind.workOrder,
      ),
      taskId: json['task_id'] as String,
      noteType: StaffNoteType.values.firstWhere(
        (t) => t.value == json['note_type'],
        orElse: () => StaffNoteType.internal,
      ),
      body: json['body'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      synced: json['synced'] as bool? ?? false,
      remoteId: json['remote_id'] as String?,
    );
  }
}
