import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../services/api/dio_provider.dart';
import '../models/staff_local_photo.dart';
import '../models/staff_photo_phase.dart';
import '../models/staff_task.dart';
import '../offline/pending_action_models.dart';
import '../offline/staff_field_storage.dart';

final staffPhotoServiceProvider = Provider<StaffPhotoService>((ref) {
  return StaffPhotoService(
    ref.watch(dioProvider),
    ref.watch(staffFieldStorageProvider),
    ref.watch(pendingStaffActionQueueProvider),
  );
});

final pendingStaffActionQueueProvider = Provider<PendingStaffActionQueue>((ref) {
  return PendingStaffActionQueue(ref.watch(staffFieldStorageProvider));
});

class StaffPhotoService {
  StaffPhotoService(this._dio, this._storage, this._queue);

  final Dio _dio;
  final StaffFieldStorage _storage;
  final PendingStaffActionQueue _queue;
  Future<List<StaffLocalPhoto>> photosForTask(StaffTaskKind kind, String taskId) async {
    final all = await _storage.readPhotos();
    return all
        .where((p) => p.taskKind == kind && p.taskId == taskId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<List<StaffLocalPhoto>> allPhotos() => _storage.readPhotos();

  Future<StaffLocalPhoto> stagePhoto({
    required StaffTaskKind kind,
    required String taskId,
    required StaffPhotoPhase phase,
    required XFile file,
  }) async {
    final photo = StaffLocalPhoto(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      taskKind: kind,
      taskId: taskId,
      phase: phase,
      localPath: file.path,
      createdAt: DateTime.now(),
    );
    final all = await _storage.readPhotos();
    await _storage.writePhotos([photo, ...all]);
    return photo;
  }

  Future<StaffLocalPhoto> uploadStaged(
    StaffLocalPhoto photo, {
    void Function(double progress)? onProgress,
  }) async {
    await _updatePhoto(photo.copyWith(
      uploadState: StaffPhotoUploadState.uploading,
      progress: 0,
    ));

    try {
      final file = File(photo.localPath);
      final remoteId = await _uploadToApi(
        kind: photo.taskKind,
        taskId: photo.taskId,
        phase: photo.phase,
        file: file,
        onProgress: onProgress,
      );
      final uploaded = photo.copyWith(
        remoteAttachmentId: remoteId,
        uploadState: StaffPhotoUploadState.uploaded,
        progress: 1,
      );
      await _updatePhoto(uploaded);
      return uploaded;
    } catch (e) {
      final failed = photo.copyWith(
        uploadState: StaffPhotoUploadState.failed,
        errorMessage: e.toString(),
      );
      await _updatePhoto(failed);
      await _queue.enqueue(
        PendingStaffAction(
          id: 'photo-${photo.id}',
          actionType: PendingStaffActionType.photoUpload,
          entityType: photo.taskKind.value,
          entityId: photo.taskId,
          payload: {
            'photo_id': photo.id,
            'phase': photo.phase.value,
            'local_path': photo.localPath,
          },
          createdAt: DateTime.now(),
        ),
      );
      rethrow;
    }
  }

  Future<String?> _uploadToApi({
    required StaffTaskKind kind,
    required String taskId,
    required StaffPhotoPhase phase,
    required File file,
    void Function(double progress)? onProgress,
  }) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(file.path),
    });

    switch (kind) {
      case StaffTaskKind.workOrder:
        final response = await _dio.post<Map<String, dynamic>>(
          '/work-orders/$taskId/attachments',
          data: formData,
          onSendProgress: (sent, total) {
            if (total > 0) onProgress?.call(sent / total);
          },
        );
        final data = response.data?['data'] as Map<String, dynamic>?;
        return data?['id']?.toString();

      case StaffTaskKind.inspection:
        formData.fields.add(MapEntry('document_type', 'photo'));
        final response = await _dio.post<Map<String, dynamic>>(
          '/inspections/$taskId/documents',
          data: formData,
          onSendProgress: (sent, total) {
            if (total > 0) onProgress?.call(sent / total);
          },
        );
        final data = response.data?['data'] as Map<String, dynamic>?;
        return data?['id']?.toString();

      case StaffTaskKind.compliance:
        formData.fields.addAll([
          MapEntry('document_type', 'other'),
          MapEntry('title', '${phase.label} — ${DateTime.now().toIso8601String()}'),
        ]);
        final response = await _dio.post<Map<String, dynamic>>(
          '/compliance/$taskId/documents',
          data: formData,
          onSendProgress: (sent, total) {
            if (total > 0) onProgress?.call(sent / total);
          },
        );
        final data = response.data?['data'] as Map<String, dynamic>?;
        return data?['id']?.toString();

      case StaffTaskKind.pm:
        final response = await _dio.post<Map<String, dynamic>>(
          '/maintenance-executions/$taskId/attachments',
          data: formData,
          onSendProgress: (sent, total) {
            if (total > 0) onProgress?.call(sent / total);
          },
        );
        final data = response.data?['data'] as Map<String, dynamic>?;
        return data?['id']?.toString();

      case StaffTaskKind.maintenance:
        // Pre-upload file; linking to assigned MR requires a future API.
        final upload = await _dio.post<Map<String, dynamic>>(
          '/maintenance-requests/attachments/upload',
          data: formData,
          onSendProgress: (sent, total) {
            if (total > 0) onProgress?.call(sent / total);
          },
        );
        final docId = upload.data?['document_id']?.toString();
        return docId;
    }
  }

  Future<void> _updatePhoto(StaffLocalPhoto photo) async {
    final all = await _storage.readPhotos();
    final next = [
      for (final p in all)
        if (p.id == photo.id) photo else p,
    ];
    await _storage.writePhotos(next);
  }

  Future<void> retryPhoto(String photoId) async {
    final all = await _storage.readPhotos();
    final photo = all.where((p) => p.id == photoId).firstOrNull;
    if (photo == null) return;
    await uploadStaged(photo);
    await _queue.remove('photo-$photoId');
  }
}
