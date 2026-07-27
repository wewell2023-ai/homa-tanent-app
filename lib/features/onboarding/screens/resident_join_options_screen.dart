import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../routes/route_paths.dart';
import '../../auth/providers/auth_provider.dart';
import '../../household_join/services/household_join_service.dart';
import '../widgets/onboarding_option_card.dart';
import 'unit_invitation_methods_screen.dart';

/// Lives-with-someone path after relationship selection.
class ResidentJoinOptionsScreen extends ConsumerStatefulWidget {
  const ResidentJoinOptionsScreen({super.key, required this.unitId});

  final String unitId;

  @override
  ConsumerState<ResidentJoinOptionsScreen> createState() =>
      _ResidentJoinOptionsScreenState();
}

class _ResidentJoinOptionsScreenState
    extends ConsumerState<ResidentJoinOptionsScreen> {
  bool _submitting = false;
  String? _error;

  Future<void> _requestAccess() async {
    final buildingId =
        ref.read(authProvider).resident?.residentBuildings.firstOrNull?.id;
    if (buildingId == null) {
      setState(() => _error = 'Join a building first.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ref.read(householdJoinServiceProvider).submit(
            buildingId: buildingId,
            unitId: widget.unitId,
            requestedRole: 'resident',
          );
      if (!mounted) return;
      context.go(RoutePaths.joinHouseholdWaiting);
    } catch (e) {
      setState(() {
        _error = e.toString();
        _submitting = false;
      });
    }
  }

  void _openInvitationMethods() {
    Navigator.of(context).push<void>(
      CupertinoPageRoute<void>(
        builder: (_) => HouseholdInvitationMethodsScreen(unitId: widget.unitId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Join my household'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _submitting ? null : () => context.pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const Text(
              'How would you like to join?',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            OnboardingOptionCard(
              title: 'I have an invitation',
              badge: 'Recommended',
              description:
                  'Scan a QR code or paste the invitation link someone shared.',
              icon: const Icon(
                CupertinoIcons.envelope_open,
                size: 24,
                color: AppColors.primary,
              ),
              onTap: _submitting ? () {} : _openInvitationMethods,
            ),
            const SizedBox(height: AppSpacing.sm),
            OnboardingOptionCard(
              title: 'I don\'t have one',
              description:
                  'We\'ll ask the person who manages your home for approval.',
              icon: const Icon(
                CupertinoIcons.person_crop_circle_badge_checkmark,
                size: 24,
                color: AppColors.primary,
              ),
              onTap: _submitting ? () {} : _requestAccess,
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                _error!,
                style: const TextStyle(color: CupertinoColors.systemRed),
              ),
            ],
            if (_submitting) ...[
              const SizedBox(height: AppSpacing.lg),
              const Center(child: CupertinoActivityIndicator()),
            ],
          ],
        ),
      ),
    );
  }
}
