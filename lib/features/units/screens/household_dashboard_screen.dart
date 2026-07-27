import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';

import '../../../core/operational_feedback.dart';
import '../../../core/theme.dart';
import '../../../design_system/design_system.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_shimmer.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/skeleton_loader.dart';
import '../../../widgets/tab_shell_padding.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/active_context.dart';
import '../../auth/utils/property_access.dart';
import '../../household_join/models/household_join_request.dart';
import '../../household_join/providers/household_join_providers.dart';
import '../../household_join/services/household_join_service.dart';
import '../../units/models/household_permission_model.dart';
import '../../units/providers/household_providers.dart';
import '../../units/services/household_service.dart';
import '../../units/utils/household_invite_roles.dart';
import '../../units/utils/unit_invite_error_mapper.dart';
import '../../units/utils/household_ui_context.dart';
import '../../../routes/route_paths.dart';

class HouseholdDashboardScreen extends ConsumerStatefulWidget {
  const HouseholdDashboardScreen({super.key, required this.unitId});

  final String unitId;

  @override
  ConsumerState<HouseholdDashboardScreen> createState() =>
      _HouseholdDashboardScreenState();
}

class _HouseholdDashboardScreenState
    extends ConsumerState<HouseholdDashboardScreen> {
  String? _busyInviteId;
  String? _busyJoinRequestId;

  Future<void> _refresh() async {
    final auth = ref.read(authProvider);
    final unitOverview = ref
        .read(unitOverviewProvider(widget.unitId))
        .valueOrNull;
    final occupancy = ActiveContext.current(
      auth.resident,
      unitIdOverride: widget.unitId,
    ).activeOccupancy;
    final buildingId =
        occupancy?.buildingId ?? unitOverview?['building_id']?.toString();
    final access = PropertyAccess.fromSession(
      session: auth.resident,
      unitId: widget.unitId,
      buildingId: buildingId,
    );
    final canReviewJoinRequests =
        access.canManageHousehold || access.canManageProperty;

    ref.invalidate(unitOverviewProvider(widget.unitId));
    ref.invalidate(householdMembersProvider(widget.unitId));
    ref.invalidate(householdInvitesProvider(widget.unitId));
    if (canReviewJoinRequests) {
      ref.invalidate(unitHouseholdJoinRequestsProvider(widget.unitId));
    }
    await Future.wait([
      ref.read(unitOverviewProvider(widget.unitId).future),
      ref.read(householdMembersProvider(widget.unitId).future),
      ref.read(householdInvitesProvider(widget.unitId).future),
      if (canReviewJoinRequests)
        ref.read(unitHouseholdJoinRequestsProvider(widget.unitId).future),
    ]);
  }

  Future<void> _openInviteWizard() async {
    final result = await Navigator.of(context).push<bool>(
      CupertinoPageRoute(
        builder: (_) => HouseholdInviteWizardScreen(unitId: widget.unitId),
      ),
    );
    if (result == true && mounted) {
      await _refresh();
    }
  }

  Future<void> _copyInviteLink(String inviteUrl) async {
    await Clipboard.setData(ClipboardData(text: inviteUrl));
    if (mounted) {
      OperationalFeedback.success(ref, 'Link copied');
    }
  }

  Future<void> _resendInvite(UnitInvite invite) async {
    setState(() => _busyInviteId = invite.id);
    try {
      await ref
          .read(householdServiceProvider)
          .createInvite(
            unitId: widget.unitId,
            inviteRole: invite.inviteRole,
            expiresInDays: 7,
          );
      await _refresh();
      if (mounted) {
        OperationalFeedback.success(ref, 'Invitation resent');
      }
    } catch (_) {
      if (mounted) {
        OperationalFeedback.neutral(ref, 'Could not resend the invitation.');
      }
    } finally {
      if (mounted) {
        setState(() => _busyInviteId = null);
      }
    }
  }

  Future<void> _cancelInvite(UnitInvite invite) async {
    setState(() => _busyInviteId = invite.id);
    try {
      await ref.read(householdServiceProvider).revokeInvite(invite.id);
      await _refresh();
      if (mounted) {
        OperationalFeedback.success(ref, 'Invitation cancelled');
      }
    } catch (_) {
      if (mounted) {
        OperationalFeedback.neutral(ref, 'Could not cancel the invitation.');
      }
    } finally {
      if (mounted) {
        setState(() => _busyInviteId = null);
      }
    }
  }

  Future<void> _approveJoinRequest(HouseholdJoinRequest request) async {
    setState(() => _busyJoinRequestId = request.id);
    try {
      await ref
          .read(householdJoinServiceProvider)
          .approve(unitId: widget.unitId, requestId: request.id);
      await _refresh();
      if (mounted) {
        OperationalFeedback.success(ref, 'Join request approved');
      }
    } catch (_) {
      if (mounted) {
        OperationalFeedback.neutral(ref, 'Could not approve right now.');
      }
    } finally {
      if (mounted) {
        setState(() => _busyJoinRequestId = null);
      }
    }
  }

  Future<void> _rejectJoinRequest(HouseholdJoinRequest request) async {
    setState(() => _busyJoinRequestId = request.id);
    try {
      await ref
          .read(householdJoinServiceProvider)
          .reject(unitId: widget.unitId, requestId: request.id);
      await _refresh();
      if (mounted) {
        OperationalFeedback.success(ref, 'Join request rejected');
      }
    } catch (_) {
      if (mounted) {
        OperationalFeedback.neutral(ref, 'Could not reject right now.');
      }
    } finally {
      if (mounted) {
        setState(() => _busyJoinRequestId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    if (!auth.isAuthenticated) {
      return const CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGrey6,
        child: _HouseholdSkeleton(),
      );
    }

    final resident = auth.resident;
    final unitOverviewAsync = ref.watch(unitOverviewProvider(widget.unitId));
    final membersAsync = ref.watch(householdMembersProvider(widget.unitId));
    final invitesAsync = ref.watch(householdInvitesProvider(widget.unitId));

    final unit = unitOverviewAsync.valueOrNull ?? const <String, dynamic>{};
    final members = membersAsync.valueOrNull ?? const <HouseholdMember>[];
    final invites = invitesAsync.valueOrNull ?? const <UnitInvite>[];
    final occupancy = ActiveContext.current(
      resident,
      unitIdOverride: widget.unitId,
    ).activeOccupancy;
    final currentBuildingId =
        occupancy?.buildingId ?? unit['building_id']?.toString();

    if (unitOverviewAsync.isLoading &&
        !unitOverviewAsync.hasValue &&
        membersAsync.isLoading &&
        !membersAsync.hasValue) {
      return const CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGrey6,
        child: _HouseholdSkeleton(),
      );
    }

    final access = PropertyAccess.fromSession(
      session: resident,
      unitId: widget.unitId,
      buildingId: currentBuildingId,
    );
    final canReviewJoinRequests =
        access.canManageHousehold || access.canManageProperty;
    final joinRequestsAsync = canReviewJoinRequests
        ? ref.watch(unitHouseholdJoinRequestsProvider(widget.unitId))
        : null;
    final joinRequests =
        joinRequestsAsync?.valueOrNull ?? const <HouseholdJoinRequest>[];
    final joinRequestsLoading =
        joinRequestsAsync?.isLoading == true &&
        !(joinRequestsAsync?.hasValue ?? false);
    final ui = HouseholdUiContext.fromSession(
      unitId: widget.unitId,
      members: members,
      resident: resident,
    );

    final buildingName =
        unit['building_name']?.toString() ??
        occupancy?.buildingName ??
        'Household';
    final unitNumber =
        unit['unit_number']?.toString() ??
        occupancy?.unitNumber ??
        widget.unitId;
    final summaryCount = _displayMemberCount(ui, members);
    final roleLabel = access.productRoleLabel;
    final summary =
        'Manage everyone who belongs to this home, their access, and the way they connect to the unit.';

    final activePeople = _visiblePeople(ui, members);

    final sections = <Widget>[
      if (activePeople.isNotEmpty)
        _Section(
          title: 'Members',
          subtitle: 'People connected to this unit',
          child: Column(
            children: [
              for (var i = 0; i < activePeople.length; i++) ...[
                _HouseholdMemberCard(
                  member: activePeople[i],
                  onTap: () => context.push(
                    RoutePaths.householdMemberPermissionsPath(
                      unitId: widget.unitId,
                      memberId: activePeople[i].userId,
                    ),
                  ),
                ),
                if (i != activePeople.length - 1)
                  const SizedBox(height: AppSpacing.sm),
              ],
            ],
          ),
        ),
      if (canReviewJoinRequests)
        _Section(
          title: 'Join Requests',
          subtitle: 'Requests to join this household',
          child: joinRequestsLoading
              ? const AppCard(
                  child: Center(child: CupertinoActivityIndicator()),
                )
              : joinRequests.isEmpty
              ? const _EmptyReviewState(
                  title: 'No join requests right now.',
                  message:
                      'When someone asks to join this household, it will appear here.',
                )
              : Column(
                  children: [
                    for (var i = 0; i < joinRequests.length; i++) ...[
                      _HouseholdJoinRequestCard(
                        request: joinRequests[i],
                        busyRequestId: _busyJoinRequestId,
                        onApprove: () => _approveJoinRequest(joinRequests[i]),
                        onReject: () => _rejectJoinRequest(joinRequests[i]),
                      ),
                      if (i != joinRequests.length - 1)
                        const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                ),
        ),
      if (invites.isNotEmpty)
        _Section(
          title: 'Pending Invitations',
          subtitle: 'Sent invites that have not been accepted yet',
          child: Column(
            children: [
              for (var i = 0; i < invites.length; i++) ...[
                _PendingInviteCard(
                  invite: invites[i],
                  busyInviteId: _busyInviteId,
                  onCopyLink: () => _copyInviteLink(
                    invites[i].inviteUrl ?? invites[i].plainToken ?? '',
                  ),
                  onResend: () => _resendInvite(invites[i]),
                  onCancel: () => _cancelInvite(invites[i]),
                ),
                if (i != invites.length - 1)
                  const SizedBox(height: AppSpacing.sm),
              ],
            ],
          ),
        ),
    ];

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGrey6,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Household'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: Stack(
        children: [
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                CupertinoSliverRefreshControl(onRefresh: _refresh),
                SliverPadding(
                  padding: TabShellPadding.scroll(
                    context,
                    base: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      120,
                    ),
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _HouseholdHeaderCard(
                        buildingName: buildingName,
                        unitNumber: unitNumber,
                        memberCount: summaryCount,
                        roleLabel: roleLabel,
                        summary: summary,
                        access: access,
                        onInvite: _openInviteWizard,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      ..._withSpacing(sections),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HouseholdMemberDetailsScreen extends ConsumerStatefulWidget {
  const HouseholdMemberDetailsScreen({
    super.key,
    required this.unitId,
    required this.memberId,
  });

  final String unitId;
  final String memberId;

  @override
  ConsumerState<HouseholdMemberDetailsScreen> createState() =>
      _HouseholdMemberDetailsScreenState();
}

class _HouseholdMemberDetailsScreenState
    extends ConsumerState<HouseholdMemberDetailsScreen> {
  bool _busyRemove = false;

  Future<void> _refresh() async {
    ref.invalidate(householdMembersProvider(widget.unitId));
    ref.invalidate(householdHistoryProvider(widget.unitId));
    await Future.wait([
      ref.read(householdMembersProvider(widget.unitId).future),
      ref.read(householdHistoryProvider(widget.unitId).future),
    ]);
  }

  Future<void> _removeMember(HouseholdMember member) async {
    setState(() => _busyRemove = true);
    try {
      await ref
          .read(householdServiceProvider)
          .revokeMember(widget.unitId, member.userId);
      await _refresh();
      if (mounted) {
        OperationalFeedback.success(ref, 'Removed from household');
      }
      if (mounted) context.pop();
    } catch (_) {
      if (mounted) {
        OperationalFeedback.neutral(ref, 'Could not remove this person.');
      }
    } finally {
      if (mounted) setState(() => _busyRemove = false);
    }
  }

  Future<void> _transferOwnership(HouseholdMember member) async {
    await context.push(
      RoutePaths.ownershipTransferPath(widget.unitId),
      extra: {
        'newOwnerUserId': member.userId,
        'newOwnerEmail': member.userEmail,
        'newOwnerName': member.userName,
      },
    );
  }

  Future<void> _editPermissions(HouseholdMember member) async {
    final changed = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (_) =>
          _PermissionEditorSheet(unitId: widget.unitId, member: member),
    );
    if (changed == true) {
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final membersAsync = ref.watch(householdMembersProvider(widget.unitId));
    final historyAsync = ref.watch(householdHistoryProvider(widget.unitId));
    final unitAsync = ref.watch(unitOverviewProvider(widget.unitId));

    if (membersAsync.isLoading && !membersAsync.hasValue) {
      return const CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGrey6,
        child: _HouseholdSkeleton(),
      );
    }

    final unit = unitAsync.valueOrNull ?? const <String, dynamic>{};
    final members = membersAsync.valueOrNull ?? const <HouseholdMember>[];
    final selected = members.where((m) => m.userId == widget.memberId).toList();
    final member = selected.isNotEmpty
        ? selected.first
        : HouseholdMember(
            id: '',
            userId: widget.memberId,
            unitId: widget.unitId,
            role: '',
            isHouseholdManager: false,
            householdMemberRole: 'member',
            status: '',
          );

    final history = historyAsync.valueOrNull ?? const <Map<String, dynamic>>[];
    final filteredHistory = _memberActivityItems(history, member);

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGrey6,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Member details'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: TabShellPadding.scroll(
            context,
            base: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              120,
            ),
          ),
          children: [
            _MemberDetailHero(
              member: member,
              unitLabel: unit['unit_number']?.toString() ?? widget.unitId,
            ),
            const SizedBox(height: AppSpacing.xl),
            _Section(
              title: 'Profile',
              child: _ProfileSection(member: member),
            ),
            const SizedBox(height: AppSpacing.xl),
            _Section(
              title: 'Permissions',
              child: _PermissionsSummary(member: member),
            ),
            const SizedBox(height: AppSpacing.xl),
            _Section(
              title: 'Assets',
              child: _AssetsSummary(member: member),
            ),
            if (filteredHistory.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xl),
              _Section(
                title: 'Activity',
                child: Column(
                  children: [
                    for (var i = 0; i < filteredHistory.length; i++) ...[
                      _TimelineItemCard(item: filteredHistory[i]),
                      if (i != filteredHistory.length - 1)
                        const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            _Section(
              title: 'Danger Zone',
              child: Column(
                children: [
                  AppButton(
                    label: 'Edit Permissions',
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _editPermissions(member),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: 'Transfer Ownership',
                    variant: AppButtonVariant.accent,
                    onPressed: () => _transferOwnership(member),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: _busyRemove ? 'Removing…' : 'Remove from Household',
                    variant: AppButtonVariant.danger,
                    onPressed: _busyRemove ? null : () => _removeMember(member),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HouseholdInviteWizardScreen extends ConsumerStatefulWidget {
  const HouseholdInviteWizardScreen({super.key, required this.unitId});

  final String unitId;

  @override
  ConsumerState<HouseholdInviteWizardScreen> createState() =>
      _HouseholdInviteWizardScreenState();
}

class _HouseholdInviteWizardScreenState
    extends ConsumerState<HouseholdInviteWizardScreen> {
  final _pageController = PageController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final Set<String> _permissions = <String>{};

  int _step = 0;
  bool _sending = false;
  String? _emailError;
  String? _leaseError;
  String _who = 'resident';
  String _preset = 'resident';
  DateTime? _leaseStartDate;
  DateTime? _leaseEndDate;
  int _expiresInDays = 7;

  static const _whoOptions = [
    ('owner', 'Owner'),
    ('resident', 'Resident'),
    ('tenant', 'Tenant'),
  ];

  static const _presets = [('resident', 'Resident'), ('custom', 'Custom')];

  @override
  void initState() {
    super.initState();
    _applyPreset('resident');
  }

  @override
  void dispose() {
    _pageController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _applyPreset(String preset) {
    _preset = preset;
    _permissions
      ..clear()
      ..addAll(_presetPermissions(preset));
  }

  List<String> _presetPermissions(String preset) {
    return switch (preset) {
      'resident' => const [
        'services.amenities.reserve',
        'services.guest_suite.reserve',
        'services.visitor_parking.reserve',
        'services.packages.view',
        'services.maintenance.create',
        'community.post',
        'community.comment',
      ],
      _ => _permissions.toList(),
    };
  }

  String _inviteRoleForWho(String who) {
    return switch (who) {
      'owner' => HouseholdInviteRoles.ownerMember,
      'tenant' => HouseholdInviteRoles.tenantMember,
      'resident' => HouseholdInviteRoles.resident,
      _ => HouseholdInviteRoles.resident,
    };
  }

  void _setRole(String role) {
    setState(() {
      _who = role;
      _permissions.clear();
      _preset = 'custom';
      _leaseStartDate = null;
      _leaseEndDate = null;
      _leaseError = null;
      if (role == 'resident') {
        _applyPreset('resident');
      }
    });
  }

  int get _pageCount => 2 + (_who == 'owner' ? 1 : 2);

  Future<void> _showManagerHelpDialog() async {
    await showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) {
        return CupertinoAlertDialog(
          title: const Text('Contact building manager'),
          content: const Text(
            'A building manager must approve an early tenant replacement before the new start date can be used.',
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    if (!_isValidEmail(email)) {
      setState(() {
        _emailError = email.isEmpty
            ? 'Email is required.'
            : 'Enter a valid email address.';
      });
      return;
    }
    if (_who == 'tenant' && _leaseStartDate == null) {
      setState(() => _leaseError = 'Lease start date is required.');
      return;
    }
    setState(() => _sending = true);
    try {
      await ref
          .read(householdServiceProvider)
          .createInvite(
            unitId: widget.unitId,
            inviteRole: _inviteRoleForWho(_who),
            email: email,
            phone: _phoneController.text.trim().isEmpty
                ? null
                : _phoneController.text.trim(),
            permissionKeys: _who == 'resident'
                ? _permissions.toList()
                : const [],
            occupancyStartDate: _who == 'tenant'
                ? _formatDate(_leaseStartDate)
                : null,
            occupancyEndDate: _who == 'tenant' && _leaseEndDate != null
                ? _formatDate(_leaseEndDate)
                : null,
            expiresInDays: _expiresInDays,
          );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (mounted) {
        if (_who == 'tenant' && isTenantReplacementInviteError(error)) {
          setState(() {
            _sending = false;
            _leaseError = tenantInviteErrorMessage(error);
            _step = 2;
          });
          if (_pageController.hasClients) {
            _pageController.animateToPage(
              2,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
            );
          }
          return;
        }

        OperationalFeedback.neutral(
          ref,
          'Could not create the invitation right now.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _next() {
    if (_step == 1) {
      final email = _emailController.text.trim();
      if (!_isValidEmail(email)) {
        setState(() {
          _emailError = email.isEmpty
              ? 'Email is required.'
              : 'Enter a valid email address.';
        });
        return;
      }
    }
    if (_who == 'tenant' && _step == 2 && _leaseStartDate == null) {
      setState(() => _leaseError = 'Lease start date is required.');
      return;
    }
    if (_step < _pageCount - 1) {
      setState(() => _step += 1);
      _pageController.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      _submit();
    }
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _step -= 1);
    _pageController.previousPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  String _formatDate(DateTime? value) {
    if (value == null) return 'Select date';
    return value.toIso8601String().split('T').first;
  }

  Future<DateTime?> _pickDate(DateTime? initial) async {
    DateTime selected = initial ?? DateTime.now();
    return showCupertinoModalPopup<DateTime>(
      context: context,
      builder: (ctx) {
        return CupertinoPopupSurface(
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 360,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('Cancel'),
                        ),
                        const Spacer(),
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () => Navigator.of(ctx).pop(selected),
                          child: const Text('Done'),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.date,
                      initialDateTime: selected,
                      minimumDate: DateTime.now().subtract(
                        const Duration(days: 3650),
                      ),
                      maximumDate: DateTime.now().add(
                        const Duration(days: 3650),
                      ),
                      onDateTimeChanged: (value) {
                        selected = value;
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final unitOverviewAsync = ref.watch(unitOverviewProvider(widget.unitId));
    final unitLabel =
        unitOverviewAsync.maybeWhen(
          data: (data) => data['unit_number']?.toString(),
          orElse: () => null,
        ) ??
        widget.unitId;

    final pages = [
      _InviteWhoStep(selected: _who, onSelected: _setRole),
      _InviteContactStep(
        emailController: _emailController,
        phoneController: _phoneController,
        emailError: _emailError,
        onEmailChanged: (_) {
          setState(() {
            _emailError = null;
          });
        },
        onPhoneChanged: (_) {
          setState(() {});
        },
      ),
      if (_who == 'tenant')
        _InviteTenantLeaseStep(
          leaseStartDate: _leaseStartDate,
          leaseEndDate: _leaseEndDate,
          errorText: _leaseError,
          showReplacementHelpActions:
              _leaseError == tenantReplacementInviteMessage,
          formatDate: _formatDate,
          pickDate: _pickDate,
          onStartDateChanged: (value) {
            setState(() {
              _leaseStartDate = value;
              _leaseError = null;
              if (_leaseEndDate != null &&
                  _leaseStartDate != null &&
                  _leaseEndDate!.isBefore(_leaseStartDate!)) {
                _leaseEndDate = null;
              }
            });
          },
          onEndDateChanged: (value) {
            setState(() => _leaseEndDate = value);
          },
          onClearEndDate: () {
            setState(() => _leaseEndDate = null);
          },
          onContactManager: _showManagerHelpDialog,
        )
      else if (_who == 'resident')
        _InvitePermissionsStep(
          preset: _preset,
          permissions: _permissions,
          onPresetChanged: (value) {
            setState(() {
              _applyPreset(value);
            });
          },
          onTogglePermission: (permission, enabled) {
            setState(() {
              _preset = 'custom';
              if (enabled) {
                _permissions.add(permission);
              } else {
                _permissions.remove(permission);
              }
            });
          },
        ),
      _InviteReviewStep(
        who: _who,
        preset: _preset,
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        unitLabel: unitLabel,
        leaseStartDate: _leaseStartDate,
        leaseEndDate: _leaseEndDate,
        formatDate: _formatDate,
        expiresInDays: _expiresInDays,
        onExpiresChanged: (days) => setState(() => _expiresInDays = days),
      ),
    ];

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGrey6,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Invite Person'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _back,
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: _WizardProgress(step: _step, totalSteps: _pageCount),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: pages,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: AppButton(
                label: _step == _pageCount - 1
                    ? (_sending ? 'Sending…' : 'Send Invitation')
                    : 'Continue',
                isLoading: _sending && _step == _pageCount - 1,
                onPressed: _sending ? null : _next,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isValidEmail(String email) {
    if (email.isEmpty) return false;
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);
  }
}

class _HouseholdHeaderCard extends StatelessWidget {
  const _HouseholdHeaderCard({
    required this.buildingName,
    required this.unitNumber,
    required this.memberCount,
    required this.roleLabel,
    required this.summary,
    required this.access,
    required this.onInvite,
  });

  final String buildingName;
  final String unitNumber;
  final int memberCount;
  final String roleLabel;
  final String summary;
  final PropertyAccess access;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF334155)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                CupertinoIcons.person_3_fill,
                color: CupertinoColors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  buildingName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CupertinoColors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Household',
            style: TextStyle(
              color: CupertinoColors.white.withValues(alpha: 0.84),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Unit $unitNumber',
            style: const TextStyle(
              color: CupertinoColors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$memberCount Members',
            style: TextStyle(
              color: CupertinoColors.white.withValues(alpha: 0.80),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatusPill(label: roleLabel),
              _StatusPill(
                label: access.canManageProperty
                    ? 'Owner badge'
                    : 'Resident badge',
              ),
              _StatusPill(label: 'Quick summary'),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            summary,
            style: TextStyle(
              color: CupertinoColors.white.withValues(alpha: 0.80),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: onInvite,
              child: Container(
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: CupertinoColors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: CupertinoColors.white.withValues(alpha: 0.15),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.add_circled_solid,
                      color: CupertinoColors.white,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Invite Person',
                      style: TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                CupertinoIcons.person_2_fill,
                size: 18,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.sectionTitle.copyWith(fontSize: 22),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: AppTypography.secondary.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        child,
      ],
    );
  }
}

class _HouseholdMemberCard extends StatelessWidget {
  const _HouseholdMemberCard({required this.member, required this.onTap});

  final HouseholdMember member;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = member.userName ?? member.userEmail ?? 'Member';
    final relationship = member.relationshipType?.trim();
    final role = member.roleLabel;
    final status = member.lifecycleLabel;
    final permissionSummary = member.permissionKeys.isEmpty
        ? const ['No permissions listed']
        : member.permissionKeys.take(2).map(_permissionLabelForKey).toList();

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: CupertinoColors.black.withValues(alpha: 0.04),
              blurRadius: 18,
              offset: const Offset(0, 8),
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
                  radius: 26,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.10),
                  backgroundImage:
                      member.avatarUrl != null && member.avatarUrl!.isNotEmpty
                      ? NetworkImage(member.avatarUrl!)
                      : null,
                  child: member.avatarUrl == null || member.avatarUrl!.isEmpty
                      ? Text(
                          _initials(name),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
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
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Icon(
                            CupertinoIcons.chevron_forward,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        role,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (relationship != null && relationship.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          relationship.replaceAll('_', ' '),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _StatusPill(label: status),
                if (member.parkingLabels.isNotEmpty)
                  _StatusPill(
                    label: 'Parking ${member.parkingLabels.join(", ")}',
                  ),
                if (member.storageLabels.isNotEmpty)
                  _StatusPill(
                    label: 'Storage ${member.storageLabels.join(", ")}',
                  ),
                if (member.vehicleLabels.isNotEmpty)
                  _StatusPill(label: '${member.vehicleLabels.length} vehicles'),
              ],
            ),
            if (permissionSummary.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: permissionSummary
                    .map((value) => _StatusPill(label: value))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PendingInviteCard extends StatelessWidget {
  const _PendingInviteCard({
    required this.invite,
    required this.busyInviteId,
    required this.onCopyLink,
    required this.onResend,
    required this.onCancel,
  });

  final UnitInvite invite;
  final String? busyInviteId;
  final VoidCallback onCopyLink;
  final VoidCallback onResend;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final busy = busyInviteId == invite.id;
    final roleLabel = HouseholdInviteRoles.productRoleForInvite(
      invite.inviteRole,
    );
    final inviteUrl = invite.inviteUrl ?? invite.plainToken ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary.withValues(alpha: 0.10),
                child: const Icon(
                  CupertinoIcons.person_crop_circle,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      roleLabel,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Status: ${invite.status.replaceAll("_", " ")}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusPill(label: invite.status.replaceAll('_', ' ')),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            invite.expiresAt == null
                ? 'Expires soon'
                : 'Expires ${invite.expiresAt}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          if (inviteUrl.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Copy Link',
                    variant: AppButtonVariant.secondary,
                    onPressed: onCopyLink,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppButton(
                    label: busy ? 'Working…' : 'Resend',
                    isLoading: busy,
                    onPressed: busy ? null : onResend,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: busy ? 'Working…' : 'Cancel',
              variant: AppButtonVariant.danger,
              onPressed: busy ? null : onCancel,
            ),
          ],
        ],
      ),
    );
  }
}

class _HouseholdJoinRequestCard extends StatelessWidget {
  const _HouseholdJoinRequestCard({
    required this.request,
    required this.busyRequestId,
    required this.onApprove,
    required this.onReject,
  });

  final HouseholdJoinRequest request;
  final String? busyRequestId;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final busy = busyRequestId == request.id;
    final unitLabel = request.unitNumber == null || request.unitNumber!.isEmpty
        ? 'Unit'
        : 'Unit ${request.unitNumber}';
    final submittedDate = DateTime.tryParse(
      request.requestedAt ?? '',
    )?.toLocal();
    final submittedAt = submittedDate == null
        ? 'Submitted recently'
        : 'Submitted ${_formatShortDateTime(submittedDate)}';
    final requester =
        request.requesterName ?? request.requesterEmail ?? 'Requester';
    final roleLabel = HouseholdJoinRequest.roleLabel(request.requestedRole);
    final statusLabel = HouseholdJoinRequest.humanStatusLabel(request.status);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary.withValues(alpha: 0.10),
                child: const Icon(
                  CupertinoIcons.person_3_fill,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      requester,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [unitLabel, roleLabel].join(' · '),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusPill(label: statusLabel),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  submittedAt,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
              if ((request.unitInviteId ?? '').isNotEmpty)
                const _MiniWarningBadge(label: 'Invite linked'),
            ],
          ),
          if ((request.requesterEmail ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              request.requesterEmail!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: busy ? 'Working…' : 'Reject',
                  variant: AppButtonVariant.secondary,
                  isLoading: busy,
                  onPressed: busy ? null : onReject,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(
                  label: busy ? 'Working…' : 'Approve',
                  isLoading: busy,
                  onPressed: busy ? null : onApprove,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyReviewState extends StatelessWidget {
  const _EmptyReviewState({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniWarningBadge extends StatelessWidget {
  const _MiniWarningBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: CupertinoColors.systemOrange.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: CupertinoColors.systemOrange,
        ),
      ),
    );
  }
}

class _TimelineItem {
  const _TimelineItem({
    required this.title,
    required this.subtitle,
    required this.timestamp,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final String timestamp;
  final IconData icon;
}

class _TimelineItemCard extends StatelessWidget {
  const _TimelineItemCard({required this.item});

  final _TimelineItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(item.icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.timestamp,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _formatShortDateTime(DateTime value) {
  final month = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][value.month - 1];
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final period = value.hour >= 12 ? 'PM' : 'AM';
  return '$month ${value.day}, $hour:$minute $period';
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label.replaceAll('_', ' '),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _MemberDetailHero extends StatelessWidget {
  const _MemberDetailHero({required this.member, required this.unitLabel});

  final HouseholdMember member;
  final String unitLabel;

  @override
  Widget build(BuildContext context) {
    final name = member.userName ?? member.userEmail ?? 'Member';
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF111827), Color(0xFF334155)],
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: CupertinoColors.white.withValues(alpha: 0.12),
                backgroundImage:
                    member.avatarUrl != null && member.avatarUrl!.isNotEmpty
                    ? NetworkImage(member.avatarUrl!)
                    : null,
                child: member.avatarUrl == null || member.avatarUrl!.isEmpty
                    ? Text(
                        _initials(name),
                        style: const TextStyle(
                          color: CupertinoColors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      unitLabel,
                      style: TextStyle(
                        color: CupertinoColors.white.withValues(alpha: 0.78),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatusPill(label: member.roleLabel),
              if (member.relationshipType != null &&
                  member.relationshipType!.isNotEmpty)
                _StatusPill(
                  label: member.relationshipType!.replaceAll('_', ' '),
                ),
              _StatusPill(label: member.lifecycleLabel),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.member});

  final HouseholdMember member;

  @override
  Widget build(BuildContext context) {
    final details = <String>[
      if (member.userEmail != null) 'Email: ${member.userEmail}',
      if (member.residentRole != null) 'Resident role: ${member.residentRole}',
      if (member.termType != null) 'Term: ${member.termType}',
      if (member.moveInDate != null) 'Move-in: ${member.moveInDate}',
      if (member.lifecycleDetails != null) member.lifecycleDetails!,
    ];

    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _InfoRow(label: 'Role', value: member.roleLabel),
          _InfoRow(
            label: 'Relationship',
            value: member.relationshipType?.replaceAll('_', ' ') ?? 'Not set',
          ),
          _InfoRow(label: 'Status', value: member.lifecycleLabel),
          for (final detail in details) ...[
            const SizedBox(height: 4),
            Text(
              detail,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PermissionsSummary extends StatelessWidget {
  const _PermissionsSummary({required this.member});

  final HouseholdMember member;

  @override
  Widget build(BuildContext context) {
    final permissions = member.permissionKeys;
    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (permissions.isEmpty)
            const Text(
              'No permissions listed.',
              style: TextStyle(color: AppColors.textSecondary),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: permissions
                  .map(
                    (permission) =>
                        _StatusPill(label: _permissionLabelForKey(permission)),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }
}

class _AssetsSummary extends StatelessWidget {
  const _AssetsSummary({required this.member});

  final HouseholdMember member;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: Column(
        children: [
          _InfoRow(
            label: 'Parking',
            value: member.parkingLabels.isEmpty
                ? 'None'
                : member.parkingLabels.join(', '),
          ),
          _InfoRow(
            label: 'Storage',
            value: member.storageLabels.isEmpty
                ? 'None'
                : member.storageLabels.join(', '),
          ),
          _InfoRow(
            label: 'Vehicles',
            value: member.vehicleLabels.isEmpty
                ? '0'
                : member.vehicleLabels.length.toString(),
          ),
        ],
      ),
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionEditorSheet extends ConsumerStatefulWidget {
  const _PermissionEditorSheet({required this.unitId, required this.member});

  final String unitId;
  final HouseholdMember member;

  @override
  ConsumerState<_PermissionEditorSheet> createState() =>
      _PermissionEditorSheetState();
}

class _PermissionEditorSheetState
    extends ConsumerState<_PermissionEditorSheet> {
  late final Set<String> _permissions;
  bool _saving = false;
  String _preset = 'custom';

  @override
  void initState() {
    super.initState();
    _permissions = widget.member.permissionKeys.toSet();
  }

  void _applyPreset(String preset) {
    setState(() {
      _preset = preset;
      _permissions
        ..clear()
        ..addAll(_presetPermissions(preset));
    });
  }

  List<String> _presetPermissions(String preset) {
    return switch (preset) {
      'owner' =>
        householdPermissionCatalog
            .expand((group) => group.entries)
            .map((entry) => entry.key)
            .toList(),
      'resident' => const [
        'services.amenities.reserve',
        'services.guest_suite.reserve',
        'services.visitor_parking.reserve',
        'services.packages.view',
        'services.maintenance.create',
        'community.post',
        'community.comment',
      ],
      'family' => const [
        'services.amenities.reserve',
        'services.guest_suite.reserve',
        'services.visitor_parking.reserve',
        'services.packages.view',
        'services.maintenance.create',
        'community.post',
        'community.comment',
        'documents.household.upload',
      ],
      'guest' => const [
        'services.visitor_parking.reserve',
        'community.comment',
      ],
      _ => _permissions.toList(),
    };
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(householdServiceProvider)
          .updateMemberPermissions(
            unitId: widget.unitId,
            userId: widget.member.userId,
            permissions: _permissions.toList(),
          );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) {
        OperationalFeedback.neutral(
          ref,
          'Could not save permissions right now.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPopupSurface(
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.88,
          child: Material(
            color: CupertinoColors.systemGrey6,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Edit Permissions',
                          style: AppTypography.sectionTitle.copyWith(
                            fontSize: 22,
                          ),
                        ),
                      ),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Icon(CupertinoIcons.xmark),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Expanded(
                    child: ListView(
                      children: [
                        _PresetChooser(
                          preset: _preset,
                          onChanged: _applyPreset,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        for (final group in householdPermissionCatalog) ...[
                          Text(
                            group.title,
                            style: AppTypography.title.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (group.subtitle != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              group.subtitle!,
                              style: AppTypography.secondary.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          for (final entry in group.entries) ...[
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(AppSpacing.md),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          entry.label,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _permissionHelpText(entry.key),
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  CupertinoSwitch(
                                    value: _permissions.contains(entry.key),
                                    onChanged: (value) {
                                      setState(() {
                                        _preset = 'custom';
                                        if (value) {
                                          _permissions.add(entry.key);
                                        } else {
                                          _permissions.remove(entry.key);
                                        }
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.sm),
                        ],
                      ],
                    ),
                  ),
                  AppButton(
                    label: _saving ? 'Saving…' : 'Save Changes',
                    isLoading: _saving,
                    onPressed: _saving ? null : _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PresetChooser extends StatelessWidget {
  const _PresetChooser({required this.preset, required this.onChanged});

  final String preset;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Permission presets',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Material(
          color: Colors.transparent,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _HouseholdInviteWizardScreenState._presets
                .map(
                  (entry) => ChoiceChip(
                    label: Text(entry.$2),
                    selected: preset == entry.$1,
                    onSelected: (_) => onChanged(entry.$1),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _InviteWhoStep extends StatelessWidget {
  const _InviteWhoStep({required this.selected, required this.onSelected});

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return _WizardStepScaffold(
      title: 'Who are you inviting?',
      subtitle: 'Pick the person type first. We’ll tailor the next steps.',
      child: _WizardChoices(
        options: _HouseholdInviteWizardScreenState._whoOptions,
        selected: selected,
        onSelected: onSelected,
      ),
    );
  }
}

class _InviteContactStep extends StatelessWidget {
  const _InviteContactStep({
    required this.emailController,
    required this.phoneController,
    required this.emailError,
    required this.onEmailChanged,
    required this.onPhoneChanged,
  });

  final TextEditingController emailController;
  final TextEditingController phoneController;
  final String? emailError;
  final ValueChanged<String> onEmailChanged;
  final ValueChanged<String> onPhoneChanged;

  @override
  Widget build(BuildContext context) {
    return _WizardStepScaffold(
      title: 'Where should we send the invitation?',
      subtitle: 'The invitation link will be sent to this email address.',
      child: ListView(
        children: [
          AppTextField(
            controller: emailController,
            label: 'Email *',
            placeholder: 'alex@example.com',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            errorText: emailError,
            onChanged: onEmailChanged,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'The invitation link will be sent to this email address.',
            style: AppTypography.bodySm.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: phoneController,
            label: 'Phone (optional)',
            placeholder: '(555) 000-0000',
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            onChanged: onPhoneChanged,
          ),
          if (phoneController.text.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'This phone number may be used for future SMS invitations.',
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InvitePermissionsStep extends StatelessWidget {
  const _InvitePermissionsStep({
    required this.preset,
    required this.permissions,
    required this.onPresetChanged,
    required this.onTogglePermission,
  });

  final String preset;
  final Set<String> permissions;
  final ValueChanged<String> onPresetChanged;
  final void Function(String permission, bool value) onTogglePermission;

  @override
  Widget build(BuildContext context) {
    return _WizardStepScaffold(
      title: 'Permissions',
      subtitle: 'Choose a preset or fine-tune what this person can access.',
      child: ListView(
        children: [
          Material(
            color: Colors.transparent,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _HouseholdInviteWizardScreenState._presets
                  .map(
                    (entry) => ChoiceChip(
                      label: Text(entry.$2),
                      selected: preset == entry.$1,
                      onSelected: (_) => onPresetChanged(entry.$1),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final group in householdPermissionCatalog) ...[
            Text(
              group.title,
              style: AppTypography.title.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (group.subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                group.subtitle!,
                style: AppTypography.secondary.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            for (final entry in group.entries) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.label,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _permissionHelpText(entry.key),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    CupertinoSwitch(
                      value: permissions.contains(entry.key),
                      onChanged: (value) =>
                          onTogglePermission(entry.key, value),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

class _InviteTenantLeaseStep extends StatelessWidget {
  const _InviteTenantLeaseStep({
    required this.leaseStartDate,
    required this.leaseEndDate,
    required this.errorText,
    required this.showReplacementHelpActions,
    required this.formatDate,
    required this.pickDate,
    required this.onStartDateChanged,
    required this.onEndDateChanged,
    required this.onClearEndDate,
    required this.onContactManager,
  });

  final DateTime? leaseStartDate;
  final DateTime? leaseEndDate;
  final String? errorText;
  final bool showReplacementHelpActions;
  final String Function(DateTime? value) formatDate;
  final Future<DateTime?> Function(DateTime? initial) pickDate;
  final ValueChanged<DateTime> onStartDateChanged;
  final ValueChanged<DateTime> onEndDateChanged;
  final VoidCallback onClearEndDate;
  final Future<void> Function() onContactManager;

  @override
  Widget build(BuildContext context) {
    return _WizardStepScaffold(
      title: 'Lease',
      subtitle: 'Set the lease dates for this tenant invitation.',
      child: ListView(
        children: [
          _DateField(
            label: 'Lease Start Date *',
            value: formatDate(leaseStartDate),
            onTap: () async {
              final picked = await pickDate(leaseStartDate);
              if (picked != null) {
                onStartDateChanged(picked);
              }
            },
          ),
          const SizedBox(height: AppSpacing.md),
          _DateField(
            label: 'Lease End Date (optional)',
            value: leaseEndDate == null ? 'Not set' : formatDate(leaseEndDate),
            onTap: () async {
              final picked = await pickDate(
                leaseEndDate ?? leaseStartDate ?? DateTime.now(),
              );
              if (picked != null) {
                onEndDateChanged(picked);
              }
            },
          ),
          if (leaseEndDate != null) ...[
            const SizedBox(height: AppSpacing.xs),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: onClearEndDate,
              child: const Text('Clear end date'),
            ),
          ],
          if (errorText != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              errorText!,
              style: AppTypography.bodySm.copyWith(color: AppColors.danger),
            ),
            if (showReplacementHelpActions) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.sm,
                      ),
                      color: CupertinoColors.systemGrey5,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      onPressed: () async {
                        final picked = await pickDate(leaseStartDate);
                        if (picked != null) {
                          onStartDateChanged(picked);
                        }
                      },
                      child: const Text('Change lease start date'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.sm,
                      ),
                      color: CupertinoColors.systemGrey5,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      onPressed: onContactManager,
                      child: const Text('Contact building manager'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _InviteReviewStep extends StatelessWidget {
  const _InviteReviewStep({
    required this.who,
    required this.preset,
    required this.email,
    required this.phone,
    required this.unitLabel,
    required this.leaseStartDate,
    required this.leaseEndDate,
    required this.formatDate,
    required this.expiresInDays,
    required this.onExpiresChanged,
  });

  final String who;
  final String preset;
  final String email;
  final String phone;
  final String unitLabel;
  final DateTime? leaseStartDate;
  final DateTime? leaseEndDate;
  final String Function(DateTime? value) formatDate;
  final int expiresInDays;
  final ValueChanged<int> onExpiresChanged;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[
      _ReviewRow(label: 'Recipient', value: email),
      if (phone.isNotEmpty) _ReviewRow(label: 'Phone', value: phone),
      _ReviewRow(label: 'Role', value: _inviteRoleLabel(who)),
      if (who == 'tenant') ...[
        _ReviewRow(label: 'Lease Start', value: formatDate(leaseStartDate)),
        _ReviewRow(
          label: 'Lease End',
          value: leaseEndDate == null ? 'Not set' : formatDate(leaseEndDate),
        ),
      ],
      if (who == 'resident')
        _ReviewRow(
          label: 'Permission preset',
          value: _presetLabelForKey(preset),
        ),
      _ReviewRow(label: 'Unit', value: unitLabel),
    ];

    return _WizardStepScaffold(
      title: 'Review',
      subtitle: 'Make sure everything looks right before sending.',
      child: ListView(
        children: [
          ...rows,
          const SizedBox(height: AppSpacing.md),
          CupertinoFormSection.insetGrouped(
            header: const Text('Expiration'),
            children: [
              CupertinoFormRow(
                prefix: const Text('Expires in'),
                child: CupertinoSlidingSegmentedControl<int>(
                  children: const {
                    3: Text('3d'),
                    7: Text('7d'),
                    14: Text('14d'),
                  },
                  groupValue: expiresInDays,
                  onValueChanged: (value) {
                    if (value != null) onExpiresChanged(value);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.label.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.sm,
            ),
            child: Text(
              value,
              style: AppTypography.body.copyWith(color: AppColors.textPrimary),
            ),
          ),
        ),
      ],
    );
  }
}

class _WizardStepScaffold extends StatelessWidget {
  const _WizardStepScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.sectionTitle.copyWith(fontSize: 24)),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: AppTypography.secondary.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _WizardProgress extends StatelessWidget {
  const _WizardProgress({required this.step, required this.totalSteps});

  final int step;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < totalSteps; i++) ...[
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 6,
              decoration: BoxDecoration(
                color: i <= step
                    ? AppColors.primary
                    : AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          if (i != totalSteps - 1) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _WizardChoices extends StatelessWidget {
  const _WizardChoices({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<(String, String)> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: options.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final option = options[index];
        final isSelected = selected == option.$1;
        return GestureDetector(
          onTap: () => onSelected(option.$1),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primary.withValues(alpha: 0.08)
                  : AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    option.$2,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (isSelected)
                  const Icon(
                    CupertinoIcons.check_mark_circled_solid,
                    color: AppColors.primary,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _HouseholdSkeleton extends StatelessWidget {
  const _HouseholdSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppShimmer.wrap(
      child: ListView(
        padding: TabShellPadding.scroll(
          context,
          base: const EdgeInsets.all(AppSpacing.lg),
        ),
        children: const [
          SkeletonBox(height: 280, radius: AppRadius.lg),
          SizedBox(height: AppSpacing.xl),
          SkeletonBox(height: 180, radius: AppRadius.lg),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 180, radius: AppRadius.lg),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 140, radius: AppRadius.lg),
        ],
      ),
    );
  }
}

List<Widget> _withSpacing(List<Widget> widgets) {
  final visible = widgets.where((widget) => widget is! SizedBox).toList();
  final result = <Widget>[];
  for (var i = 0; i < visible.length; i++) {
    result.add(visible[i]);
    if (i != visible.length - 1) {
      result.add(const SizedBox(height: AppSpacing.xl));
    }
  }
  return result;
}

List<_TimelineItem> _activityItems(
  List<Map<String, dynamic>> history,
  List<HouseholdMember> activePeople,
) {
  final peopleById = {for (final person in activePeople) person.userId: person};
  final items = <_TimelineItem>[];
  for (final entry in history.take(6)) {
    final title =
        entry['title']?.toString().trim() ??
        entry['action']?.toString().trim() ??
        entry['event']?.toString().trim() ??
        'Activity update';
    final subtitle =
        entry['description']?.toString().trim() ??
        entry['details']?.toString().trim() ??
        entry['note']?.toString().trim() ??
        '';
    final name =
        entry['user_name']?.toString().trim() ??
        entry['actor_name']?.toString().trim() ??
        entry['member_name']?.toString().trim() ??
        '';
    final userId = entry['user_id']?.toString();
    final person = userId != null ? peopleById[userId] : null;
    final timestamp =
        entry['created_at']?.toString().trim() ??
        entry['time']?.toString().trim() ??
        entry['occurred_at']?.toString().trim() ??
        '';
    items.add(
      _TimelineItem(
        title: title,
        subtitle: [
          if (name.isNotEmpty) name,
          if (subtitle.isNotEmpty) subtitle,
          if (person?.roleLabel != null) person!.roleLabel,
        ].join(' • '),
        timestamp: timestamp.isEmpty ? 'Just now' : timestamp,
        icon: CupertinoIcons.clock_solid,
      ),
    );
  }
  return items;
}

List<_TimelineItem> _memberActivityItems(
  List<Map<String, dynamic>> history,
  HouseholdMember member,
) {
  final name = member.userName ?? member.userEmail ?? '';
  final matched = history.where((entry) {
    final userId = entry['user_id']?.toString();
    final memberId = entry['member_id']?.toString();
    final actorName =
        entry['user_name']?.toString() ??
        entry['actor_name']?.toString() ??
        entry['member_name']?.toString() ??
        '';
    return userId == member.userId ||
        memberId == member.userId ||
        (name.isNotEmpty && actorName.contains(name));
  }).toList();
  return _activityItems(matched, [member]);
}

List<HouseholdMember> _visiblePeople(
  HouseholdUiContext ui,
  List<HouseholdMember> members,
) {
  final people = <HouseholdMember>[];
  final owner = ui.currentPropertyOwner;
  final manager = ui.currentHouseholdManager;
  final seen = <String>{};
  void addIfNew(HouseholdMember member) {
    if (seen.add(member.userId)) {
      people.add(member);
    }
  }

  if (owner != null && !owner.isEmpty) {
    addIfNew(
      HouseholdMember(
        id: owner.id,
        userId: owner.id,
        unitId: ui.occupancy?.unitId ?? '',
        role: 'owner',
        isHouseholdManager: false,
        householdMemberRole: 'owner',
        status: 'active',
        userName: owner.name,
      ),
    );
  }

  if (manager != null && !manager.isEmpty) {
    addIfNew(
      HouseholdMember(
        id: manager.id,
        userId: manager.id,
        unitId: ui.occupancy?.unitId ?? '',
        role: 'manager',
        isHouseholdManager: true,
        householdMemberRole: 'manager',
        status: 'active',
        userName: manager.name,
      ),
    );
  }

  for (final member in members) {
    addIfNew(member);
  }

  return people;
}

int _displayMemberCount(HouseholdUiContext ui, List<HouseholdMember> members) {
  final ids = <String>{};
  if (ui.currentPropertyOwner != null && !ui.currentPropertyOwner!.isEmpty) {
    ids.add(ui.currentPropertyOwner!.id);
  }
  if (ui.currentHouseholdManager != null &&
      !ui.currentHouseholdManager!.isEmpty) {
    ids.add(ui.currentHouseholdManager!.id);
  }
  for (final member in members) {
    ids.add(member.userId);
  }
  return ids.length;
}

String _permissionLabelForKey(String permission) {
  for (final group in householdPermissionCatalog) {
    for (final entry in group.entries) {
      if (entry.key == permission) return entry.label;
    }
  }
  return permission.replaceAll('.', ' ');
}

String _permissionHelpText(String permission) {
  return switch (permission) {
    'services.amenities.reserve' => 'Book shared amenities for the household.',
    'services.guest_suite.reserve' => 'Reserve guest suites when available.',
    'services.visitor_parking.reserve' =>
      'Create visitor parking passes for guests.',
    'services.packages.view' => 'See package and parcel updates.',
    'services.maintenance.create' => 'Submit maintenance requests.',
    'community.post' => 'Share updates in community spaces.',
    'community.comment' => 'React and reply to community posts.',
    'documents.household.upload' => 'Upload and manage household documents.',
    _ => 'Permission access within the household.',
  };
}

String _presetLabelForKey(String preset) {
  return switch (preset) {
    'owner' => 'Owner',
    'resident' => 'Resident',
    'custom' => 'Custom',
    _ => preset.replaceAll('_', ' '),
  };
}

String _inviteRoleLabel(String role) {
  return switch (role) {
    'owner' => 'Owner',
    'tenant' => 'Tenant',
    'resident' => 'Resident',
    _ => role.replaceAll('_', ' '),
  };
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'M';
  if (parts.length == 1) return parts.first.characters.first.toUpperCase();
  return '${parts.first.characters.first}${parts.last.characters.first}'
      .toUpperCase();
}
