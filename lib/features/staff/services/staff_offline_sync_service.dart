import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/connectivity/connectivity_service.dart';
import '../models/staff_task.dart';
import '../offline/pending_action_models.dart';
import '../utils/staff_task_action_rules.dart';
import 'staff_notes_service.dart';
import 'staff_photo_service.dart';
import 'staff_task_actions_service.dart';

final staffOfflineSyncServiceProvider = Provider<StaffOfflineSyncService>((ref) {
  return StaffOfflineSyncService(
    ref.watch(pendingStaffActionQueueProvider),
    ref.watch(staffTaskActionsServiceProvider),
    ref.watch(staffPhotoServiceProvider),
    ref.watch(staffNotesServiceProvider),
  );
});

/// Listens for connectivity and retries queued staff actions.
final staffOfflineSyncBootstrapProvider = Provider<void>((ref) {
  ref.listen(connectivityOnlineProvider, (previous, next) {
    final online = next.valueOrNull ?? true;
    if (online && previous?.valueOrNull == false) {
      ref.read(staffOfflineSyncServiceProvider).flush();
    }
  });
});

class StaffOfflineSyncService {
  StaffOfflineSyncService(
    this._queue,
    this._actions,
    this._photos,
    this._notes,
  );

  final PendingStaffActionQueue _queue;
  final StaffTaskActionsService _actions;
  final StaffPhotoService _photos;
  final StaffNotesService _notes;

  Future<void> flush() async {
    await _queue.reload();
    final pending = List<PendingStaffAction>.from(_queue.items);
    final remaining = <PendingStaffAction>[];

    for (final action in pending) {
      try {
        await _process(action);
        await _queue.remove(action.id);
      } catch (_) {
        remaining.add(action.copyWith(retryCount: action.retryCount + 1));
      }
    }

    await _queue.replaceAll(remaining);
  }

  Future<void> _process(PendingStaffAction action) async {
    switch (action.actionType) {
      case PendingStaffActionType.photoUpload:
        await _photos.retryPhoto(action.payload['photo_id'] as String);
        return;

      case PendingStaffActionType.noteCreate:
        await _notes.retryNote(action.payload['note_id'] as String);
        return;

      case PendingStaffActionType.statusUpdate:
      case PendingStaffActionType.inspectionResult:
        final kind = StaffTaskKind.values.firstWhere(
          (k) => k.value == action.entityType,
          orElse: () => StaffTaskKind.workOrder,
        );
        final task = StaffTask(
          id: action.entityId,
          kind: kind,
          title: '',
          status: action.payload['status'] as String?,
          raw: const {},
        );
        await _actions.applyAction(
          task,
          StaffTaskAction(
            id: action.actionType,
            label: '',
            payload: action.payload,
          ),
        );
    }
  }
}
