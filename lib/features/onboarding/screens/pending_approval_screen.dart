import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/signed_in_account_bar.dart';
import '../../../widgets/ux_waiting_progress.dart';
import '../../auth/models/auth_session.dart';
import '../../auth/providers/auth_provider.dart';
import '../utils/unit_claim_flow.dart';
import '../models/resident_session.dart';

class PendingApprovalScreen extends ConsumerStatefulWidget {
  const PendingApprovalScreen({super.key});

  @override
  ConsumerState<PendingApprovalScreen> createState() =>
      _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends ConsumerState<PendingApprovalScreen> {
  Timer? _pollTimer;
  DateTime? _lastCheckedAt;
  bool _isRefreshing = false;
  bool _isResubmitting = false;
  String? _feedbackMessage;
  bool _feedbackIsError = false;
  bool _didNavigateHome = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startPolling();
      _evaluateSession(ref.read(authProvider).resident);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted || _isRefreshing) return;
      _refreshSession(showPendingMessage: false);
    });
  }

  Future<void> _refreshSession({required bool showPendingMessage}) async {
    if (_isRefreshing) return;
    setState(() {
      _isRefreshing = true;
      _feedbackMessage = null;
    });

    debugPrint(
      '[pending_approval] refreshing session (manual=$showPendingMessage)',
    );
    final session = await ref.read(authProvider.notifier).refreshSession();
    debugPrint(
      '[pending_approval] refreshSession returned: ${session?.onboardingState ?? 'null'}; isVerified=${session?.isVerified ?? false}',
    );
    if (!mounted) return;

    _lastCheckedAt = DateTime.now();
    setState(() {
      _isRefreshing = false;
    });
    _evaluateSession(session, showPendingMessage: showPendingMessage);
  }

  void _evaluateSession(
    ResidentSession? session, {
    bool showPendingMessage = false,
  }) {
    final auth = ref.read(authProvider);
    final resident = session ?? auth.resident;
    if (resident == null) return;

    if (auth.status != AuthStatus.authenticated) return;

    if (resident.isVerified) {
      if (_didNavigateHome) return;
      _didNavigateHome = true;
      setState(() {
        _feedbackMessage = 'You\'re connected! Opening your home…';
        _feedbackIsError = false;
      });
      _pollTimer?.cancel();
      Future<void>.delayed(const Duration(seconds: 1), () {
        if (mounted) context.go(RoutePaths.home);
      });
      return;
    }

    if (resident.onboardingState == 'rejected') {
      setState(() {
        _feedbackMessage = null;
        _feedbackIsError = false;
      });
      return;
    }

    if (showPendingMessage) {
      setState(() {
        _feedbackMessage =
            'Still in progress. We\'ll notify you when there\'s an update.';
        _feedbackIsError = false;
      });
      _showCupertinoMessage(
        'Status refreshed',
        'We\'re still reviewing your information.',
      );
    }
  }

  Future<void> _manualRefresh() async {
    await _refreshSession(showPendingMessage: true);
  }

  void _showCupertinoMessage(String title, String message) {
    showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime? value) {
    if (value == null) return '—';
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
    return '$month ${value.day}, ${value.year} $hour:$minute $period';
  }

  String _roleLabel(String role) {
    return switch (role.toLowerCase()) {
      'owner' => 'Home owner',
      'tenant' => 'Renter',
      'resident' => 'Living here',
      _ => 'Living here',
    };
  }

  ClaimSummary? _currentClaim(ResidentSession session) {
    return session.latestClaim ??
        session.pendingClaims.firstOrNull?.toSummary();
  }

  bool _isClaimRejected(ResidentSession session) {
    if (session.onboardingState == 'rejected') return true;
    final claim = _currentClaim(session);
    return claim?.status.toLowerCase() == 'rejected';
  }

  Future<void> _resubmitDocuments(ResidentSession session) async {
    final claim = _currentClaim(session);
    if (claim == null || claim.unitId == null || claim.unitId!.isEmpty) {
      setState(() {
        _feedbackMessage =
            'We could not find your unit details. Pull to refresh and try again.';
        _feedbackIsError = true;
      });
      return;
    }

    setState(() {
      _isResubmitting = true;
      _feedbackMessage = null;
      _feedbackIsError = false;
    });

    try {
      final completed = await resubmitClaimVerification(
        context: context,
        ref: ref,
        claim: claim,
      );
      if (!completed) return;
      if (!mounted) return;
      await _refreshSession(showPendingMessage: false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _feedbackMessage = userFacingClaimErrorMessage(e);
        _feedbackIsError = true;
      });
    } finally {
      if (mounted) setState(() => _isResubmitting = false);
    }
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _pendingTitle(ResidentSession session) {
    return 'We\'re reviewing your information';
  }

  String _pendingSubtitle(ResidentSession session) {
    return 'We\'ll notify you as soon as everything is confirmed.';
  }

  String _whoActs(ResidentSession session) {
    final role = session.latestClaim?.requestedRole.toLowerCase() ?? '';
    return switch (role) {
      'owner' => 'Building management',
      'tenant' => 'Building management',
      _ => 'The person who manages your home',
    };
  }

  String _whatNext(ResidentSession session) {
    final role = session.latestClaim?.requestedRole.toLowerCase() ?? '';
    return switch (role) {
      'owner' => 'Once confirmed, you\'ll have full access to your home.',
      'tenant' => 'Once confirmed, you can finish setting up your home.',
      _ => 'Once approved, you\'ll receive an invitation to join.',
    };
  }

  Widget _buildRejectedView(ResidentSession session) {
    final claim = _currentClaim(session);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const SignedInAccountBar(),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                CupertinoIcons.exclamationmark_shield_fill,
                size: 44,
                color: CupertinoColors.systemRed,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Update your documents',
                style: AppTypography.sectionTitle.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Your residency request was not approved. Upload your documents again so management can review them.',
                style: AppTypography.secondary.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if ((claim?.rejectionReason ?? '').isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Reason',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  claim!.rejectionReason!,
                  style: AppTypography.secondary.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_feedbackMessage != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Text(
              _feedbackMessage!,
              style: AppTypography.bodySm.copyWith(
                color: _feedbackIsError
                    ? CupertinoColors.systemRed
                    : AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your request',
                style: AppTypography.title.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _infoRow('Building', claim?.buildingName ?? '—'),
              _infoRow('Unit', claim?.unitNumber ?? '—'),
              _infoRow('Living as', _roleLabel(claim?.requestedRole ?? '—')),
              _infoRow('Submitted', _formatDateTime(claim?.submittedAt)),
              _infoRow('Last checked', _formatDateTime(_lastCheckedAt)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: _isResubmitting ? 'Opening upload…' : 'Upload documents again',
          isLoading: _isResubmitting,
          onPressed: _isResubmitting ? null : () => _resubmitDocuments(session),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: _isRefreshing ? 'Refreshing…' : 'Refresh status',
          variant: AppButtonVariant.secondary,
          isLoading: _isRefreshing,
          onPressed: _isRefreshing ? null : _manualRefresh,
        ),
      ],
    );
  }

  Widget _buildPendingView(ResidentSession session) {
    final claim = _currentClaim(session);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const SignedInAccountBar(),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: UxWaitingProgress(
            title: _pendingTitle(session),
            summary: _pendingSubtitle(session),
            whoActs: _whoActs(session),
            whatNext: _whatNext(session),
            currentStepIndex: 1,
            steps: const [
              'Information submitted',
              'Reviewing your documents',
              'You\'re connected',
            ],
            statusLabel: 'In progress',
          ),
        ),
        if (_feedbackMessage != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Text(
              _feedbackMessage!,
              style: AppTypography.bodySm.copyWith(
                color: _feedbackIsError
                    ? CupertinoColors.systemRed
                    : AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your request',
                style: AppTypography.title.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _infoRow('Building', claim?.buildingName ?? '—'),
              _infoRow('Unit', claim?.unitNumber ?? '—'),
              _infoRow('Living as', _roleLabel(claim?.requestedRole ?? '—')),
              _infoRow('Submitted', _formatDateTime(claim?.submittedAt)),
              _infoRow('Last checked', _formatDateTime(_lastCheckedAt)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: _isRefreshing ? 'Refreshing…' : 'Refresh status',
          variant: AppButtonVariant.secondary,
          isLoading: _isRefreshing,
          onPressed: _isRefreshing ? null : _manualRefresh,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          _lastCheckedAt == null
              ? 'Not checked yet'
              : 'Last refreshed ${_formatDateTime(_lastCheckedAt)}',
          textAlign: TextAlign.center,
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final session = auth.resident;
    final rejected = session != null && _isClaimRejected(session);

    ref.listen(authProvider, (previous, next) {
      final current = next.resident;
      if (current == null) return;
      if (current.isVerified && !_didNavigateHome) {
        _evaluateSession(current);
      }
    });

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(rejected ? 'Action needed' : 'Waiting for approval'),
      ),
      child: SafeArea(
        child: auth.isLoading
            ? const Center(child: CupertinoActivityIndicator())
            : session == null
            ? const SizedBox.shrink()
            : rejected
            ? _buildRejectedView(session)
            : _buildPendingView(session),
      ),
    );
  }
}
