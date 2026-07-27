import 'dart:math';
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/operational_feedback.dart';
import '../../../core/theme.dart';
import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_shimmer.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/operational_refresh.dart';
import '../../../widgets/skeleton_loader.dart';
import '../../../widgets/tab_shell_padding.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/active_context.dart';
import '../../auth/utils/property_access.dart';
import '../../onboarding/models/resident_session.dart';
import '../../household_join/models/household_join_request.dart';
import '../../household_join/providers/household_join_providers.dart';
import '../../household_join/services/household_join_service.dart';
import '../../moves/providers/move_provider.dart';
import '../../moves/models/move_models.dart';
import '../../units/providers/household_providers.dart';
import '../../units/services/household_service.dart';
import '../../units/services/units_service.dart';
import '../../units/utils/household_invite_roles.dart';
import '../../units/utils/household_ui_context.dart';
import '../../units/widgets/household_invite_share_card.dart';
import '../../units/widgets/household_product_widgets.dart';
import '../../units/widgets/occupancy_lifecycle_badge.dart';
import '../../visitor_parking/services/visitor_parking_service.dart';

final unitOverviewProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>, String>((
      ref,
      unitId,
    ) async {
      final units = await ref.watch(unitsServiceProvider).listMyUnits();
      for (final unit in units) {
        if (unit['unit_id']?.toString() == unitId) {
          return unit;
        }
      }
      return const <String, dynamic>{};
    });

class HouseholdScreen extends ConsumerStatefulWidget {
  const HouseholdScreen({super.key, required this.unitId});

  final String unitId;

  @override
  ConsumerState<HouseholdScreen> createState() => _HouseholdScreenState();
}

class _HouseholdScreenState extends ConsumerState<HouseholdScreen> {
  final _householdKey = GlobalKey();
  final _capacityKey = GlobalKey();
  final _quickActionsKey = GlobalKey();
  final _invitationsKey = GlobalKey();
  final _requestsKey = GlobalKey();
  bool _creatingInvite = false;
  String? _assigningManagerUserId;
  String? _joinRequestActionId;
  String? _inviteActionId;
  final Map<String, String> _approvedInviteUrls = {};

  Future<void> _refresh() async {
    ref.invalidate(unitOverviewProvider(widget.unitId));
    ref.invalidate(householdMembersProvider(widget.unitId));
    ref.invalidate(householdInvitesProvider(widget.unitId));
    ref.invalidate(unitHouseholdJoinRequestsProvider(widget.unitId));
    ref.invalidate(myMoveRequestsProvider);
    ref.invalidate(myVisitorPassesProvider);
    await Future.wait([
      ref.read(unitOverviewProvider(widget.unitId).future),
      ref.read(householdMembersProvider(widget.unitId).future),
      ref.read(householdInvitesProvider(widget.unitId).future),
      ref.read(unitHouseholdJoinRequestsProvider(widget.unitId).future),
      ref.read(myMoveRequestsProvider.future),
      ref.read(myVisitorPassesProvider.future),
    ]);
  }

  Future<void> _scrollTo(GlobalKey key) async {
    final context = key.currentContext;
    if (context == null) return;
    await Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      alignment: 0.08,
    );
  }

  Future<void> _createInvite(String inviteRole) async {
    setState(() => _creatingInvite = true);
    try {
      await ref.read(householdServiceProvider).createInvite(
            unitId: widget.unitId,
            inviteRole: inviteRole,
            expiresInDays: 7,
          );
      await _refresh();
      if (mounted) {
        OperationalFeedback.success(ref, 'Invitation ready to share');
      }
    } catch (_) {
      if (mounted) {
        OperationalFeedback.neutral(
          ref,
          'Could not create an invitation right now.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _creatingInvite = false);
      }
    }
  }

  Future<void> _resendInvite(UnitInvite invite) async {
    setState(() => _inviteActionId = invite.id);
    try {
      await ref.read(householdServiceProvider).createInvite(
            unitId: widget.unitId,
            inviteRole: invite.inviteRole,
            expiresInDays: 7,
          );
      await _refresh();
      if (mounted) {
        OperationalFeedback.success(ref, 'A new invite link was created');
      }
    } catch (_) {
      if (mounted) {
        OperationalFeedback.neutral(ref, 'Could not resend the invite.');
      }
    } finally {
      if (mounted) {
        setState(() => _inviteActionId = null);
      }
    }
  }

  Future<void> _revokeInvite(UnitInvite invite) async {
    setState(() => _inviteActionId = invite.id);
    try {
      await ref.read(householdServiceProvider).revokeInvite(invite.id);
      await _refresh();
      if (mounted) {
        OperationalFeedback.success(ref, 'Invitation cancelled');
      }
    } catch (_) {
      if (mounted) {
        OperationalFeedback.neutral(ref, 'Could not cancel the invite.');
      }
    } finally {
      if (mounted) {
        setState(() => _inviteActionId = null);
      }
    }
  }

  Future<void> _revokeMember(HouseholdMember member) async {
    await ref
        .read(householdServiceProvider)
        .revokeMember(widget.unitId, member.userId);
    await _refresh();
    if (mounted) {
      OperationalFeedback.success(ref, 'Removed from household');
    }
  }

  Future<void> _assignHouseholdManager(HouseholdMember member) async {
    setState(() => _assigningManagerUserId = member.userId);
    try {
      await ref.read(householdServiceProvider).assignHouseholdManager(
            unitId: widget.unitId,
            userId: member.userId,
          );
      await _refresh();
      if (mounted) {
        OperationalFeedback.success(ref, 'Household manager updated');
      }
    } catch (_) {
      if (mounted) {
        OperationalFeedback.neutral(ref, 'Could not update the manager.');
      }
    } finally {
      if (mounted) {
        setState(() => _assigningManagerUserId = null);
      }
    }
  }

  Future<void> _approveJoinRequest(HouseholdJoinRequest request) async {
    setState(() => _joinRequestActionId = request.id);
    try {
      final result = await ref
          .read(householdJoinServiceProvider)
          .approve(unitId: widget.unitId, requestId: request.id);
      setState(() {
        _approvedInviteUrls[request.id] = result.inviteUrl;
      });
      await _refresh();
      if (mounted) {
        OperationalFeedback.success(ref, 'Request approved');
      }
    } catch (_) {
      if (mounted) {
        OperationalFeedback.neutral(ref, 'Could not approve right now.');
      }
    } finally {
      if (mounted) {
        setState(() => _joinRequestActionId = null);
      }
    }
  }

  Future<void> _rejectJoinRequest(HouseholdJoinRequest request) async {
    setState(() => _joinRequestActionId = request.id);
    try {
      await ref
          .read(householdJoinServiceProvider)
          .reject(unitId: widget.unitId, requestId: request.id);
      await _refresh();
      if (mounted) {
        OperationalFeedback.success(ref, 'Request declined');
      }
    } catch (_) {
      if (mounted) {
        OperationalFeedback.neutral(ref, 'Could not decline right now.');
      }
    } finally {
      if (mounted) {
        setState(() => _joinRequestActionId = null);
      }
    }
  }

  Future<void> _showMoreActions({
    required PropertyAccess access,
  }) async {
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) {
        return CupertinoActionSheet(
          title: const Text('Unit actions'),
          message: const Text(
            'Jump to the parts of this unit that matter most.',
          ),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(sheetContext).pop();
                _scrollTo(_householdKey);
              },
              child: const Text('Household'),
            ),
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(sheetContext).pop();
                _scrollTo(_invitationsKey);
              },
              child: const Text('Invitations'),
            ),
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(sheetContext).pop();
                _scrollTo(_requestsKey);
              },
              child: const Text('Requests'),
            ),
            if (access.canAccessDocuments)
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  context.push(RoutePaths.verifications);
                },
                child: const Text('Documents'),
              ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(sheetContext).pop(),
            child: const Text('Close'),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    if (!auth.isAuthenticated) {
      return const CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGrey6,
        child: _UnitDetailsSkeleton(),
      );
    }

    final resident = auth.resident;
    final unitOverviewAsync = ref.watch(unitOverviewProvider(widget.unitId));
    final membersAsync = ref.watch(householdMembersProvider(widget.unitId));
    final invitesAsync = ref.watch(householdInvitesProvider(widget.unitId));
    final joinRequestsAsync = ref.watch(
      unitHouseholdJoinRequestsProvider(widget.unitId),
    );
    final moveRequestsAsync = ref.watch(myMoveRequestsProvider);
    final visitorPassesAsync = ref.watch(myVisitorPassesProvider);

    final unit = unitOverviewAsync.valueOrNull ?? const <String, dynamic>{};
    final members = membersAsync.valueOrNull ?? const <HouseholdMember>[];
    final invites = invitesAsync.valueOrNull ?? const <UnitInvite>[];
    final joinRequests = joinRequestsAsync.valueOrNull ??
        const <HouseholdJoinRequest>[];
    final moveRequests = moveRequestsAsync.valueOrNull ??
        const <ResidentMoveRequest>[];
    final visitorPasses = visitorPassesAsync.valueOrNull ??
        const <VisitorParkingPass>[];

    final occupancy = ActiveContext.current(
      resident,
      unitIdOverride: widget.unitId,
    ).activeOccupancy;
    final access = PropertyAccess.fromSession(
      session: resident,
      unitId: widget.unitId,
      buildingId: occupancy?.buildingId ?? unit['building_id']?.toString(),
    );
    final ui = HouseholdUiContext.fromSession(
      unitId: widget.unitId,
      members: members,
      resident: resident,
    );

    if (unitOverviewAsync.isLoading &&
        !unitOverviewAsync.hasValue &&
        membersAsync.isLoading &&
        !membersAsync.hasValue) {
      return const CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGrey6,
        child: _UnitDetailsSkeleton(),
      );
    }

    final unitNumber =
        unit['unit_number']?.toString() ?? occupancy?.unitNumber ?? widget.unitId;
    final buildingName =
        unit['building_name']?.toString() ??
        occupancy?.buildingName ??
        'Unit details';
    final buildingAddress =
        unit['building_address']?.toString() ??
        occupancy?.buildingAddress ??
        unit['address']?.toString();
    final roleLabel = access.productRoleLabel;
    final primaryResidentName = _primaryResidentName(ui, access);
    final moveInDate = occupancy?.occupancyStartDate ?? unit['move_in_date']?.toString();
    final statusLabel = occupancyLifecycleHeadline(
      lifecycleStatus: occupancy?.lifecycleStatus ?? occupancy?.status,
      isOperational: occupancy?.isOperational,
      startDate: occupancy?.occupancyStartDate,
    );
    final householdEntries = _householdEntries(ui, members);

    final residentCount = _residentCount(ui);
    final ownerCount = _ownerCount(ui);
    final parkingCount = _parkingCount(unit, occupancy);
    final storageCount = _storageCount(unit, occupancy);
    final visitorPassCount = _activeVisitorPassCount(visitorPasses, widget.unitId);

    final visibleSections = <Widget>[
      if (householdEntries.isNotEmpty)
        _HouseholdSectionAnchor(
          key: _householdKey,
          child: _HouseholdSection(
            ui: ui,
            members: members,
            onMemberTap: ui.canManageHousehold
                ? (member) {
                    if (member.userId == ui.currentPropertyOwner?.id) return;
                    if (member.userId == ui.currentHouseholdManager?.id) {
                      return;
                    }
                    context.push(
                      RoutePaths.householdMemberPermissionsPath(
                        unitId: widget.unitId,
                        memberId: member.userId,
                      ),
                    );
                  }
                : null,
            onAssignManager: ui.canAssignManager
                ? _assignHouseholdManager
                : null,
            assigningUserId: _assigningManagerUserId,
            onRemoveMember: ui.canManageHousehold ? _revokeMember : null,
            canRemoveMembers: ui.canManageHousehold,
          ),
        ),
      _HouseholdSectionAnchor(
        key: _capacityKey,
        child: _CapacitySection(
          residentCount: residentCount,
          ownerCount: ownerCount,
          parkingCount: parkingCount,
          storageCount: storageCount,
          visitorPassCount: visitorPassCount,
        ),
      ),
      _HouseholdSectionAnchor(
        key: _quickActionsKey,
        child: _QuickActionsSection(
          access: access,
          onInvite: () => _scrollTo(_invitationsKey),
          onManageHousehold: () => _scrollTo(_householdKey),
          onMoveOut: () => context.push(RoutePaths.moves),
          onAssignParking: () => context.push(RoutePaths.myParking),
          onMore: () => _showMoreActions(access: access),
          onCreateVisitorPass: access.canUseVisitorParking
              ? () => context.push(RoutePaths.createVisitorPass)
              : null,
        ),
      ),
      if (ui.canInviteHouseholdMembers ||
          ui.canInvitePropertyOwner ||
          invites.isNotEmpty)
        _HouseholdSectionAnchor(
          key: _invitationsKey,
          child: _InvitationsSection(
            unitId: widget.unitId,
            invites: invites,
            canInviteHouseholdMembers: ui.canInviteHouseholdMembers,
            canInvitePropertyOwner: ui.canInvitePropertyOwner,
            onCreateResidentInvite: ui.canInviteHouseholdMembers
                ? () => _createInvite(HouseholdInviteRoles.resident)
                : null,
            onCreateOwnerInvite: ui.canInvitePropertyOwner
                ? () => _createInvite(HouseholdInviteRoles.ownerMember)
                : null,
            onResend: _resendInvite,
            onRevoke: _revokeInvite,
            isCreating: _creatingInvite,
            activeInviteId: _inviteActionId,
          ),
        ),
    ];

    final requestCards = _buildRequestCards(
      joinRequests: joinRequests,
      moveRequests: moveRequests,
      visitorPasses: visitorPasses,
      pendingClaims: resident?.pendingClaims ?? const [],
      unitId: widget.unitId,
      currentBuildingId:
          occupancy?.buildingId ?? unit['building_id']?.toString(),
      currentUnitNumber: unitNumber,
      approvedInviteUrls: _approvedInviteUrls,
      onApproveJoinRequest: _approveJoinRequest,
      onRejectJoinRequest: _rejectJoinRequest,
      busyJoinRequestId: _joinRequestActionId,
    );
    if (requestCards.isNotEmpty) {
      visibleSections.add(
        _HouseholdSectionAnchor(
          key: _requestsKey,
          child: _RequestsSection(
            cards: requestCards,
          ),
        ),
      );
    }

    final sliverChildren = <Widget>[
      _UnitHeroCard(
        buildingName: buildingName,
        buildingAddress: buildingAddress,
        unitNumber: unitNumber,
        roleLabel: roleLabel,
        statusLabel: statusLabel,
        lifecycleStatus: occupancy?.lifecycleStatus ?? occupancy?.status,
        isOperational: occupancy?.isOperational,
        primaryResidentName: primaryResidentName,
        moveInDate: moveInDate,
        residentCount: residentCount,
        ownerCount: ownerCount,
        parkingCount: parkingCount,
        storageCount: storageCount,
        onInvite: () => _scrollTo(_invitationsKey),
        onManageHousehold: () => _scrollTo(_householdKey),
        onMoveOut: () => context.push(RoutePaths.moves),
        onAssignParking: () => context.push(RoutePaths.myParking),
        onMore: () => _showMoreActions(access: access),
      ),
      const SizedBox(height: 24),
      ..._withVisibleSectionSpacing(visibleSections),
    ];

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGrey6,
      navigationBar: CupertinoNavigationBar(
        middle: Text('Unit $unitNumber'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: unitOverviewAsync.hasError && !unitOverviewAsync.hasValue
            ? ErrorState(
                message: 'Could not load unit details right now.',
                onRetry: _refresh,
              )
            : OperationalRefreshScrollView.list(
                pageStorageKey: PageStorageKey('unit_details_${widget.unitId}'),
                onRefresh: _refresh,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                children: sliverChildren,
              ),
      ),
    );
  }
}

class _UnitHeroCard extends StatelessWidget {
  const _UnitHeroCard({
    required this.buildingName,
    required this.buildingAddress,
    required this.unitNumber,
    required this.roleLabel,
    required this.statusLabel,
    required this.lifecycleStatus,
    required this.isOperational,
    required this.primaryResidentName,
    required this.moveInDate,
    required this.residentCount,
    required this.ownerCount,
    required this.parkingCount,
    required this.storageCount,
    required this.onInvite,
    required this.onManageHousehold,
    required this.onMoveOut,
    required this.onAssignParking,
    required this.onMore,
  });

  final String buildingName;
  final String? buildingAddress;
  final String unitNumber;
  final String roleLabel;
  final String statusLabel;
  final String? lifecycleStatus;
  final bool? isOperational;
  final String? primaryResidentName;
  final String? moveInDate;
  final int residentCount;
  final int ownerCount;
  final int parkingCount;
  final int storageCount;
  final VoidCallback onInvite;
  final VoidCallback onManageHousehold;
  final VoidCallback onMoveOut;
  final VoidCallback onAssignParking;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF172033),
            const Color(0xFF0F172A),
            const Color(0xFF1E293B).withValues(alpha: 0.95),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  CupertinoIcons.house_fill,
                  color: CupertinoColors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      buildingName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (buildingAddress != null &&
                        buildingAddress!.trim().isNotEmpty)
                      Text(
                        buildingAddress!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: CupertinoColors.white.withValues(alpha: 0.72),
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              OccupancyLifecycleBadge(
                lifecycleStatus: lifecycleStatus,
                isOperational: isOperational,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Unit $unitNumber',
                  style: const TextStyle(
                    color: CupertinoColors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '$roleLabel · ${primaryResidentName ?? 'Resident'}',
            style: TextStyle(
              color: CupertinoColors.white.withValues(alpha: 0.82),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            statusLabel,
            style: TextStyle(
              color: CupertinoColors.white.withValues(alpha: 0.78),
              fontSize: 13,
            ),
          ),
          if (moveInDate != null && moveInDate!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Move-in: $moveInDate',
              style: TextStyle(
                color: CupertinoColors.white.withValues(alpha: 0.68),
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _HeroMetricChip(label: 'Residents', value: '$residentCount'),
              _HeroMetricChip(label: 'Owners', value: '$ownerCount'),
              _HeroMetricChip(label: 'Parking', value: '$parkingCount'),
              _HeroMetricChip(label: 'Storage', value: '$storageCount'),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _HeroActionButton(
                label: 'Invite',
                icon: CupertinoIcons.person_badge_plus,
                onPressed: onInvite,
              ),
              _HeroActionButton(
                label: 'Household',
                icon: CupertinoIcons.person_2_fill,
                onPressed: onManageHousehold,
              ),
              _HeroActionButton(
                label: 'Move out',
                icon: CupertinoIcons.arrow_right_arrow_left,
                onPressed: onMoveOut,
              ),
              _HeroActionButton(
                label: 'Parking',
                icon: CupertinoIcons.car_detailed,
                onPressed: onAssignParking,
              ),
              _HeroActionButton(
                label: 'More',
                icon: CupertinoIcons.ellipsis_circle,
                onPressed: onMore,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroMetricChip extends StatelessWidget {
  const _HeroMetricChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: CupertinoColors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              color: CupertinoColors.white.withValues(alpha: 0.75),
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroActionButton extends StatelessWidget {
  const _HeroActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: CupertinoColors.white, size: 16),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: CupertinoColors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HouseholdSection extends StatelessWidget {
  const _HouseholdSection({
    required this.ui,
    required this.members,
    required this.onMemberTap,
    required this.onAssignManager,
    required this.assigningUserId,
    required this.onRemoveMember,
    required this.canRemoveMembers,
  });

  final HouseholdUiContext ui;
  final List<HouseholdMember> members;
  final void Function(HouseholdMember member)? onMemberTap;
  final void Function(HouseholdMember member)? onAssignManager;
  final String? assigningUserId;
  final void Function(HouseholdMember member)? onRemoveMember;
  final bool canRemoveMembers;

  @override
  Widget build(BuildContext context) {
    final entries = _householdEntries(ui, members);
    if (entries.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const HouseholdSectionHeader(
          title: 'Household',
          subtitle: 'People connected to this unit',
        ),
        const SizedBox(height: 8),
        ...entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _HouseholdPersonCard(
              entry: entry,
              canManageHousehold: ui.canManageHousehold,
              canAssignManager: ui.canAssignManager,
              canRemoveMembers: canRemoveMembers,
              assigningUserId: assigningUserId,
              onMemberTap: onMemberTap,
              onAssignManager: onAssignManager,
              onRemoveMember: onRemoveMember,
            ),
          ),
        ),
      ],
    );
  }
}

class _HouseholdPersonEntry {
  const _HouseholdPersonEntry({
    required this.id,
    required this.name,
    required this.roleLabel,
    required this.relationshipLabel,
    required this.statusLabel,
    required this.highlighted,
    required this.isOwner,
    required this.isManager,
    required this.permissionLabels,
    required this.assignmentLabels,
    required this.moveInDate,
    this.member,
    this.avatarUrl,
  });

  final String id;
  final String name;
  final String roleLabel;
  final String relationshipLabel;
  final String statusLabel;
  final bool highlighted;
  final bool isOwner;
  final bool isManager;
  final List<String> permissionLabels;
  final List<String> assignmentLabels;
  final String? moveInDate;
  final HouseholdMember? member;
  final String? avatarUrl;
}

List<_HouseholdPersonEntry> _householdEntries(
  HouseholdUiContext ui,
  List<HouseholdMember> members,
) {
  final owner = ui.currentPropertyOwner;
  final manager = ui.currentHouseholdManager;
  final ownerId = owner?.id;
  final managerId = manager?.id;
  final entries = <_HouseholdPersonEntry>[];

  if (owner != null && !owner.isEmpty) {
    entries.add(
      _HouseholdPersonEntry(
        id: owner.id,
        name: owner.name,
        roleLabel: 'Owner',
        relationshipLabel: 'Property owner',
        statusLabel: 'Active',
        highlighted: true,
        isOwner: true,
        isManager: false,
        permissionLabels: const ['Ownership'],
        assignmentLabels: const [],
        moveInDate: null,
        avatarUrl: owner.avatar,
      ),
    );
  }

  if (manager != null && !manager.isEmpty && manager.id != ownerId) {
    entries.add(
      _HouseholdPersonEntry(
        id: manager.id,
        name: manager.name,
        roleLabel: 'Household manager',
        relationshipLabel: 'Invitation manager',
        statusLabel: 'Active',
        highlighted: true,
        isOwner: false,
        isManager: true,
        permissionLabels: const ['Manage invites'],
        assignmentLabels: const [],
        moveInDate: null,
        avatarUrl: manager.avatar,
      ),
    );
  }

  for (final member in members) {
    if (member.userId == ownerId || member.userId == managerId) {
      continue;
    }
    entries.add(
      _HouseholdPersonEntry(
        id: member.userId,
        name: member.userName ?? member.userEmail ?? 'Member',
        roleLabel: _roleLabelForMember(member),
        relationshipLabel:
            member.relationshipType ?? member.householdMemberRole.replaceAll('_', ' '),
        statusLabel: member.lifecycleLabel,
        highlighted: member.isHouseholdManager,
        isOwner: member.householdMemberRole.contains('owner'),
        isManager: member.isHouseholdManager,
        permissionLabels: _permissionBadgesFor(member),
        assignmentLabels: _assignmentBadgesFor(member),
        moveInDate: member.moveInDate ?? member.occupancyStartDate,
        member: member,
        avatarUrl: member.avatarUrl,
      ),
    );
  }

  return entries;
}

String _roleLabelForMember(HouseholdMember member) {
  final role = member.householdMemberRole.toLowerCase();
  if (role.contains('owner')) return 'Owner';
  if (role.contains('manager')) return 'Household manager';
  if (role.contains('tenant')) return 'Tenant';
  if (role.contains('resident')) return 'Resident';
  if (role.contains('guest')) return 'Guest';
  return member.roleLabel;
}

String _initials(String name) {
  final cleaned = name.trim();
  if (cleaned.isEmpty) return '?';
  final parts = cleaned.split(RegExp(r'\s+'));
  if (parts.length == 1) {
    return parts.first.substring(0, 1).toUpperCase();
  }
  return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
      .toUpperCase();
}

List<String> _permissionBadgesFor(HouseholdMember member) {
  final badges = <String>[];
  for (final key in member.permissionKeys.take(3)) {
    badges.add(key.split('.').last.replaceAll('_', ' '));
  }
  if (badges.isEmpty && member.isHouseholdManager) {
    badges.add('Can manage household');
  }
  return badges;
}

List<String> _assignmentBadgesFor(HouseholdMember member) {
  final badges = <String>[];
  if (member.parkingLabels.isNotEmpty) {
    badges.add('Parking ${member.parkingLabels.length}');
  }
  if (member.vehicleLabels.isNotEmpty) {
    badges.add('Vehicles ${member.vehicleLabels.length}');
  }
  if (member.storageLabels.isNotEmpty) {
    badges.add('Storage ${member.storageLabels.length}');
  }
  return badges;
}

class _HouseholdPersonCard extends StatelessWidget {
  const _HouseholdPersonCard({
    required this.entry,
    required this.canManageHousehold,
    required this.canAssignManager,
    required this.canRemoveMembers,
    required this.assigningUserId,
    required this.onMemberTap,
    required this.onAssignManager,
    required this.onRemoveMember,
  });

  final _HouseholdPersonEntry entry;
  final bool canManageHousehold;
  final bool canAssignManager;
  final bool canRemoveMembers;
  final String? assigningUserId;
  final void Function(HouseholdMember member)? onMemberTap;
  final void Function(HouseholdMember member)? onAssignManager;
  final void Function(HouseholdMember member)? onRemoveMember;

  @override
  Widget build(BuildContext context) {
    final member = entry.member;
    final targetMember = member;
    final initials = _initials(entry.name);
    final showMenu = member != null &&
        (canManageHousehold || canAssignManager || canRemoveMembers);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: entry.highlighted
              ? AppColors.primary.withValues(alpha: 0.18)
              : AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: CupertinoColors.black.withValues(alpha: 0.03),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: entry.highlighted
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : CupertinoColors.systemGrey5,
                backgroundImage:
                    entry.avatarUrl != null && entry.avatarUrl!.isNotEmpty
                    ? NetworkImage(entry.avatarUrl!)
                    : null,
                child: entry.avatarUrl == null || entry.avatarUrl!.isEmpty
                    ? Text(
                        initials,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: entry.highlighted
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        OccupancyLifecycleBadge(
                          lifecycleStatus: entry.statusLabel
                              .toLowerCase()
                              .replaceAll(' ', '_'),
                          isOperational: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.roleLabel,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (entry.relationshipLabel.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        entry.relationshipLabel,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (showMenu)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () {
                    if (targetMember == null) return;
                    _showMemberActions(context, targetMember);
                  },
                  child: const Icon(
                    CupertinoIcons.ellipsis_circle,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Pill(text: entry.statusLabel),
              if (entry.moveInDate != null && entry.moveInDate!.isNotEmpty)
                _Pill(text: 'Move-in ${entry.moveInDate}'),
            ],
          ),
          if (entry.permissionLabels.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: entry.permissionLabels
                  .map((permission) => _Pill(text: permission))
                  .toList(),
            ),
          ],
          if (entry.assignmentLabels.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: entry.assignmentLabels
                  .map((assignment) => _Pill(text: assignment))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showMemberActions(
    BuildContext context,
    HouseholdMember member,
  ) async {
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) {
        return CupertinoActionSheet(
          title: Text(entry.name),
          message: const Text('Choose a household action.'),
          actions: [
            if (onMemberTap != null)
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  onMemberTap!(member);
                },
                child: const Text('Permissions'),
              ),
            if (canAssignManager && onAssignManager != null)
              CupertinoActionSheetAction(
                onPressed: () {
                  if (assigningUserId == member.userId) return;
                  Navigator.of(sheetContext).pop();
                  onAssignManager!(member);
                },
                child: Text(
                  assigningUserId == member.userId
                      ? 'Updating…'
                      : (entry.isManager ? 'Keep manager' : 'Assign manager'),
                ),
              ),
            if (canRemoveMembers && onRemoveMember != null && !entry.isOwner)
              CupertinoActionSheetAction(
                isDestructiveAction: true,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  onRemoveMember!(member);
                },
                child: const Text('Remove'),
              ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(sheetContext).pop(),
            child: const Text('Close'),
          ),
        );
      },
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: CupertinoColors.systemGrey6,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _CapacitySection extends StatelessWidget {
  const _CapacitySection({
    required this.residentCount,
    required this.ownerCount,
    required this.parkingCount,
    required this.storageCount,
    required this.visitorPassCount,
  });

  final int residentCount;
  final int ownerCount;
  final int parkingCount;
  final int storageCount;
  final int visitorPassCount;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      _CapacityMetric('Residents', residentCount, CupertinoIcons.person_2_fill),
      _CapacityMetric('Owners', ownerCount, CupertinoIcons.house_fill),
      _CapacityMetric('Parking', parkingCount, CupertinoIcons.car_detailed),
      _CapacityMetric('Storage', storageCount, CupertinoIcons.cube_box_fill),
      _CapacityMetric('Visitor passes', visitorPassCount, CupertinoIcons.car),
    ];
    final maxValue = metrics.map((m) => m.value).fold<int>(1, max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const HouseholdSectionHeader(
          title: 'Household Capacity',
          subtitle: 'Current assignments at a glance',
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: metrics
              .map(
                (metric) => SizedBox(
                  width: (MediaQuery.of(context).size.width -
                              (AppSpacing.lg * 2) -
                              AppSpacing.sm) /
                          2,
                  child: _CapacityMetricCard(
                    metric: metric,
                    progress: metric.value == 0
                        ? 0.08
                        : metric.value / maxValue,
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _CapacityMetric {
  const _CapacityMetric(this.label, this.value, this.icon);

  final String label;
  final int value;
  final IconData icon;
}

class _CapacityMetricCard extends StatelessWidget {
  const _CapacityMetricCard({
    required this.metric,
    required this.progress,
  });

  final _CapacityMetric metric;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(metric.icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  metric.label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            metric.value.toString(),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress.clamp(0, 1),
              minHeight: 6,
              backgroundColor: CupertinoColors.systemGrey5,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionsSection extends StatelessWidget {
  const _QuickActionsSection({
    required this.access,
    required this.onInvite,
    required this.onManageHousehold,
    required this.onMoveOut,
    required this.onAssignParking,
    required this.onMore,
    required this.onCreateVisitorPass,
  });

  final PropertyAccess access;
  final VoidCallback onInvite;
  final VoidCallback onManageHousehold;
  final VoidCallback onMoveOut;
  final VoidCallback onAssignParking;
  final VoidCallback onMore;
  final VoidCallback? onCreateVisitorPass;

  @override
  Widget build(BuildContext context) {
    final actions = <_QuickActionCard>[
      _QuickActionCard(
        label: 'Invite resident',
        subtitle: 'Create a new invitation',
        icon: CupertinoIcons.person_badge_plus,
        onTap: onInvite,
      ),
      _QuickActionCard(
        label: 'Manage household',
        subtitle: 'Review people and roles',
        icon: CupertinoIcons.person_2_fill,
        onTap: onManageHousehold,
      ),
      _QuickActionCard(
        label: 'Move out',
        subtitle: 'Open move center',
        icon: CupertinoIcons.arrow_right_arrow_left,
        onTap: onMoveOut,
      ),
      _QuickActionCard(
        label: 'Assign parking',
        subtitle: 'View parking assignments',
        icon: CupertinoIcons.car_detailed,
        onTap: onAssignParking,
      ),
      if (onCreateVisitorPass != null)
        _QuickActionCard(
          label: 'Visitor pass',
          subtitle: 'Create a parking pass',
          icon: CupertinoIcons.car,
          onTap: onCreateVisitorPass!,
        ),
      if (access.canAccessDocuments)
        _QuickActionCard(
          label: 'Documents',
          subtitle: 'Open unit documents',
          icon: CupertinoIcons.doc_text_fill,
          onTap: () => context.push(RoutePaths.verifications),
        ),
      _QuickActionCard(
        label: 'More',
        subtitle: 'Extra unit actions',
        icon: CupertinoIcons.ellipsis_circle,
        onTap: onMore,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const HouseholdSectionHeader(
          title: 'Quick Access',
          subtitle: 'Useful actions for this unit',
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: actions
              .map(
                (action) => SizedBox(
                  width: (MediaQuery.of(context).size.width -
                              (AppSpacing.lg * 2) -
                              AppSpacing.sm) /
                          2,
                  child: action,
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Container(
        height: 124,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: CupertinoColors.black.withValues(alpha: 0.03),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
            const Spacer(),
            Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvitationsSection extends StatelessWidget {
  const _InvitationsSection({
    required this.unitId,
    required this.invites,
    required this.canInviteHouseholdMembers,
    required this.canInvitePropertyOwner,
    required this.onCreateResidentInvite,
    required this.onCreateOwnerInvite,
    required this.onResend,
    required this.onRevoke,
    required this.isCreating,
    required this.activeInviteId,
  });

  final String unitId;
  final List<UnitInvite> invites;
  final bool canInviteHouseholdMembers;
  final bool canInvitePropertyOwner;
  final VoidCallback? onCreateResidentInvite;
  final VoidCallback? onCreateOwnerInvite;
  final Future<void> Function(UnitInvite invite) onResend;
  final Future<void> Function(UnitInvite invite) onRevoke;
  final bool isCreating;
  final String? activeInviteId;

  @override
  Widget build(BuildContext context) {
    final visibleInvites = [...invites]
      ..sort((a, b) {
        final aDate = DateTime.tryParse(a.expiresAt ?? a.status);
        final bDate = DateTime.tryParse(b.expiresAt ?? b.status);
        if (aDate != null && bDate != null) {
          return bDate.compareTo(aDate);
        }
        return 0;
      });

    final showCreateCard = canInviteHouseholdMembers || canInvitePropertyOwner;
    if (visibleInvites.isEmpty && !showCreateCard) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const HouseholdSectionHeader(
          title: 'Invitations',
          subtitle: 'Pending invites for this unit',
        ),
        const SizedBox(height: 8),
        if (showCreateCard) ...[
          _CreateInviteCard(
            onCreateResidentInvite: onCreateResidentInvite,
            onCreateOwnerInvite: onCreateOwnerInvite,
            isCreating: isCreating,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        ...visibleInvites.take(2).map(
              (invite) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _InviteCard(
                  invite: invite,
                  activeInviteId: activeInviteId,
                  onResend: () => onResend(invite),
                  onRevoke: () => onRevoke(invite),
                ),
              ),
            ),
      ],
    );
  }
}

class _CreateInviteCard extends StatelessWidget {
  const _CreateInviteCard({
    required this.onCreateResidentInvite,
    required this.onCreateOwnerInvite,
    required this.isCreating,
  });

  final VoidCallback? onCreateResidentInvite;
  final VoidCallback? onCreateOwnerInvite;
  final bool isCreating;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Create invite',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Invite a new person to this unit without leaving this page.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Invite resident',
                  isLoading: isCreating,
                  onPressed: onCreateResidentInvite,
                ),
              ),
              if (onCreateOwnerInvite != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppButton(
                    label: 'Invite owner',
                    isLoading: isCreating,
                    variant: AppButtonVariant.secondary,
                    onPressed: onCreateOwnerInvite,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.invite,
    required this.onResend,
    required this.onRevoke,
    required this.activeInviteId,
  });

  final UnitInvite invite;
  final VoidCallback onResend;
  final VoidCallback onRevoke;
  final String? activeInviteId;

  @override
  Widget build(BuildContext context) {
    final roleLabel = HouseholdInviteRoles.productRoleForInvite(invite.inviteRole);
    final shareValue = invite.inviteUrl ?? invite.plainToken ?? '';
    final isBusy = activeInviteId == invite.id;
    final isActive = invite.status == 'active';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  roleLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _Pill(
                text: invite.status.replaceAll('_', ' '),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            invite.expiresAt == null
                ? 'Expires soon'
                : 'Expires ${invite.expiresAt}',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          if (shareValue.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            HouseholdInviteShareCard(
              inviteUrl: shareValue,
              title: 'Share link',
              subtitle: 'Copy or share the invitation link.',
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: isBusy ? 'Working…' : 'Resend',
                  variant: AppButtonVariant.secondary,
                  isLoading: isBusy,
                  onPressed: isBusy ? null : onResend,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(
                  label: 'Cancel',
                  variant: AppButtonVariant.danger,
                  onPressed: isActive ? onRevoke : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RequestsSection extends StatelessWidget {
  const _RequestsSection({required this.cards});

  final List<_RequestCardData> cards;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) return const SizedBox.shrink();
    final visible = cards.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const HouseholdSectionHeader(
          title: 'Requests',
          subtitle: 'Open requests related to this unit',
        ),
        const SizedBox(height: 8),
        ...visible.map(
          (card) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _RequestCard(card: card),
          ),
        ),
      ],
    );
  }
}

class _RequestCardData {
  const _RequestCardData({
    required this.title,
    required this.typeLabel,
    required this.statusLabel,
    required this.subtitle,
    required this.createdAtLabel,
    required this.color,
    this.onApprove,
    this.onReject,
  });

  final String title;
  final String typeLabel;
  final String statusLabel;
  final String subtitle;
  final String createdAtLabel;
  final Color color;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.card});

  final _RequestCardData card;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: card.color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  card.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _Pill(text: card.statusLabel),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            card.typeLabel,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            card.subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            card.createdAtLabel,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          if (card.onApprove != null || card.onReject != null) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                if (card.onReject != null)
                  Expanded(
                    child: AppButton(
                      label: 'Reject',
                      variant: AppButtonVariant.secondary,
                      onPressed: card.onReject,
                    ),
                  ),
                if (card.onApprove != null && card.onReject != null)
                  const SizedBox(width: AppSpacing.sm),
                if (card.onApprove != null)
                  Expanded(
                    child: AppButton(
                      label: 'Approve',
                      onPressed: card.onApprove,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

List<_RequestCardData> _buildRequestCards({
  required List<HouseholdJoinRequest> joinRequests,
  required List<ResidentMoveRequest> moveRequests,
  required List<VisitorParkingPass> visitorPasses,
  required List<PendingClaim> pendingClaims,
  required String unitId,
  required String? currentBuildingId,
  required String currentUnitNumber,
  required Map<String, String> approvedInviteUrls,
  required Future<void> Function(HouseholdJoinRequest request) onApproveJoinRequest,
  required Future<void> Function(HouseholdJoinRequest request) onRejectJoinRequest,
  required String? busyJoinRequestId,
}) {
  final cards = <_RequestCardData>[];

  for (final request in joinRequests) {
    cards.add(
      _RequestCardData(
        title: request.requesterName ?? request.requesterEmail ?? 'Household request',
        typeLabel: 'Household join',
        statusLabel: HouseholdJoinRequest.humanStatusLabel(request.status),
        subtitle: [
          if (request.unitNumber != null) 'Unit ${request.unitNumber}',
          if (request.requesterEmail != null) request.requesterEmail!,
          if (approvedInviteUrls[request.id] != null)
            'Invite shared and ready to copy',
        ].join(' · '),
        createdAtLabel: request.requestedAt ?? '',
        color: const Color(0xFF8B5CF6),
        onApprove: request.isPending && busyJoinRequestId != request.id
            ? () => onApproveJoinRequest(request)
            : null,
        onReject: request.isPending && busyJoinRequestId != request.id
            ? () => onRejectJoinRequest(request)
            : null,
      ),
    );
  }

  for (final move in moveRequests.where(
    (request) =>
        request.unitNumber == null ||
        request.unitNumber == currentUnitNumber ||
        request.unitNumber == unitId,
  )) {
    cards.add(
      _RequestCardData(
        title: move.moveTypeLabel,
        typeLabel: 'Move request',
        statusLabel: move.status.replaceAll('_', ' '),
        subtitle: [
          if (move.requestedDate.isNotEmpty) move.requestedDate,
          if (move.scheduledDate != null) 'Scheduled ${move.scheduledDate}',
        ].join(' · '),
        createdAtLabel: move.requestedDate,
        color: const Color(0xFFF59E0B),
      ),
    );
  }

  for (final claim in pendingClaims.where((claim) {
    if (claim.unitId != null) return claim.unitId == unitId;
    if (claim.buildingId != null && currentBuildingId != null) {
      return claim.buildingId == currentBuildingId;
    }
    return false;
  })) {
    cards.add(
      _RequestCardData(
        title: claim.requestedRole == 'owner' ||
                claim.requestedRole == 'ownership'
            ? 'Ownership transfer'
            : 'Unit claim',
        typeLabel: 'Claim request',
        statusLabel: claim.status.replaceAll('_', ' '),
        subtitle: [
          if (claim.buildingName != null) claim.buildingName!,
          if (claim.unitNumber != null) 'Unit ${claim.unitNumber}',
        ].join(' · '),
        createdAtLabel: claim.submittedAt?.toIso8601String() ?? '',
        color: const Color(0xFF3B82F6),
      ),
    );
  }

  final activePasses = visitorPasses.where((pass) {
    if (pass.unitId != unitId) return false;
    return pass.isActive;
  });
  for (final pass in activePasses) {
    cards.add(
      _RequestCardData(
        title: pass.visitorName ?? pass.licensePlate,
        typeLabel: 'Parking assignment',
        statusLabel: visitorPassStatusLabel(pass.status),
        subtitle: [
          if (pass.vehicleMake != null) pass.vehicleMake!,
          if (pass.vehicleModel != null) pass.vehicleModel!,
          if (pass.slotNumber != null) 'Slot ${pass.slotNumber}',
        ].join(' · '),
        createdAtLabel: formatPassDateTime(pass.startsAtLocal),
        color: const Color(0xFF10B981),
      ),
    );
  }

  return cards;
}

String _primaryResidentName(HouseholdUiContext ui, PropertyAccess access) {
  final owner = ui.currentPropertyOwner?.name;
  if (owner != null && owner.isNotEmpty) return owner;
  final manager = ui.currentHouseholdManager?.name;
  if (manager != null && manager.isNotEmpty) return manager;
  final occupancy = access.activeOccupancy;
  if (occupancy?.currentPropertyOwner?.name != null &&
      occupancy!.currentPropertyOwner!.name.isNotEmpty) {
    return occupancy.currentPropertyOwner!.name;
  }
  return 'Resident';
}

int _residentCount(HouseholdUiContext ui) {
  final ids = <String>{};
  final owner = ui.currentPropertyOwner;
  final manager = ui.currentHouseholdManager;
  if (owner != null && owner.id.isNotEmpty) ids.add(owner.id);
  if (manager != null && manager.id.isNotEmpty) ids.add(manager.id);
  for (final member in ui.members) {
    if (member.userId.isNotEmpty) ids.add(member.userId);
  }
  return ids.length;
}

int _ownerCount(HouseholdUiContext ui) {
  final ids = <String>{};
  if (ui.currentPropertyOwner != null && !ui.currentPropertyOwner!.isEmpty) {
    ids.add(ui.currentPropertyOwner!.id);
  }
  for (final member in ui.members) {
    if (member.householdMemberRole.toLowerCase().contains('owner')) {
      ids.add(member.userId);
    }
  }
  return ids.length;
}

int _parkingCount(Map<String, dynamic> unit, UnitOccupancy? occupancy) {
  final stalls = unit['parking_stalls'];
  if (stalls is Iterable) {
    return stalls.length;
  }
  return occupancy?.parkingStalls.length ??
      (occupancy?.parkingSlotNumber != null ? 1 : 0);
}

int _storageCount(Map<String, dynamic> unit, UnitOccupancy? occupancy) {
  final lockers = unit['storage_lockers'];
  if (lockers is Iterable) {
    return lockers.length;
  }
  return 0;
}

int _activeVisitorPassCount(List<VisitorParkingPass> passes, String unitId) {
  final now = DateTime.now();
  return passes
      .where((pass) => pass.unitId == unitId && pass.expiresAtLocal.isAfter(now))
      .length;
}

List<Widget> _withVisibleSectionSpacing(List<Widget> sections) {
  final widgets = <Widget>[];
  for (var i = 0; i < sections.length; i++) {
    if (i > 0) {
      widgets.add(const SizedBox(height: 24));
    }
    widgets.add(sections[i]);
  }
  return widgets;
}

class _HouseholdSectionAnchor extends StatelessWidget {
  const _HouseholdSectionAnchor({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

class _UnitDetailsSkeleton extends StatelessWidget {
  const _UnitDetailsSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppShimmer.wrap(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Padding(
          padding: TabShellPadding.scroll(
            context,
            base: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: const [
              SkeletonAppCard(
                height: 320,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 140, height: 18),
                    SizedBox(height: AppSpacing.sm),
                    SkeletonBox(width: 220, height: 30),
                    SizedBox(height: AppSpacing.sm),
                    SkeletonBox(width: 160, height: 14),
                    SizedBox(height: AppSpacing.lg),
                    SkeletonMetricsRow(count: 4),
                  ],
                ),
              ),
              SizedBox(height: 24),
              SkeletonList(rows: 3),
            ],
          ),
        ),
      ),
    );
  }
}
