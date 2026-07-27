import 'staff_photo_phase.dart';
import 'staff_task.dart';

enum StaffPhotoUploadState {
  pending,
  uploading,
  uploaded,
  failed,
}

class StaffLocalPhoto {
  const StaffLocalPhoto({
    required this.id,
    required this.taskKind,
    required this.taskId,
    required this.phase,
    required this.localPath,
    required this.createdAt,
    this.remoteAttachmentId,
    this.uploadState = StaffPhotoUploadState.pending,
    this.progress = 0,
    this.errorMessage,
  });

  final String id;
  final StaffTaskKind taskKind;
  final String taskId;
  final StaffPhotoPhase phase;
  final String localPath;
  final DateTime createdAt;
  final String? remoteAttachmentId;
  final StaffPhotoUploadState uploadState;
  final double progress;
  final String? errorMessage;

  StaffLocalPhoto copyWith({
    String? remoteAttachmentId,
    StaffPhotoUploadState? uploadState,
    double? progress,
    String? errorMessage,
  }) {
    return StaffLocalPhoto(
      id: id,
      taskKind: taskKind,
      taskId: taskId,
      phase: phase,
      localPath: localPath,
      createdAt: createdAt,
      remoteAttachmentId: remoteAttachmentId ?? this.remoteAttachmentId,
      uploadState: uploadState ?? this.uploadState,
      progress: progress ?? this.progress,
      errorMessage: errorMessage,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'task_kind': taskKind.value,
        'task_id': taskId,
        'phase': phase.value,
        'local_path': localPath,
        'created_at': createdAt.toIso8601String(),
        'remote_attachment_id': remoteAttachmentId,
        'upload_state': uploadState.name,
        'progress': progress,
        'error_message': errorMessage,
      };

  factory StaffLocalPhoto.fromJson(Map<String, dynamic> json) {
    return StaffLocalPhoto(
      id: json['id'] as String,
      taskKind: StaffTaskKind.values.firstWhere(
        (k) => k.value == json['task_kind'],
        orElse: () => StaffTaskKind.workOrder,
      ),
      taskId: json['task_id'] as String,
      phase: StaffPhotoPhase.tryParse(json['phase'] as String?) ??
          StaffPhotoPhase.evidence,
      localPath: json['local_path'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      remoteAttachmentId: json['remote_attachment_id'] as String?,
      uploadState: StaffPhotoUploadState.values.firstWhere(
        (s) => s.name == json['upload_state'],
        orElse: () => StaffPhotoUploadState.pending,
      ),
      progress: (json['progress'] as num?)?.toDouble() ?? 0,
      errorMessage: json['error_message'] as String?,
    );
  }
}
