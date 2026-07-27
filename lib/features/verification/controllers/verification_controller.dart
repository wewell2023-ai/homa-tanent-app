import 'dart:async';

import 'package:dio/dio.dart';
import '../../../core/debug/auth_debug.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/api_resilience.dart';
import '../../../services/api/dio_provider.dart';

import '../models/verification_document.dart';
import '../models/verification.dart';
import '../services/verification_service.dart';
import '../../../routes/app_router.dart';
import '../../../routes/route_paths.dart';
import '../../auth/providers/auth_provider.dart';

enum VerificationSubmissionStatus {
  idle,
  uploading,
  submitted,
  processing,
  pendingReview,
  approved,
  rejected,
  resubmitRequired,
  error,
}

class VerificationState {
  final String? unitId;
  final String? unitNumber;
  final String? buildingId;
  final String? role; // owner|tenant|resident
  final List<VerificationDocumentModel> documents;
  final VerificationSubmissionStatus status;
  final String? verificationId;
  final String? error;
  final int? failingDocumentIndex;
  final VerificationModel? verification;
  final bool? aiVerificationEnabled;
  final String? postSubmitRoute;

  VerificationState({
    this.unitId,
    this.unitNumber,
    this.buildingId,
    this.role,
    this.documents = const [],
    this.status = VerificationSubmissionStatus.idle,
    this.verificationId,
    this.error,
    this.failingDocumentIndex,
    this.verification,
    this.aiVerificationEnabled,
    this.postSubmitRoute,
  });

  VerificationState copyWith({
    String? unitId,
    String? unitNumber,
    String? buildingId,
    String? role,
    List<VerificationDocumentModel>? documents,
    VerificationSubmissionStatus? status,
    String? verificationId,
    String? error,
    int? failingDocumentIndex,
    VerificationModel? verification,
    bool? aiVerificationEnabled,
    String? postSubmitRoute,
  }) {
    return VerificationState(
      unitId: unitId ?? this.unitId,
      unitNumber: unitNumber ?? this.unitNumber,
      buildingId: buildingId ?? this.buildingId,
      role: role ?? this.role,
      documents: documents ?? this.documents,
      status: status ?? this.status,
      verificationId: verificationId ?? this.verificationId,
      error: error ?? this.error,
      failingDocumentIndex: failingDocumentIndex ?? this.failingDocumentIndex,
      verification: verification ?? this.verification,
      aiVerificationEnabled:
          aiVerificationEnabled ?? this.aiVerificationEnabled,
      postSubmitRoute: postSubmitRoute ?? this.postSubmitRoute,
    );
  }
}

final verificationControllerProvider =
    StateNotifierProvider<VerificationController, VerificationState>((ref) {
      return VerificationController(ref);
    });

class VerificationController extends StateNotifier<VerificationState> {
  VerificationController(this._ref) : super(VerificationState());

  final Ref _ref;
  Timer? _pollTimer;
  bool _disposed = false;

  void setUnit({required String unitId, String? unitNumber}) {
    state = state.copyWith(unitId: unitId, unitNumber: unitNumber);
  }

  void setBuilding(String buildingId) {
    state = state.copyWith(buildingId: buildingId);
  }

  void setRole(String role) {
    state = state.copyWith(role: role);
  }

  void setAiVerificationEnabled(bool enabled) {
    state = state.copyWith(aiVerificationEnabled: enabled);
  }

  void setPostSubmitRoute(String route) {
    state = state.copyWith(postSubmitRoute: route);
  }

  void addDocument(VerificationDocumentModel doc) {
    final updated = [...state.documents, doc];
    state = state.copyWith(documents: updated);
  }

  /// Upsert a document by category (replace existing or append)
  void setDocument(VerificationDocumentModel doc) {
    final updated = [...state.documents];
    final idx = updated.indexWhere((d) => d.category == doc.category);
    if (idx >= 0) {
      updated[idx] = doc;
    } else {
      updated.add(doc);
    }
    state = state.copyWith(documents: updated);
  }

  void removeDocumentAt(int index) {
    final updated = [...state.documents]..removeAt(index);
    state = state.copyWith(documents: updated);
  }

  Future<void> submit() async {
    if (state.unitId == null ||
        state.buildingId == null ||
        state.role == null) {
      state = state.copyWith(
        status: VerificationSubmissionStatus.error,
        error: 'Missing unit/building/role',
      );
      return;
    }
    // Validate required documents for current role exist locally
    final required = _requiredForRole(state.role);
    final missing = <String>[];
    for (final r in required) {
      final matches = state.documents.where((d) => d.category == r).toList();
      if (matches.isEmpty || !matches.first.isReadyForSubmit) {
        missing.add(r);
      }
    }

    if (missing.isNotEmpty) {
      state = state.copyWith(
        status: VerificationSubmissionStatus.error,
        error: 'Missing required documents: ${missing.join(', ')}',
      );
      return;
    }

    state = state.copyWith(
      status: VerificationSubmissionStatus.uploading,
      error: null,
      failingDocumentIndex: null,
    );

    try {
      final api = _ref.read(verificationApiProvider);
      final uploadedIds = <String>[];

      for (var i = 0; i < state.documents.length; i++) {
        // read latest state.document (may have been updated)
        final doc = state.documents[i];

        // If already uploaded, reuse
        if (doc.id != null && doc.uploadStatus == UploadStatus.uploaded) {
          uploadedIds.add(doc.id!);
          continue;
        }

        if (!doc.hasLocalFile) {
          state = state.copyWith(
            status: VerificationSubmissionStatus.error,
            error: 'Missing local file for ${doc.category}',
            failingDocumentIndex: i,
          );
          return;
        }

        // mark uploading
        var updated = [...state.documents];
        updated[i] = doc.copyWith(uploadStatus: UploadStatus.uploading);
        state = state.copyWith(documents: updated);

        try {
          final file = XFile(doc.localPath);
          final id = await api.uploadDocument(file, doc.category);

          updated = [...state.documents];
          updated[i] = doc.copyWith(
            id: id,
            uploadStatus: UploadStatus.uploaded,
          );
          state = state.copyWith(documents: updated);
          uploadedIds.add(id);
        } catch (e) {
          // mark failed and stop
          updated = [...state.documents];
          updated[i] = doc.copyWith(uploadStatus: UploadStatus.failed);
          state = state.copyWith(
            documents: updated,
            status: VerificationSubmissionStatus.error,
            error: _userFacingError(e),
            failingDocumentIndex: i,
          );
          return;
        }
      }

      // all uploads done, create verification request
      state = state.copyWith(status: VerificationSubmissionStatus.submitted);

      final result = await api.submitVerification(
        verificationType: _apiVerificationType(state.role),
        buildingId: state.buildingId!,
        unitId: state.unitId!,
        documentIds: uploadedIds,
      );
      state = state.copyWith(
        status: _mapStatus(result.status),
        verificationId: result.id,
        verification: result,
      );

      final router = _ref.read(routerProvider);
      final postSubmitRoute = state.postSubmitRoute;
      if (postSubmitRoute != null) {
        try {
          await _ref.read(authProvider.notifier).refreshSession();
        } catch (_) {}
        router.go(postSubmitRoute);
        return;
      }

      // Decide navigation flow based on aiVerificationEnabled flag
      final aiEnabled = state.aiVerificationEnabled ?? true;
      if (!aiEnabled) {
        // Force manual pending mode
        router.push(
          RoutePaths.verificationPendingPath(result.id),
          extra: {'mode': 'manual'},
        );
        try {
          await _ref.read(authProvider.notifier).refreshSession();
        } catch (_) {}
        return;
      }

      // aiEnabled == true, proceed based on backend status
      switch (result.status) {
        case 'processing':
          router.push(RoutePaths.verificationProcessingPath(result.id));
          break;
        case 'pending':
        case 'pending_review':
          router.push(RoutePaths.verificationPendingPath(result.id));
          break;
        case 'resubmit_required':
          final failingIds = result.documents
              .where((d) => d.needsReplacement)
              .map((d) => d.id)
              .where((id) => id != null)
              .cast<String>()
              .toList();
          router.push(
            RoutePaths.verificationRejectedPath(result.id),
            extra: {'resubmit': true, 'failedDocumentIds': failingIds},
          );
          break;
        case 'approved':
          router.push(RoutePaths.verificationApprovedPath(result.id));
          break;
        case 'rejected':
          router.push(RoutePaths.verificationRejectedPath(result.id));
          break;
        default:
          router.push(RoutePaths.verificationPendingPath(result.id));
      }
      // Refresh auth session so router redirect can pick up onboarding_state
      try {
        await _ref.read(authProvider.notifier).refreshSession();
      } catch (_) {}
    } catch (e) {
      state = state.copyWith(
        status: VerificationSubmissionStatus.error,
        error: _userFacingError(e),
      );
    }
  }

  /// Start polling verification status every 3 seconds. Safe to call multiple
  /// times; duplicate polling is prevented.
  void startStatusPolling(String verificationId) {
    if (_disposed) return;
    if (_pollTimer != null && _pollTimer!.isActive) return;
    // set current verification id in state
    state = state.copyWith(verificationId: verificationId);

    // immediate poll
    _pollOnce(verificationId);
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _pollOnce(verificationId);
    });
  }

  void stopStatusPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _pollOnce(String verificationId) async {
    if (_disposed) return;
    try {
      final api = _ref.read(verificationApiProvider);
      final model = await api.getVerification(verificationId);
      // update state with latest model and status
      state = state.copyWith(
        verification: model,
        status: _mapStatus(model.status),
      );

      // terminal statuses -> navigate and stop polling
      final router = _ref.read(routerProvider);
      final s = model.status;
      if (s == 'approved') {
        stopStatusPolling();
        router.push(RoutePaths.verificationApprovedPath(model.id));
      } else if (s == 'pending' ||
          s == 'pending_review' ||
          s == 'manual_review') {
        stopStatusPolling();
        router.push(RoutePaths.verificationPendingPath(model.id));
      } else if (s == 'rejected') {
        stopStatusPolling();
        router.push(RoutePaths.verificationRejectedPath(model.id));
      } else if (s == 'resubmit_required') {
        stopStatusPolling();
        final failingIds = model.documents
            .where((d) => d.needsReplacement)
            .map((d) => d.id)
            .where((id) => id != null)
            .cast<String>()
            .toList();
        router.push(
          RoutePaths.verificationRejectedPath(model.id),
          extra: {'resubmit': true, 'failedDocumentIds': failingIds},
        );
      }
    } catch (e) {
      // ignore transient polling errors but set error state
      state = state.copyWith(error: _userFacingError(e));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    stopStatusPolling();
    super.dispose();
  }

  List<String> _requiredForRole(String? role) {
    final t = (role ?? 'resident').toLowerCase();
    if (t == 'owner' || t == 'ownership') {
      return ['government_id', 'ownership'];
    }
    if (t == 'tenant' || t == 'tenant_lease') {
      return ['government_id', 'tenant_lease'];
    }
    return ['government_id'];
  }

  /// Maps UI/onboarding role labels to backend VerificationType enum values.
  String _apiVerificationType(String? role) {
    final t = (role ?? 'resident').toLowerCase();
    if (t == 'owner' || t == 'ownership') return 'ownership';
    if (t == 'tenant' || t == 'tenant_lease') return 'tenant_lease';
    return t;
  }

  VerificationSubmissionStatus _mapStatus(String status) {
    return switch (status) {
      'processing' => VerificationSubmissionStatus.processing,
      'pending' ||
      'pending_review' => VerificationSubmissionStatus.pendingReview,
      'resubmit_required' => VerificationSubmissionStatus.resubmitRequired,
      'approved' => VerificationSubmissionStatus.approved,
      'rejected' => VerificationSubmissionStatus.rejected,
      _ => VerificationSubmissionStatus.submitted,
    };
  }

  String _userFacingError(Object error) {
    if (error is DioException) {
      logDioException(error);
      return mapDioException(error).message;
    }
    return apiErrorFrom(error).message;
  }
}
