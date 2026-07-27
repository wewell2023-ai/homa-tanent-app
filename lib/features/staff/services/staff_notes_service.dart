import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/staff_field_note.dart';
import '../models/staff_task.dart';
import '../analytics/staff_analytics.dart';
import '../offline/pending_action_models.dart';
import '../offline/staff_field_storage.dart';
import 'staff_photo_service.dart';

final staffNotesServiceProvider = Provider<StaffNotesService>((ref) {
  return StaffNotesService(
    ref.watch(dioProvider),
    ref.watch(staffFieldStorageProvider),
    ref.watch(pendingStaffActionQueueProvider),
  );
});

class StaffNotesService {
  StaffNotesService(this._dio, this._storage, this._queue);

  final Dio _dio;
  final StaffFieldStorage _storage;
  final PendingStaffActionQueue _queue;

  Future<List<StaffFieldNote>> notesForTask(StaffTaskKind kind, String taskId) async {
    final all = await _storage.readNotes();
    return all
        .where((n) => n.taskKind == kind && n.taskId == taskId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<StaffFieldNote> addNote({
    required StaffTaskKind kind,
    required String taskId,
    required StaffNoteType noteType,
    required String body,
  }) async {
    final note = StaffFieldNote(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      taskKind: kind,
      taskId: taskId,
      noteType: noteType,
      body: body.trim(),
      createdAt: DateTime.now(),
    );
    final all = await _storage.readNotes();
    await _storage.writeNotes([note, ...all]);

    try {
      final synced = await _syncNote(note);
      await _replaceNote(synced);
      StaffAnalytics.noteAdded(
        taskType: kind.value,
        taskId: taskId,
        noteType: noteType.value,
      );
      return synced;
    } catch (_) {
      await _queue.enqueue(
        PendingStaffAction(
          id: 'note-${note.id}',
          actionType: PendingStaffActionType.noteCreate,
          entityType: kind.value,
          entityId: taskId,
          payload: {
            'note_id': note.id,
            'note_type': noteType.value,
            'body': body,
          },
          createdAt: DateTime.now(),
        ),
      );
      return note;
    }
  }

  Future<StaffFieldNote> updateUnsyncedNote(String noteId, String body) async {
    final all = await _storage.readNotes();
    final index = all.indexWhere((n) => n.id == noteId);
    if (index < 0) throw StateError('Note not found');
    final existing = all[index];
    if (existing.synced) throw StateError('Synced notes cannot be edited');

    final updated = existing.copyWith(
      body: body.trim(),
      updatedAt: DateTime.now(),
    );
    all[index] = updated;
    await _storage.writeNotes(all);
    return updated;
  }

  Future<StaffFieldNote> _syncNote(StaffFieldNote note) async {
    final remoteId = await _postNote(note);
    return note.copyWith(synced: true, remoteId: remoteId);
  }

  Future<String?> _postNote(StaffFieldNote note) async {
    final prefix = switch (note.noteType) {
      StaffNoteType.internal => '[Internal] ',
      StaffNoteType.resolution => '[Resolution] ',
      StaffNoteType.inspection => '',
    };

    switch (note.taskKind) {
      case StaffTaskKind.workOrder:
        final response = await _dio.post<Map<String, dynamic>>(
          '/work-orders/${note.taskId}/comments',
          data: {'comment': '$prefix${note.body}'},
        );
        final data = response.data?['data'] as Map<String, dynamic>?;
        return data?['id']?.toString();

      case StaffTaskKind.pm:
        final response = await _dio.post<Map<String, dynamic>>(
          '/maintenance-executions/${note.taskId}/notes',
          data: {'body': '$prefix${note.body}'},
        );
        final data = response.data?['data'] as Map<String, dynamic>?;
        return data?['id']?.toString();

      case StaffTaskKind.maintenance:
        await _dio.post<Map<String, dynamic>>(
          '/staff/maintenance-requests/${note.taskId}/status',
          data: {
            'status': 'in_progress',
            'internal_notes': '$prefix${note.body}',
          },
        );
        return note.id;

      case StaffTaskKind.inspection:
        final response = await _dio.post<Map<String, dynamic>>(
          '/inspections/${note.taskId}/notes',
          data: {'body': '$prefix${note.body}'},
        );
        final data = response.data?['data'] as Map<String, dynamic>?;
        return data?['id']?.toString();

      case StaffTaskKind.compliance:
        final response = await _dio.post<Map<String, dynamic>>(
          '/compliance/${note.taskId}/notes',
          data: {'body': '$prefix${note.body}'},
        );
        final data = response.data?['data'] as Map<String, dynamic>?;
        return data?['id']?.toString();
    }
  }

  Future<void> _replaceNote(StaffFieldNote note) async {
    final all = await _storage.readNotes();
    final next = [
      for (final n in all)
        if (n.id == note.id) note else n,
    ];
    await _storage.writeNotes(next);
  }

  Future<void> retryNote(String noteId) async {
    final all = await _storage.readNotes();
    final note = all.where((n) => n.id == noteId).firstOrNull;
    if (note == null || note.synced) return;
    final synced = await _syncNote(note);
    await _replaceNote(synced);
    await _queue.remove('note-$noteId');
  }
}
