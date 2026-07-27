import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api_resilience.dart';
import '../../../routes/route_paths.dart';
import '../../../services/api/dio_provider.dart';
import '../../../core/debug/auth_debug.dart';
import '../../auth/models/auth_session.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/resident_session.dart';
import '../services/onboarding_service.dart';

bool isDuplicatePendingUnitClaimError(Object error) {
  if (error is! DioException) return false;
  final data = error.response?.data;
  return data is Map && data['error'] == 'duplicate_pending_claim';
}

bool hasPendingClaimForUnit(ResidentSession? resident, String unitId) {
  if (resident == null) return false;
  return resident.pendingClaims.any(
    (c) => c.unitId == unitId && c.status.toLowerCase() == 'pending',
  );
}

String? resolveBuildingIdForUnit(AuthSession session, String unitId) {
  final resident = session.resident;
  if (resident == null) return null;

  for (final claim in resident.pendingClaims) {
    if (claim.unitId == unitId && claim.buildingId != null) {
      return claim.buildingId;
    }
  }

  final latest = resident.latestClaim;
  if (latest != null && latest.unitId == unitId && latest.buildingId != null) {
    return latest.buildingId;
  }

  final occupancyMatches = resident.occupancies
      .where((o) => o.unitId == unitId)
      .toList();
  if (occupancyMatches.isNotEmpty) {
    return occupancyMatches.first.buildingId;
  }

  return resident.residentBuildings.firstOrNull?.id;
}

Future<void> submitUnitClaimOrResume({
  required WidgetRef ref,
  required String unitId,
  required String requestedRole,
  String? notes,
  String? relationshipType,
  String? proofType,
  bool? ownerLivesInUnit,
}) async {
  if (hasPendingClaimForUnit(ref.read(authProvider).resident, unitId)) {
    return;
  }

  try {
    await ref
        .read(onboardingServiceProvider)
        .submitUnitClaim(
          unitId: unitId,
          requestedRole: requestedRole,
          notes: notes,
          relationshipType: relationshipType,
          proofType: proofType,
          ownerLivesInUnit: ownerLivesInUnit,
        );
  } on DioException catch (error) {
    logDioException(error);
    if (!isDuplicatePendingUnitClaimError(error)) rethrow;
  }
}

Future<void> pushVerificationDocuments({
  required BuildContext context,
  required WidgetRef ref,
  required String unitId,
  required String verificationType,
  String postSubmitRoute = RoutePaths.pendingApproval,
}) async {
  final buildingId = resolveBuildingIdForUnit(ref.read(authProvider), unitId);
  await context.push(
    RoutePaths.verificationDocuments,
    extra: {
      'buildingId': buildingId,
      'unitId': unitId,
      'verificationType': verificationType,
      'postSubmitRoute': postSubmitRoute,
    },
  );
}

String verificationTypeForClaimRole(String role) {
  return switch (role.toLowerCase()) {
    'owner' => 'ownership',
    'tenant' => 'tenant',
    _ => 'ownership',
  };
}

Future<bool> resubmitClaimVerification({
  required BuildContext context,
  required WidgetRef ref,
  required ClaimSummary claim,
}) async {
  final unitId = claim.unitId;
  if (unitId == null || unitId.isEmpty) {
    throw StateError('Missing unit for this claim.');
  }

  final requestedRole = claim.requestedRole.toLowerCase();
  final ownerLivesInUnit = claim.ownerLivesInUnit;
  if (requestedRole == 'owner' && ownerLivesInUnit == null) {
    unawaited(context.push(RoutePaths.ownerOccupancyPath(unitId)));
    return false;
  }

  await submitUnitClaimOrResume(
    ref: ref,
    unitId: unitId,
    requestedRole: claim.requestedRole,
    ownerLivesInUnit: ownerLivesInUnit,
  );

  if (!context.mounted) return false;

  await pushVerificationDocuments(
    context: context,
    ref: ref,
    unitId: unitId,
    verificationType: verificationTypeForClaimRole(claim.requestedRole),
  );

  return true;
}

String userFacingClaimErrorMessage(Object error) {
  if (error is DioException) {
    logDioException(error);
    return mapDioException(error).message;
  }
  return apiErrorFrom(error).message;
}

ClaimSummary? pendingTenantClaimForVerification(ResidentSession? resident) {
  if (resident == null) return null;

  ClaimSummary? match;
  for (final claim in resident.pendingClaims) {
    if (claim.status.toLowerCase() != 'pending') continue;
    if (claim.requestedRole.toLowerCase() != 'tenant') continue;
    match = claim.toSummary();
  }

  final latest = resident.latestClaim;
  if (latest != null &&
      latest.status.toLowerCase() == 'pending' &&
      latest.requestedRole.toLowerCase() == 'tenant') {
    final alreadyListed = resident.pendingClaims.any(
      (claim) => claim.id == latest.id,
    );
    if (!alreadyListed) {
      match ??= latest;
    }
  }

  return match;
}

bool tenantClaimNeedsVerification(AuthSession session) {
  final claim = pendingTenantClaimForVerification(session.resident);
  if (claim == null) return false;

  final unitId = claim.unitId;
  if (unitId == null || unitId.isEmpty) return false;

  final activeVerification = session.resident?.activeVerification;
  if (activeVerification == null) return true;

  return activeVerification.unitId != unitId;
}

String tenantVerificationDocumentsPath({
  required String unitId,
  String verificationType = 'tenant',
  String? buildingId,
}) {
  final params = <String, String>{
    'unitId': unitId,
    'verificationType': verificationType,
    if (buildingId != null && buildingId.isNotEmpty) 'buildingId': buildingId,
  };
  return Uri(
    path: RoutePaths.verificationDocuments,
    queryParameters: params,
  ).toString();
}

Future<void> submitTenantClaimAndOpenVerification({
  required BuildContext context,
  required WidgetRef ref,
  required String unitId,
}) async {
  await submitUnitClaimOrResume(
    ref: ref,
    unitId: unitId,
    requestedRole: 'tenant',
  );
  if (!context.mounted) return;

  await pushVerificationDocuments(
    context: context,
    ref: ref,
    unitId: unitId,
    verificationType: 'tenant',
  );
}
