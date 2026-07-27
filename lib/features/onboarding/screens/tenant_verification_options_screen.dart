import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../utils/unit_claim_flow.dart';
import '../widgets/onboarding_option_card.dart';
import 'unit_invitation_methods_screen.dart';

/// Renter path after relationship selection.
class TenantVerificationOptionsScreen extends ConsumerStatefulWidget {
  const TenantVerificationOptionsScreen({super.key, required this.unitId});

  final String unitId;

  @override
  ConsumerState<TenantVerificationOptionsScreen> createState() =>
      _TenantVerificationOptionsScreenState();
}

class _TenantVerificationOptionsScreenState
    extends ConsumerState<TenantVerificationOptionsScreen> {
  bool _submitting = false;
  String? _error;

  Future<void> _joinWithoutInvitation() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await submitTenantClaimAndOpenVerification(
        context: context,
        ref: ref,
        unitId: widget.unitId,
      );
      if (!mounted) return;
      setState(() => _submitting = false);
    } catch (e) {
      setState(() {
        _error = userFacingClaimErrorMessage(e);
        _submitting = false;
      });
    }
  }

  void _openInvitationMethods() {
    Navigator.of(context).push<void>(
      CupertinoPageRoute<void>(
        builder: (_) => TenantInvitationMethodsScreen(unitId: widget.unitId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Join your home'),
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
              title: 'Use an invitation',
              badge: 'Recommended',
              description:
                  'Scan a QR code or paste the invitation link your landlord sent.',
              icon: const Icon(
                CupertinoIcons.envelope_open,
                size: 24,
                color: AppColors.primary,
              ),
              onTap: _submitting ? () {} : _openInvitationMethods,
            ),
            const SizedBox(height: AppSpacing.sm),
            OnboardingOptionCard(
              title: 'I don\'t have an invitation',
              description:
                  'We\'ll verify your identity and your lease before your request is reviewed.',
              icon: const Icon(
                CupertinoIcons.doc_text_fill,
                size: 24,
                color: AppColors.primary,
              ),
              onTap: _submitting ? () {} : _joinWithoutInvitation,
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
