import '../auth/models/auth_session.dart';
import '../../routes/route_paths.dart';
import 'utils/unit_claim_flow.dart';

bool hasRejectedUnitClaim(AuthSession auth) {
  final claim = auth.resident?.latestClaim;
  return claim?.status.toLowerCase() == 'rejected';
}

/// Resolves where an authenticated resident should land in the onboarding funnel.
String? onboardingResumeRoute(AuthSession auth, String location) {
  if (!auth.isAuthenticated) return null;

  if (location.startsWith('/join/unit/') ||
      location == RoutePaths.acceptUnitInvite ||
      location == RoutePaths.requestAccessToUnit ||
      location == RoutePaths.myRequests ||
      location.startsWith('/units/') &&
          location.endsWith('/household/join-request')) {
    return null;
  }

  if (auth.isVerified) {
    const onboardingPaths = {
      RoutePaths.joinBuilding,
      RoutePaths.selectUnit,
      RoutePaths.ownerOccupancy,
      RoutePaths.pendingApproval,
      RoutePaths.rejectedApproval,
      RoutePaths.joinHouseholdSelectRole,
      RoutePaths.joinHouseholdWaiting,
      RoutePaths.requestAccessToUnit,
      RoutePaths.myRequests,
      RoutePaths.acceptUnitInvite,
    };
    if (onboardingPaths.contains(location) ||
        location.startsWith('/onboarding/relationship/') ||
        location.startsWith('/onboarding/owner-occupancy/') ||
        location.startsWith('/onboarding/tenant-verify/') ||
        location.startsWith('/onboarding/resident-join/')) {
      return RoutePaths.home;
    }
    return null;
  }

  if (auth.isPendingApproval &&
      auth.onboardingState != 'rejected' &&
      !hasRejectedUnitClaim(auth)) {
    if (tenantClaimNeedsVerification(auth)) {
      final claim = pendingTenantClaimForVerification(auth.resident);
      final unitId = claim?.unitId;
      if (unitId != null && unitId.isNotEmpty) {
        if (_isTenantVerificationRoute(location)) return null;
        return tenantVerificationDocumentsPath(
          unitId: unitId,
          buildingId: claim?.buildingId,
        );
      }
    }

    if (location == RoutePaths.pendingApproval ||
        location == RoutePaths.verificationDocuments ||
        location.startsWith('${RoutePaths.verificationDocuments}?') ||
        location.startsWith('/verification/') ||
        location.startsWith('/onboarding/owner-occupancy/') ||
        location.startsWith('/join/unit/') ||
        location == RoutePaths.requestAccessToUnit ||
        location == RoutePaths.myRequests ||
        (location.startsWith('/units/') &&
            location.endsWith('/household/join-request')) ||
        location == RoutePaths.householdJoinRequest ||
        location == RoutePaths.acceptUnitInvite) {
      return null;
    }
    return RoutePaths.pendingApproval;
  }

  if (auth.onboardingState == 'rejected' || hasRejectedUnitClaim(auth)) {
    if (location == RoutePaths.pendingApproval ||
        location == RoutePaths.rejectedApproval ||
        location == RoutePaths.verificationDocuments ||
        location.startsWith('/verification/') ||
        location.startsWith('/onboarding/owner-occupancy/') ||
        location == RoutePaths.requestAccessToUnit ||
        location == RoutePaths.myRequests ||
        (location.startsWith('/units/') &&
            location.endsWith('/household/join-request')) ||
        location == RoutePaths.householdJoinRequest) {
      return null;
    }
    return RoutePaths.pendingApproval;
  }

  final activeVer = auth.resident?.activeVerification;
  if (activeVer != null) {
    final vid = activeVer.id;
    final vs = activeVer.status.toLowerCase();

    if (vs == 'processing') {
      final path = RoutePaths.verificationProcessingPath(vid);
      return location == path ? null : path;
    }
    if (vs == 'pending' ||
        vs == 'pending_review' ||
        vs == 'under_review' ||
        vs == 'manual_review') {
      final path = RoutePaths.verificationPendingPath(vid);
      return location == path ? null : path;
    }
    if (vs == 'resubmit_required' || vs == 'rejected') {
      final path = RoutePaths.verificationRejectedPath(vid);
      return location == path ? null : path;
    }
  }

  final state = auth.onboardingState;

  if (state == 'joined_building') {
    if (tenantClaimNeedsVerification(auth)) {
      final claim = pendingTenantClaimForVerification(auth.resident);
      final unitId = claim?.unitId;
      if (unitId != null &&
          unitId.isNotEmpty &&
          !_isTenantVerificationRoute(location)) {
        return tenantVerificationDocumentsPath(
          unitId: unitId,
          buildingId: claim?.buildingId,
        );
      }
    }
    if (_isOnboardingFunnelRoute(location)) return null;
    return RoutePaths.selectUnit;
  }

  if (state == 'unassigned' || auth.needsOnboarding) {
    if (_isOnboardingFunnelRoute(location)) return null;
    return RoutePaths.joinBuilding;
  }

  return null;
}

bool _isOnboardingFunnelRoute(String location) {
  if (location == RoutePaths.joinBuilding ||
      location == RoutePaths.selectUnit ||
      location == RoutePaths.ownerOccupancy ||
      location == RoutePaths.pendingApproval ||
      location == RoutePaths.rejectedApproval ||
      location == RoutePaths.joinHouseholdSelectRole ||
      location == RoutePaths.joinHouseholdWaiting ||
      location == RoutePaths.requestAccessToUnit ||
      location == RoutePaths.myRequests ||
      (location.startsWith('/units/') &&
          location.endsWith('/household/join-request')) ||
      location == RoutePaths.householdJoinRequest ||
      location == RoutePaths.acceptUnitInvite ||
      location == RoutePaths.verificationDocuments ||
      location.startsWith('${RoutePaths.verificationDocuments}?') ||
      location.startsWith('/verification/')) {
    return true;
  }
  if (location.startsWith('/onboarding/relationship/') ||
      location.startsWith('/onboarding/owner-occupancy/') ||
      location.startsWith('/onboarding/tenant-verify/') ||
      location.startsWith('/onboarding/resident-join/')) {
    return true;
  }
  return false;
}

String relationshipPath(String unitId) => '/onboarding/relationship/$unitId';

String tenantVerifyOptionsPath(String unitId) =>
    '/onboarding/tenant-verify/$unitId';

String tenantInvitationMethodsPath(String unitId) =>
    '/onboarding/tenant-verify/$unitId/invitation';

String residentJoinOptionsPath(String unitId) =>
    '/onboarding/resident-join/$unitId';

bool _isTenantVerificationRoute(String location) {
  if (location == RoutePaths.verificationDocuments ||
      location.startsWith('${RoutePaths.verificationDocuments}?')) {
    return true;
  }
  if (location.startsWith('/onboarding/tenant-verify/')) return true;
  if (location.startsWith('/verification/')) return true;
  return false;
}
