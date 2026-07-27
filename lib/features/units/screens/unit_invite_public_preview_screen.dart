import 'package:dio/dio.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../design_system/design_system.dart';
import '../../../models/api_error.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../auth/models/auth_session.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/active_context.dart';
import '../models/unit_invite_public_preview.dart';
import '../providers/pending_invitation_provider.dart';
import '../services/household_service.dart';
import '../utils/unit_invite_accept_errors.dart';
import '../widgets/household_product_widgets.dart';

class UnitInvitePublicPreviewScreen extends ConsumerStatefulWidget {
  const UnitInvitePublicPreviewScreen({super.key, required this.token});

  final String token;

  @override
  ConsumerState<UnitInvitePublicPreviewScreen> createState() =>
      _UnitInvitePublicPreviewScreenState();
}

class _UnitInvitePublicPreviewScreenState
    extends ConsumerState<UnitInvitePublicPreviewScreen> {
  UnitInvitePublicPreview? _preview;
  UnitInvite? _authPreview;
  UnitInviteInvalidReason? _invalidReason;
  Object? _error;
  bool _loading = true;
  bool _accepting = false;
  bool _notFound = false;
  bool _resumeAttempted = false;
  bool _showAcceptedWaiting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref
          .read(pendingInvitationProvider.notifier)
          .setPending(widget.token);
      await _loadPreview();
    });
  }

  Future<void> _loadPreview() async {
    final token = widget.token.trim();
    if (token.length != 64) {
      await ref.read(pendingInvitationProvider.notifier).clearPending();
      setState(() {
        _loading = false;
        _invalidReason = UnitInviteInvalidReason.notFound;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _invalidReason = null;
    });

    try {
      final preview = await ref
          .read(householdServiceProvider)
          .previewInvitePublic(token);
      if (!mounted) return;

      final invalid = invalidReasonForPreview(preview);
      if (invalid != null) {
        await ref.read(pendingInvitationProvider.notifier).clearPending();
      }

      setState(() {
        _preview = preview;
        _invalidReason = invalid;
        _loading = false;
      });

      if (invalid == null) {
        await _loadAuthPreviewIfAvailable();
        await _maybeResumeAccept();
      }
    } catch (error) {
      if (!mounted) return;
      if (error is DioException && error.response?.statusCode == 404) {
        await ref.read(pendingInvitationProvider.notifier).clearPending();
        setState(() {
          _preview = null;
          _error = null;
          _loading = false;
          _notFound = true;
        });
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _loadAuthPreviewIfAvailable() async {
    if (!ref.read(authProvider).isAuthenticated) return;

    try {
      final invite = await ref
          .read(householdServiceProvider)
          .previewInvite(widget.token.trim());
      if (!mounted) return;
      setState(() {
        _authPreview = invite;
      });
    } catch (_) {
      // Keep the public preview usable if the auth-only preview fails.
    }
  }

  Future<void> _maybeResumeAccept() async {
    if (_resumeAttempted || _accepting) return;
    if (!ref.read(authProvider).isAuthenticated) return;
    if (_preview == null || invalidReasonForPreview(_preview!) != null) return;

    if (_authPreview == null) {
      await _loadAuthPreviewIfAvailable();
    }

    _resumeAttempted = true;
    await _acceptInvite();
  }

  Future<void> _continue() async {
    final auth = ref.read(authProvider);

    await ref
        .read(pendingInvitationProvider.notifier)
        .setPending(widget.token.trim());

    if (auth.isAuthenticated) {
      if (_authPreview == null) {
        await _loadAuthPreviewIfAvailable();
      }
      await _acceptInvite();
      return;
    }

    if (!mounted) return;
    context.push(RoutePaths.login);
  }

  Future<void> _acceptInvite() async {
    setState(() {
      _accepting = true;
      _error = null;
    });

    try {
      if (_authPreview == null && ref.read(authProvider).isAuthenticated) {
        await _loadAuthPreviewIfAvailable();
      }
      await ref
          .read(householdServiceProvider)
          .acceptInvite(widget.token.trim());
      await ref.read(pendingInvitationProvider.notifier).clearPending();
      final session = await ref.read(authProvider.notifier).refreshSession();
      if (!mounted) return;
      final unitId = _authPreview?.unitId;
      final occupancy = session == null
          ? null
          : ActiveContext.current(
              session,
              unitIdOverride: unitId,
            ).activeOccupancy;
      if (occupancy?.isOperational == true) {
        context.go(RoutePaths.home);
        return;
      }

      setState(() {
        _accepting = false;
        _showAcceptedWaiting = true;
      });
    } catch (error) {
      await ref.read(pendingInvitationProvider.notifier).clearPending();

      try {
        final preview = await ref
            .read(householdServiceProvider)
            .previewInvitePublic(widget.token.trim());
        if (!mounted) return;
        setState(() {
          _preview = preview;
          _invalidReason =
              invalidReasonForPreview(preview) ??
              UnitInviteInvalidReason.expired;
          _accepting = false;
          _error = null;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _error = error;
          _accepting = false;
        });
      }
    }
  }

  String _formatExpiration(String? iso) {
    if (iso == null || iso.isEmpty) return 'Not specified';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final local = parsed.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$month-$day $hour:$minute';
  }

  String _joiningAsLabel(String role) {
    return switch (role) {
      'primary_tenant' => 'Resident',
      'owner_member' || 'owner' => 'Home owner',
      'tenant_member' || 'tenant' => 'Renter',
      _ => 'Living here',
    };
  }

  String _labelForTermType(String termType) {
    return switch (termType) {
      'fixed_term' => 'Fixed term',
      'month_to_month' => 'Month-to-month',
      'permanent' => 'Permanent',
      _ => termType.replaceAll('_', ' '),
    };
  }

  String _formatDateOnly(String? iso) {
    if (iso == null || iso.isEmpty) return 'Not specified';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final local = parsed.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }

  Future<void> _refreshAcceptedStatus() async {
    if (_authPreview == null && ref.read(authProvider).isAuthenticated) {
      await _loadAuthPreviewIfAvailable();
    }

    final session = await ref.read(authProvider.notifier).refreshSession();
    if (!mounted || session == null) return;

    final unitId = _authPreview?.unitId;
    final occupancy = ActiveContext.current(
      session,
      unitIdOverride: unitId,
    ).activeOccupancy;
    if (occupancy?.isOperational == true) {
      context.go(RoutePaths.home);
      return;
    }

    setState(() {
      _showAcceptedWaiting = true;
      _accepting = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthSession>(authProvider, (previous, next) {
      if (previous?.isAuthenticated == next.isAuthenticated) return;
      if (next.isAuthenticated) {
        _maybeResumeAccept();
      }
    });

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('You\'re invited'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
              return;
            }
            final auth = ref.read(authProvider);
            context.go(
              auth.isAuthenticated ? RoutePaths.home : RoutePaths.login,
            );
          },
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_accepting) {
      return const LoadingIndicator(
        variant: LoadingVariant.spinner,
        message: 'Almost done…',
      );
    }

    if (_showAcceptedWaiting) {
      return _acceptedWaitingView();
    }

    if (_loading) {
      return const LoadingIndicator(variant: LoadingVariant.spinner);
    }

    if (_notFound) {
      return _InvalidInviteState(reason: UnitInviteInvalidReason.notFound);
    }

    if (_invalidReason != null) {
      return _InvalidInviteState(reason: _invalidReason!);
    }

    if (_error != null) {
      return ErrorState(
        message: _error is ApiError
            ? (_error as ApiError).message
            : acceptErrorMessage(_error!),
        onRetry: _loadPreview,
      );
    }

    final preview = _preview;
    if (preview == null) {
      return const ErrorState(message: 'Unable to load this invitation.');
    }

    final building = preview.building;
    final unit = preview.unit;
    final invitation = preview.invitation;
    final inviteDetails = _authPreview;
    final auth = ref.watch(authProvider);
    final unitLabel = unit.number != null && unit.number!.isNotEmpty
        ? 'Unit ${unit.number}${unit.floor != null && unit.floor!.isNotEmpty ? ' · Floor ${unit.floor}' : ''}'
        : 'Unit details unavailable';

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        if (building.photo != null && building.photo!.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: CachedNetworkImage(
                imageUrl: building.photo!,
                fit: BoxFit.cover,
                placeholder: (context, url) =>
                    Container(color: AppColors.surface),
                errorWidget: (context, url, error) => Container(
                  color: AppColors.surface,
                  child: const Icon(CupertinoIcons.building_2_fill, size: 48),
                ),
              ),
            ),
          )
        else
          Container(
            height: 140,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              CupertinoIcons.person_2_fill,
              size: 48,
              color: AppColors.textSecondary,
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'You\'re invited to join this home',
          style: AppTypography.sectionTitle.copyWith(fontSize: 22),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Accept to connect with everyone in this unit.',
          style: AppTypography.secondary.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        HouseholdPreviewFactCard(
          label: 'Building',
          value: building.name ?? 'Building',
          icon: CupertinoIcons.building_2_fill,
        ),
        if (building.address != null && building.address!.isNotEmpty)
          HouseholdPreviewFactCard(
            label: 'Address',
            value: building.address!,
            icon: CupertinoIcons.location,
          ),
        HouseholdPreviewFactCard(
          label: 'Unit',
          value: unitLabel,
          icon: CupertinoIcons.home,
        ),
        HouseholdPreviewFactCard(
          label: 'Invited by',
          value: preview.invitedBy.name ?? 'Someone in your home',
          icon: CupertinoIcons.person_crop_circle,
        ),
        HouseholdPreviewFactCard(
          label: 'Joining as',
          value: _joiningAsLabel(invitation.role),
          icon: CupertinoIcons.person_badge_plus,
        ),
        if (inviteDetails?.occupancyStartDate != null)
          HouseholdPreviewFactCard(
            label: 'Occupancy start',
            value: _formatDateOnly(inviteDetails!.occupancyStartDate),
            icon: CupertinoIcons.calendar,
          ),
        if (inviteDetails?.termType != null)
          HouseholdPreviewFactCard(
            label: 'Term type',
            value: _labelForTermType(inviteDetails!.termType!),
            icon: CupertinoIcons.repeat,
          ),
        if (inviteDetails?.occupancyEndDate != null &&
            inviteDetails?.termType == 'fixed_term')
          HouseholdPreviewFactCard(
            label: 'Occupancy end',
            value: _formatDateOnly(inviteDetails!.occupancyEndDate),
            icon: CupertinoIcons.calendar_badge_minus,
          ),
        if (inviteDetails?.invitationNotes != null &&
            inviteDetails!.invitationNotes!.trim().isNotEmpty)
          HouseholdPreviewFactCard(
            label: 'Notes',
            value: inviteDetails.invitationNotes!.trim(),
            icon: CupertinoIcons.text_alignleft,
          ),
        HouseholdPreviewFactCard(
          label: 'Invitation status',
          value:
              inviteDetails?.invitationLifecycleStatus ??
              inviteDetails?.status ??
              invitation.status,
          icon: CupertinoIcons.info_circle,
        ),
        HouseholdPreviewFactCard(
          label: 'Good until',
          value: _formatExpiration(invitation.expiresAt),
          icon: CupertinoIcons.time,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: auth.isAuthenticated ? 'Accept' : 'Continue',
          onPressed: _continue,
        ),
        if (!auth.isAuthenticated) ...[
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Sign in or create an account to join this home.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ],
    );
  }

  Widget _acceptedWaitingView() {
    final invite = _authPreview;
    final startDate = invite?.occupancyStartDate;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _InfoBanner(
          title: 'You\'re accepted',
          message: startDate == null
              ? 'Your access starts soon.'
              : 'Your access starts on ${_formatDateOnly(startDate)}.',
        ),
        const SizedBox(height: AppSpacing.lg),
        if (invite != null) ...[
          HouseholdPreviewFactCard(
            label: 'Invited role',
            value: _joiningAsLabel(
              _preview?.invitation.role ?? 'primary_tenant',
            ),
            icon: CupertinoIcons.person_badge_plus,
          ),
          if (invite.occupancyStartDate != null)
            HouseholdPreviewFactCard(
              label: 'Occupancy start',
              value: _formatDateOnly(invite.occupancyStartDate),
              icon: CupertinoIcons.calendar,
            ),
          if (invite.termType != null)
            HouseholdPreviewFactCard(
              label: 'Term type',
              value: _labelForTermType(invite.termType!),
              icon: CupertinoIcons.repeat,
            ),
          if (invite.occupancyEndDate != null &&
              invite.termType == 'fixed_term')
            HouseholdPreviewFactCard(
              label: 'Occupancy end',
              value: _formatDateOnly(invite.occupancyEndDate),
              icon: CupertinoIcons.calendar_badge_minus,
            ),
          if (invite.invitationNotes != null &&
              invite.invitationNotes!.trim().isNotEmpty)
            HouseholdPreviewFactCard(
              label: 'Notes',
              value: invite.invitationNotes!.trim(),
              icon: CupertinoIcons.text_alignleft,
            ),
          HouseholdPreviewFactCard(
            label: 'Invitation status',
            value: invite.invitationLifecycleStatus ?? invite.status,
            icon: CupertinoIcons.info_circle,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppButton(label: 'Refresh status', onPressed: _refreshAcceptedStatus),
      ],
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _InvalidInviteState extends ConsumerWidget {
  const _InvalidInviteState({required this.reason});

  final UnitInviteInvalidReason reason;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (title, message, icon) = switch (reason) {
      UnitInviteInvalidReason.expired => (
        'Invitation expired',
        'This invitation is no longer valid.',
        CupertinoIcons.time,
      ),
      UnitInviteInvalidReason.revoked => (
        'Invitation revoked',
        'This invitation has been cancelled.',
        CupertinoIcons.xmark_circle,
      ),
      UnitInviteInvalidReason.used => (
        'Already used',
        'Ask for a new invitation from someone in your home.',
        CupertinoIcons.person_crop_circle_badge_xmark,
      ),
      UnitInviteInvalidReason.exhausted => (
        'Invitation unavailable',
        'This invitation has already been used.',
        CupertinoIcons.exclamationmark_triangle,
      ),
      UnitInviteInvalidReason.notFound => (
        'Invitation not found',
        'This invitation link is invalid.',
        CupertinoIcons.link,
      ),
    };

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EmptyState(title: title, message: message, icon: icon),
          const Spacer(),
          AppButton(
            label: ref.watch(authProvider).isAuthenticated
                ? 'Go to home'
                : 'Done',
            variant: AppButtonVariant.secondary,
            onPressed: () => context.go(
              ref.read(authProvider).isAuthenticated
                  ? RoutePaths.home
                  : RoutePaths.login,
            ),
          ),
        ],
      ),
    );
  }
}
