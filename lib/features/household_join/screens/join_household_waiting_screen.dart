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
import '../models/household_join_request.dart';
import '../providers/household_join_providers.dart';
import '../services/household_join_service.dart';

class JoinHouseholdWaitingScreen extends ConsumerStatefulWidget {
  const JoinHouseholdWaitingScreen({super.key});

  @override
  ConsumerState<JoinHouseholdWaitingScreen> createState() =>
      _JoinHouseholdWaitingScreenState();
}

class _JoinHouseholdWaitingScreenState
    extends ConsumerState<JoinHouseholdWaitingScreen> {
  Timer? _pollTimer;
  HouseholdJoinRequest? _request;
  bool _loading = true;
  String? _error;
  bool _cancelling = false;
  bool _navigatingHome = false;

  @override
  void initState() {
    super.initState();
    _loadRequest();
    _pollTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted) return;
      _loadRequest(showSpinner: false);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _goHomeIfVerified() async {
    if (_navigatingHome || !mounted) return;

    final session = await ref.read(authProvider.notifier).refreshSession();
    if (!mounted || session == null) return;

    if (session.isVerified) {
      _navigatingHome = true;
      context.go(RoutePaths.home);
    }
  }

  Future<void> _loadRequest({bool showSpinner = true}) async {
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final request =
          await ref.read(householdJoinServiceProvider).fetchMyActive();
      if (!mounted) return;

      if (request?.isVerified == true) {
        await _goHomeIfVerified();
        return;
      }

      if (request == null) {
        final auth = ref.read(authProvider);
        if (auth.isVerified) {
          if (!_navigatingHome) {
            _navigatingHome = true;
            context.go(RoutePaths.home);
          }
          return;
        }

        await _goHomeIfVerified();
        if (!mounted || _navigatingHome) return;
      }

      setState(() {
        _request = request;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _cancel() async {
    final request = _request;
    if (request == null) return;

    setState(() => _cancelling = true);
    try {
      await ref.read(householdJoinServiceProvider).cancel(request.id);
      ref.invalidate(myHouseholdJoinRequestProvider);
      if (!mounted) return;
      context.go(RoutePaths.selectUnit);
    } catch (e) {
      setState(() {
        _error = e.toString();
        _cancelling = false;
      });
    }
  }

  ({String title, String summary, String whoActs, String whatNext, int step})
  _waitingCopy(HouseholdJoinRequest request) {
    if (request.isWaitingForInviteAccept) {
      return (
        title: 'Almost done',
        summary: 'Your request was approved.',
        whoActs: 'You',
        whatNext: 'Refresh status to continue to your home.',
        step: 2,
      );
    }
    if (request.requestedRole == 'tenant_member') {
      return (
        title: 'Waiting for approval',
        summary: 'Your request has been sent. We\'ll notify you when it\'s approved.',
        whoActs: 'The property owner',
        whatNext: 'You will get access as soon as they approve your request.',
        step: 1,
      );
    }
    return (
      title: 'Waiting for approval',
      summary: 'Your request has been sent. We\'ll notify you when it\'s approved.',
      whoActs: 'The person who manages your home',
      whatNext: 'You will get access as soon as they approve your request.',
      step: 1,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthSession>(authProvider, (previous, next) {
      if (next.isVerified && mounted && !_navigatingHome) {
        _navigatingHome = true;
        context.go(RoutePaths.home);
      }
    });

    final request = _request;

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Waiting for approval'),
      ),
      child: SafeArea(
        child: _loading
            ? const Center(child: CupertinoActivityIndicator())
            : request == null
            ? Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    const Text('Checking your approval status…'),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: 'Refresh status',
                      onPressed: () => _loadRequest(),
                    ),
                  ],
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  const SignedInAccountBar(),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    child: Builder(
                      builder: (context) {
                        final copy = _waitingCopy(request);
                        return UxWaitingProgress(
                          title: copy.title,
                          summary: copy.summary,
                          whoActs: copy.whoActs,
                          whatNext: copy.whatNext,
                          currentStepIndex: copy.step,
                          steps: const [
                            'Request sent',
                            'Waiting for approval',
                            'Join your home',
                          ],
                          statusLabel: request.isWaitingForInviteAccept
                              ? 'Ready for you'
                              : 'In progress',
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Your home', style: AppTypography.title),
                        const SizedBox(height: AppSpacing.md),
                        _infoRow('Building', request.buildingName ?? '—'),
                        _infoRow('Unit', request.unitNumber ?? '—'),
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _error!,
                      style: const TextStyle(color: CupertinoColors.systemRed),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: _cancelling ? 'Cancelling…' : 'Cancel request',
                    variant: AppButtonVariant.secondary,
                    isLoading: _cancelling,
                    onPressed: _cancelling || request.isVerified
                        ? null
                        : _cancel,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: 'Refresh status',
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _loadRequest(),
                  ),
                ],
              ),
      ),
    );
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
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTypography.bodySm.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
