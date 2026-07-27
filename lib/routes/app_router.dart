import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/models/auth_session.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/auth/utils/property_access.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/announcements/screens/announcement_detail_screen.dart';
import '../features/announcements/screens/announcements_list_screen.dart';
import '../features/amenities/screens/amenities_list_screen.dart';
import '../features/amenities/screens/amenity_detail_screen.dart';
import '../features/amenities/screens/create_reservation_screen.dart';
import '../features/amenities/screens/my_reservations_screen.dart';
import '../features/amenities/services/amenities_service.dart';
import '../features/guest_suites/screens/guest_suite_reservation_detail_screen.dart';
import '../features/guest_suites/screens/guest_suite_detail_screen.dart';
import '../features/guest_suites/screens/guest_suite_reservation_screen.dart';
import '../features/guest_suites/screens/guest_suite_screen.dart';
import '../features/ai/local_ai/presentation/local_ai_debug_page.dart';
import '../features/visitor_parking/screens/create_visitor_pass_screen.dart';
import '../features/parking/screens/my_parking_screen.dart';
import '../features/billing/screens/billing_screen.dart';
import '../features/billing/screens/billing_invoice_detail_screen.dart';
import '../features/billing/screens/billing_invoices_screen.dart';
import '../features/billing/screens/billing_payments_screen.dart';
import '../features/billing/screens/billing_statements_screen.dart';
import '../features/verifications/screens/verification_center_screen.dart';
import '../features/verification/screens/verification_documents_screen.dart';
import '../features/verification/screens/verification_processing_screen.dart';
import '../features/verification/screens/verification_pending_screen.dart';
import '../features/verification/screens/verification_approved_screen.dart';
import '../features/verification/screens/verification_rejected_screen.dart';
import '../features/moves/screens/move_center_screen.dart';
import '../features/theme_engine/presentation/screens/theme_selector_screen.dart';
import '../features/visitor_parking/screens/visitor_pass_detail_screen.dart';
import '../features/visitor_parking/screens/visitor_parking_list_screen.dart';
import '../features/home/screens/resident_home_screen.dart';
import '../features/calendar/screens/resident_calendar_screen.dart';
import '../features/calendar/screens/add_calendar_reminder_screen.dart';
import '../features/home/screens/services_hub_screen.dart';
import '../features/resident_assistant/screens/resident_assistant_screen.dart';
import '../features/conversations/screens/service_center_screen.dart';
import '../features/units/screens/my_unit_screen.dart';
import '../features/buildings/screens/join_building_screen.dart';
import '../core/roles/app_role.dart';
import '../core/roles/app_role_provider.dart';
import '../features/home/home_shell.dart';
import '../features/staff/models/staff_task.dart';
import '../features/assets/screens/staff_asset_detail_screen.dart';
import '../features/contractors/screens/staff_contractors_screen.dart';
import '../features/inventory/screens/staff_inventory_alerts_screen.dart';
import '../features/inventory/screens/staff_inventory_detail_screen.dart';
import '../features/inventory/screens/staff_inventory_screen.dart';
import '../features/staff/screens/manager_placeholder_screen.dart';
import '../features/staff/screens/staff_building_os_screen.dart';
import '../features/staff/screens/staff_home_screen.dart';
import '../features/staff/screens/staff_messages_screen.dart';
import '../features/staff/screens/staff_profile_screen.dart';
import '../features/staff/screens/staff_task_detail_screen.dart';
import '../features/staff/screens/staff_my_day_screen.dart';
import '../features/staff/screens/staff_pm_screen.dart';
import '../features/staff/screens/staff_photos_screen.dart';
import '../features/staff/screens/staff_shift_screen.dart';
import '../features/staff/screens/staff_tasks_screen.dart';
import '../features/staff/shell/staff_home_shell.dart';
import '../widgets/keep_alive_tab.dart';
import '../features/notifications/screens/notifications_screen.dart';
import '../features/notifications/screens/resource_unavailable_screen.dart';
import '../features/push/screens/notification_settings_screen.dart';
import '../core/active_building_provider.dart';
import '../features/household_join/screens/join_household_select_role_screen.dart';
import '../features/household_join/screens/join_household_waiting_screen.dart';
import '../features/household_join/screens/access_requests_screen.dart';
import '../features/household_join/screens/my_requests_screen.dart';
import '../features/household_join/screens/request_access_to_unit_screen.dart';
import '../features/onboarding/onboarding_resume.dart';
import '../features/onboarding/screens/owner_occupancy_screen.dart';
import '../features/onboarding/screens/pending_approval_screen.dart';
import '../features/onboarding/screens/rejected_approval_screen.dart';
import '../features/onboarding/screens/relationship_screen.dart';
import '../features/onboarding/screens/resident_join_options_screen.dart';
import '../features/onboarding/screens/select_unit_screen.dart';
import '../features/onboarding/screens/tenant_verification_options_screen.dart';
import '../features/profile/screens/profile_screen.dart';
import '../features/splash/splash_screen.dart';
import '../features/maintenance/screens/create_maintenance_screen.dart';
import '../features/maintenance/screens/maintenance_detail_screen.dart';
import '../features/maintenance/screens/maintenance_list_screen.dart';
import '../features/conversations/screens/conversation_list_screen.dart';
import '../features/conversations/screens/conversation_detail_screen.dart';
import '../features/conversations/screens/create_conversation_screen.dart';
import '../features/units/providers/pending_invitation_provider.dart';
import '../features/units/screens/household_dashboard_screen.dart';
import '../features/units/screens/primary_tenant_invite_screen.dart';
import '../features/units/screens/ownership_transfer_request_screen.dart';
import '../features/units/screens/unit_invite_public_preview_screen.dart';
import '../features/units/screens/units_screen.dart';
import '../features/lost_found/screens/lost_found_detail_screen.dart';
import '../features/lost_found/screens/lost_found_form_screen.dart';
import '../features/lost_found/screens/lost_found_list_screen.dart';
import '../features/lost_found/screens/my_lost_found_screen.dart';
import 'route_paths.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

String? _onboardingRedirect(AuthSession auth, String location) {
  return onboardingResumeRoute(auth, location);
}

String _homeForRole(AppRole role) {
  return switch (role) {
    AppRole.resident => RoutePaths.home,
    AppRole.staff => RoutePaths.staffHome,
    AppRole.manager => RoutePaths.managerHome,
  };
}

bool _isResidentTabRoute(String location) {
  return location == RoutePaths.home ||
      location == RoutePaths.calendar ||
      location == RoutePaths.services ||
      location == RoutePaths.assistant ||
      location == RoutePaths.myUnit ||
      location == RoutePaths.chat;
}

bool _isStaffTabRoute(String location) {
  return location == RoutePaths.staffHome ||
      location == RoutePaths.staffTasks ||
      location == RoutePaths.staffMessages ||
      location == RoutePaths.staffBuildingOs ||
      location == RoutePaths.staffProfile;
}

bool _isPublicInviteRoute(GoRouterState state) {
  final location = state.matchedLocation;
  if (location.startsWith('/join/unit/')) {
    final token = state.pathParameters['token'];
    return token != null && token.isNotEmpty;
  }
  if (location == RoutePaths.acceptUnitInvite) {
    final token = state.uri.queryParameters['token'];
    return token != null && token.isNotEmpty;
  }
  return false;
}

String? _pendingInviteDestination(String? token) {
  if (token == null || token.isEmpty) return null;
  return RoutePaths.joinUnitInvitePath(token);
}

bool _pathStartsWith(String location, String prefix) {
  return location == prefix || location.startsWith('$prefix/');
}

String? _accessGuardRedirect({
  required String location,
  required PropertyAccess access,
  String? unitId,
}) {
  if (_pathStartsWith(location, RoutePaths.billing) &&
      !access.canViewFinancials) {
    return RoutePaths.home;
  }
  if (_pathStartsWith(location, RoutePaths.maintenance) &&
      !access.canCreateMaintenance) {
    return RoutePaths.home;
  }
  if (_pathStartsWith(location, RoutePaths.amenities) &&
      !access.canReserveAmenities) {
    return RoutePaths.home;
  }
  if (_pathStartsWith(location, RoutePaths.guestSuites) &&
      !access.canUseGuestSuite) {
    return RoutePaths.home;
  }
  if (_pathStartsWith(location, RoutePaths.visitorParking) &&
      !access.canUseVisitorParking) {
    return RoutePaths.home;
  }
  if (_pathStartsWith(location, RoutePaths.moves) &&
      !access.canAccessMoveCenter) {
    return RoutePaths.home;
  }
  if (_pathStartsWith(location, RoutePaths.household)) {
    final canOpenHousehold =
        access.canManageHousehold ||
        access.canManageProperty ||
        access.isCurrentOccupant ||
        access.hasActiveOccupancy;
    if (!canOpenHousehold) return RoutePaths.home;
  }
  if (_pathStartsWith(location, RoutePaths.accessRequests) &&
      !(access.canManageHousehold || access.canManageProperty)) {
    return RoutePaths.home;
  }
  if (_pathStartsWith(location, RoutePaths.primaryTenantSlot) &&
      !access.canManageProperty) {
    return RoutePaths.home;
  }
  if (_pathStartsWith(location, RoutePaths.createReservation) &&
      !access.canReserveAmenities) {
    return RoutePaths.home;
  }
  if (_pathStartsWith(location, RoutePaths.createVisitorPass) &&
      !access.canUseVisitorParking) {
    return RoutePaths.home;
  }
  if (_pathStartsWith(location, RoutePaths.createMaintenance) &&
      !access.canCreateMaintenance) {
    return RoutePaths.home;
  }
  return null;
}

bool _isInviteRouteForToken(GoRouterState state, String token) {
  if (state.matchedLocation.startsWith('/join/unit/')) {
    return state.pathParameters['token'] == token;
  }
  if (state.matchedLocation == RoutePaths.acceptUnitInvite) {
    return state.uri.queryParameters['token'] == token;
  }
  return false;
}

StaffTaskKind _staffTaskKindFromParam(String value) {
  return StaffTaskKind.values.firstWhere(
    (k) => k.value == value,
    orElse: () => StaffTaskKind.workOrder,
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: RoutePaths.splash,
    refreshListenable: _AuthRefreshListenable(ref),
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final role = ref.read(appRoleProvider);
      final pendingToken = ref.read(pendingInvitationProvider);
      final location = state.matchedLocation;
      final isSplash = location == RoutePaths.splash;
      final isAuthRoute =
          location == RoutePaths.login || location == RoutePaths.register;
      final pendingInvitePath = _pendingInviteDestination(pendingToken);

      if (location == RoutePaths.acceptUnitInvite) {
        final token = state.uri.queryParameters['token'];
        if (token != null && token.isNotEmpty) {
          return RoutePaths.joinUnitInvitePath(token);
        }
      }

      if (auth.isLoading) {
        if (isSplash || isAuthRoute) {
          return null;
        }
        return RoutePaths.splash;
      }

      if (!auth.isAuthenticated) {
        if (isSplash) return null;
        if (isAuthRoute) return null;
        if (_isPublicInviteRoute(state)) return null;
        if (pendingInvitePath != null) {
          return pendingInvitePath;
        }
        return RoutePaths.login;
      }

      if (isAuthRoute) {
        if (pendingInvitePath != null) {
          return pendingInvitePath;
        }
        final redirect = state.uri.queryParameters['redirect'];
        if (redirect != null && redirect.isNotEmpty) {
          return _onboardingRedirect(auth, redirect) ?? redirect;
        }
        final home = _homeForRole(role);
        return _onboardingRedirect(auth, home) ?? home;
      }

      if (pendingInvitePath != null &&
          pendingToken != null &&
          !_isInviteRouteForToken(state, pendingToken)) {
        return pendingInvitePath;
      }

      final onboarding = _onboardingRedirect(auth, location);
      if (onboarding != null) return onboarding;

      final access = PropertyAccess.fromSession(
        session: auth.resident,
        buildingId: ref.read(activeBuildingIdProvider),
        unitId: state.pathParameters['unitId'],
      );
      final accessRedirect = _accessGuardRedirect(
        location: location,
        access: access,
        unitId: state.pathParameters['unitId'],
      );
      if (accessRedirect != null) {
        return accessRedirect;
      }

      if (auth.isVerified) {
        if (role == AppRole.staff && _isResidentTabRoute(location)) {
          return RoutePaths.staffHome;
        }
        if (role == AppRole.resident &&
            (location.startsWith('/staff') ||
                location.startsWith('/manager'))) {
          return RoutePaths.home;
        }
        if (role == AppRole.manager &&
            (_isResidentTabRoute(location) || _isStaffTabRoute(location))) {
          return RoutePaths.managerHome;
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: RoutePaths.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RoutePaths.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: RoutePaths.joinBuilding,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const JoinBuildingScreen(),
      ),
      GoRoute(
        path: RoutePaths.selectUnit,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SelectUnitScreen(),
      ),
      GoRoute(
        path: '/onboarding/relationship/:unitId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            RelationshipScreen(unitId: state.pathParameters['unitId']!),
      ),
      GoRoute(
        path: RoutePaths.ownerOccupancy,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            OwnerOccupancyScreen(unitId: state.pathParameters['unitId']!),
      ),
      GoRoute(
        path: '/onboarding/tenant-verify/:unitId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => TenantVerificationOptionsScreen(
          unitId: state.pathParameters['unitId']!,
        ),
      ),
      GoRoute(
        path: '/onboarding/resident-join/:unitId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            ResidentJoinOptionsScreen(unitId: state.pathParameters['unitId']!),
      ),
      GoRoute(
        path: RoutePaths.pendingApproval,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PendingApprovalScreen(),
      ),
      GoRoute(
        path: RoutePaths.rejectedApproval,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const RejectedApprovalScreen(),
      ),
      GoRoute(
        path: RoutePaths.joinHouseholdSelectRole,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          var unitId = '';
          String? initialRole;
          if (extra is Map) {
            unitId = extra['unitId']?.toString() ?? '';
            initialRole = extra['requestedRole']?.toString();
          } else if (extra is String) {
            unitId = extra;
          }
          return JoinHouseholdSelectRoleScreen(
            unitId: unitId,
            initialRole: initialRole,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.joinHouseholdWaiting,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const JoinHouseholdWaitingScreen(),
      ),
      GoRoute(
        path: RoutePaths.householdJoinRequest,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const RequestAccessToUnitScreen(),
      ),
      GoRoute(
        path: RoutePaths.requestAccessToUnit,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const RequestAccessToUnitScreen(),
      ),
      GoRoute(
        path: RoutePaths.myRequests,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const MyRequestsScreen(),
      ),
      GoRoute(
        path: RoutePaths.accessRequests,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AccessRequestsScreen(),
      ),
      GoRoute(
        path: RoutePaths.chat,
        redirect: (context, state) => RoutePaths.myUnit,
      ),
      GoRoute(
        path: RoutePaths.serviceCenter,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ServiceCenterScreen(),
      ),
      GoRoute(
        path: '${RoutePaths.conversations}/type/:type',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final type = state.pathParameters['type']!;
          final title = switch (type) {
            'maintenance' => 'Maintenance',
            'billing' => 'Billing',
            'parking' => 'Parking',
            'access' => 'Access',
            'move' => 'Move requests',
            _ => 'Building office',
          };
          return ConversationListScreen(type: type, title: title);
        },
      ),
      GoRoute(
        path: '${RoutePaths.conversations}/new/:type',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            CreateConversationScreen(type: state.pathParameters['type']!),
      ),
      GoRoute(
        path: '${RoutePaths.conversations}/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            ConversationDetailScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: RoutePaths.maintenance,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const MaintenanceListScreen(),
      ),
      GoRoute(
        path: RoutePaths.units,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const UnitsScreen(),
      ),
      GoRoute(
        path: RoutePaths.createMaintenance,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const CreateMaintenanceScreen(),
      ),
      GoRoute(
        path: RoutePaths.joinUnitInvite,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => UnitInvitePublicPreviewScreen(
          token: state.pathParameters['token']!,
        ),
      ),
      GoRoute(
        path: RoutePaths.acceptUnitInvite,
        parentNavigatorKey: _rootNavigatorKey,
        redirect: (context, state) {
          final token = state.uri.queryParameters['token'];
          if (token != null && token.isNotEmpty) {
            return RoutePaths.joinUnitInvitePath(token);
          }
          return RoutePaths.home;
        },
      ),
      GoRoute(
        path: RoutePaths.household,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            HouseholdDashboardScreen(unitId: state.pathParameters['unitId']!),
        routes: [
          GoRoute(
            path: 'join-request',
            parentNavigatorKey: _rootNavigatorKey,
            builder: (context, state) => const RequestAccessToUnitScreen(),
          ),
        ],
      ),
      GoRoute(
        path: RoutePaths.ownershipTransfer,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return OwnershipTransferRequestScreen(
            unitId: state.pathParameters['unitId']!,
            initialNewOwnerUserId: extra?['newOwnerUserId']?.toString(),
            initialNewOwnerEmail: extra?['newOwnerEmail']?.toString(),
            initialNewOwnerName: extra?['newOwnerName']?.toString(),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.householdMemberPermissions,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => HouseholdMemberDetailsScreen(
          unitId: state.pathParameters['unitId']!,
          memberId: state.pathParameters['memberId']!,
        ),
      ),
      GoRoute(
        path: RoutePaths.primaryTenantSlot,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            PrimaryTenantInviteScreen(unitId: state.pathParameters['unitId']!),
      ),
      GoRoute(
        path: RoutePaths.maintenanceDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            MaintenanceDetailScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: RoutePaths.announcementsList,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AnnouncementsListScreen(),
      ),
      GoRoute(
        path: RoutePaths.announcementDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => AnnouncementDetailScreen(
          announcementId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: RoutePaths.amenities,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AmenitiesListScreen(),
      ),
      GoRoute(
        path: RoutePaths.myReservations,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const MyReservationsScreen(),
      ),
      GoRoute(
        path: RoutePaths.editReservation,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final reservation = state.extra as AmenityReservation?;
          if (reservation == null) {
            return const CupertinoPageScaffold(
              child: SafeArea(
                child: Center(child: Text('Reservation data is unavailable.')),
              ),
            );
          }

          return CreateReservationScreen(
            amenityId: reservation.amenityId,
            editingReservation: reservation,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.amenityDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            AmenityDetailScreen(amenityId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: RoutePaths.createReservation,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            CreateReservationScreen(amenityId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: RoutePaths.guestSuites,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const GuestSuiteScreen(),
      ),
      GoRoute(
        path: RoutePaths.guestSuiteReservationDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => GuestSuiteReservationDetailScreen(
          reservationId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: RoutePaths.guestSuiteDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            GuestSuiteDetailScreen(suiteId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: RoutePaths.guestSuiteReserve,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            GuestSuiteReservationScreen(suiteId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: RoutePaths.billing,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const BillingScreen(),
      ),
      GoRoute(
        path: RoutePaths.billingInvoices,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const BillingInvoicesScreen(),
      ),
      GoRoute(
        path: RoutePaths.billingPayments,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const BillingPaymentsScreen(),
      ),
      GoRoute(
        path: RoutePaths.billingStatements,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const BillingStatementsScreen(),
      ),
      GoRoute(
        path: RoutePaths.billingInvoiceDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            BillingInvoiceDetailScreen(invoiceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: RoutePaths.verifications,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const VerificationCenterScreen(),
      ),
      GoRoute(
        path: RoutePaths.verificationDocuments,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          final query = state.uri.queryParameters;
          if (extra is Map<String, dynamic>) {
            return VerificationDocumentsScreen(
              buildingId: extra['buildingId'] as String?,
              unitId: extra['unitId'] as String?,
              verificationType: extra['verificationType'] as String?,
              aiVerificationEnabled: extra['aiVerificationEnabled'] as bool?,
              resubmitMode:
                  (extra['resubmit'] as bool?) ??
                  (extra['resubmitMode'] as bool? ?? false),
              verificationId: extra['verificationId'] as String?,
              failedDocumentIds: (extra['failedDocumentIds'] as List?)
                  ?.cast<String>(),
              postSubmitRoute: extra['postSubmitRoute'] as String?,
            );
          }

          return VerificationDocumentsScreen(
            buildingId: query['buildingId'],
            unitId: query['unitId'],
            verificationType: query['verificationType'],
            postSubmitRoute: query['postSubmitRoute'],
          );
        },
      ),
      GoRoute(
        path: RoutePaths.verificationProcessing,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => VerificationProcessingScreen(
          verificationId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: RoutePaths.verificationPending,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          final mode = extra is Map<String, dynamic>
              ? extra['mode'] as String?
              : null;
          return VerificationPendingScreen(
            verificationId: state.pathParameters['id'] ?? '',
            mode: mode,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.verificationApproved,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => VerificationApprovedScreen(
          verificationId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: RoutePaths.verificationRejected,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          bool resubmitMode = false;
          List<String>? failedDocumentIds;
          if (extra is Map<String, dynamic>) {
            resubmitMode = extra['resubmit'] as bool? ?? false;
            failedDocumentIds = (extra['failedDocumentIds'] as List?)
                ?.cast<String>();
          }
          return VerificationRejectedScreen(
            verificationId: state.pathParameters['id'] ?? '',
            resubmitMode: resubmitMode,
            failedDocumentIds: failedDocumentIds,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.moves,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const MoveCenterScreen(),
      ),
      GoRoute(
        path: RoutePaths.themeStudio,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ThemeSelectorScreen(),
      ),
      GoRoute(
        path: RoutePaths.lostFound,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LostFoundListScreen(),
      ),
      GoRoute(
        path: RoutePaths.myLostFound,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const MyLostFoundScreen(),
      ),
      GoRoute(
        path: RoutePaths.newLostItem,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            const LostFoundFormScreen(itemState: 'lost'),
      ),
      GoRoute(
        path: RoutePaths.newFoundItem,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            const LostFoundFormScreen(itemState: 'found'),
      ),
      GoRoute(
        path: RoutePaths.lostFoundDetailPath,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            LostFoundDetailScreen(itemId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: RoutePaths.myParking,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const MyParkingScreen(),
      ),
      GoRoute(
        path: RoutePaths.visitorParking,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const VisitorParkingListScreen(),
      ),
      GoRoute(
        path: RoutePaths.createVisitorPass,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const CreateVisitorPassScreen(),
      ),
      GoRoute(
        path: RoutePaths.visitorPassDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => VisitorPassDetailScreen(
          passId: state.pathParameters['id']!,
          initialQrToken: state.extra as String?,
        ),
      ),
      GoRoute(
        path: RoutePaths.resourceUnavailable,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          final map = extra is Map<String, dynamic> ? extra : null;
          return ResourceUnavailableScreen(
            path: map?['path'] as String?,
            reason: map?['reason'] as String?,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.notificationSettings,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: RoutePaths.notifications,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: RoutePaths.services,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ServicesHubScreen(),
      ),
      GoRoute(
        path: RoutePaths.calendarReminder,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AddCalendarReminderScreen(),
      ),
      GoRoute(
        path: RoutePaths.profile,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: RoutePaths.localAiDebug,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LocalAiDebugPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            HomeShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.home,
                builder: (context, state) =>
                    const KeepAliveTab(child: ResidentHomeScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.calendar,
                builder: (context, state) =>
                    const KeepAliveTab(child: ResidentCalendarScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.myUnit,
                builder: (context, state) =>
                    const KeepAliveTab(child: MyUnitScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.assistant,
                builder: (context, state) =>
                    const KeepAliveTab(child: ResidentAssistantScreen()),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: RoutePaths.managerHome,
        builder: (context, state) => const ManagerPlaceholderScreen(),
      ),
      GoRoute(
        path: '/staff/tasks/:kind/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => StaffTaskDetailScreen(
          kind: _staffTaskKindFromParam(state.pathParameters['kind']!),
          taskId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: RoutePaths.staffMyDay,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => StaffMyDayScreen(
          initialSection: state.uri.queryParameters['section'],
        ),
      ),
      GoRoute(
        path: RoutePaths.staffPreventiveMaintenance,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const StaffPmScreen(),
      ),
      GoRoute(
        path: RoutePaths.staffShift,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const StaffShiftScreen(),
      ),
      GoRoute(
        path: RoutePaths.staffPhotos,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const StaffPhotosScreen(),
      ),
      GoRoute(
        path: RoutePaths.staffAssetLookup,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            StaffAssetDetailScreen(qrToken: state.uri.queryParameters['token']),
      ),
      GoRoute(
        path: '/staff/assets/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            StaffAssetDetailScreen(assetId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/staff/contractors',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const StaffContractorsScreen(),
      ),
      GoRoute(
        path: '/staff/contractors/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => StaffContractorDetailScreen(
          contractorId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: RoutePaths.staffInventory,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const StaffInventoryScreen(),
      ),
      GoRoute(
        path: '/staff/inventory/alerts',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const StaffInventoryAlertsScreen(),
      ),
      GoRoute(
        path: '/staff/inventory/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            StaffInventoryDetailScreen(itemId: state.pathParameters['id']!),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            StaffHomeShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.staffHome,
                builder: (context, state) =>
                    const KeepAliveTab(child: StaffHomeScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.staffTasks,
                builder: (context, state) =>
                    const KeepAliveTab(child: StaffTasksScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.staffMessages,
                builder: (context, state) =>
                    const KeepAliveTab(child: StaffMessagesScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.staffBuildingOs,
                builder: (context, state) =>
                    const KeepAliveTab(child: StaffBuildingOsScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.staffProfile,
                builder: (context, state) =>
                    const KeepAliveTab(child: StaffProfileScreen()),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _AuthRefreshListenable extends ChangeNotifier {
  _AuthRefreshListenable(Ref ref) {
    _authSub = ref.listen(authProvider, (previous, next) {
      if (kDebugMode) {
        try {
          final prev = previous?.status;
          final nex = next?.status;
          debugPrint('[AUTH] authProvider changed: $prev -> $nex');
        } catch (_) {}
      }
      notifyListeners();
    });
    _roleSub = ref.listen(appRoleProvider, (_, _) => notifyListeners());
    _pendingInviteSub = ref.listen(
      pendingInvitationProvider,
      (_, _) => notifyListeners(),
    );
  }

  late final ProviderSubscription<dynamic> _authSub;
  late final ProviderSubscription<dynamic> _roleSub;
  late final ProviderSubscription<dynamic> _pendingInviteSub;

  @override
  void dispose() {
    _authSub.close();
    _roleSub.close();
    _pendingInviteSub.close();
    super.dispose();
  }
}
