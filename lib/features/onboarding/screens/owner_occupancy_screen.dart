import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../widgets/app_button.dart';
import '../providers/onboarding_flow_provider.dart';
import '../utils/unit_claim_flow.dart';
import '../widgets/onboarding_option_card.dart';

/// Follow-up onboarding step for owners: whether they live in the unit.
class OwnerOccupancyScreen extends ConsumerStatefulWidget {
  const OwnerOccupancyScreen({super.key, required this.unitId});

  final String unitId;

  @override
  ConsumerState<OwnerOccupancyScreen> createState() =>
      _OwnerOccupancyScreenState();
}

class _OwnerOccupancyScreenState extends ConsumerState<OwnerOccupancyScreen> {
  bool? _ownerLivesInUnit;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ownerLivesInUnit = ref.read(ownerLivesInUnitProvider);
  }

  Future<void> _continue() async {
    final livesInUnit = _ownerLivesInUnit;
    if (livesInUnit == null || _submitting) return;

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      ref.read(ownerLivesInUnitProvider.notifier).state = livesInUnit;

      await submitUnitClaimOrResume(
        ref: ref,
        unitId: widget.unitId,
        requestedRole: 'owner',
        ownerLivesInUnit: livesInUnit,
      );

      if (!mounted) return;
      await pushVerificationDocuments(
        context: context,
        ref: ref,
        unitId: widget.unitId,
        verificationType: 'ownership',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = userFacingClaimErrorMessage(e);
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _select(bool livesInUnit) {
    setState(() => _ownerLivesInUnit = livesInUnit);
    ref.read(ownerLivesInUnitProvider.notifier).state = livesInUnit;
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Getting started'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  const Text(
                    'Do you currently live in this unit?',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'This helps us configure your resident access correctly.',
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  OnboardingOptionCard(
                    title: 'Yes, I live here',
                    description: 'I both own and live in this unit.',
                    icon: const Icon(
                      CupertinoIcons.house_fill,
                      size: 24,
                      color: AppColors.primary,
                    ),
                    selected: _ownerLivesInUnit == true,
                    onTap: () => _select(true),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OnboardingOptionCard(
                    title: 'No, I rent it to someone else',
                    description:
                        'I own this unit but someone else currently lives here.',
                    icon: const Icon(
                      CupertinoIcons.person_2_fill,
                      size: 24,
                      color: AppColors.primary,
                    ),
                    selected: _ownerLivesInUnit == false,
                    onTap: () => _select(false),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _error!,
                      style: const TextStyle(color: CupertinoColors.systemRed),
                    ),
                  ],
                ],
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
                label: 'Continue',
                isLoading: _submitting,
                onPressed: _ownerLivesInUnit == null ? null : _continue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
