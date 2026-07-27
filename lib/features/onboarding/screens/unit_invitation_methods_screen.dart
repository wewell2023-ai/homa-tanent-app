import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';
import '../../units/utils/unit_invite_link_parser.dart';
import '../widgets/onboarding_option_card.dart';
import 'qr_scan_screen.dart';

/// Shared invitation intake for tenant and household onboarding paths.
class UnitInvitationMethodsScreen extends ConsumerStatefulWidget {
  const UnitInvitationMethodsScreen({
    super.key,
    required this.unitId,
    this.navTitle = 'Use an invitation',
    this.headline = 'How would you like to open your invitation?',
    this.qrDescription = 'Scan the QR code shared with you.',
    this.qrScannerHelperText =
        'Point your camera at the invitation QR code.',
  });

  final String unitId;
  final String navTitle;
  final String headline;
  final String qrDescription;
  final String qrScannerHelperText;

  @override
  ConsumerState<UnitInvitationMethodsScreen> createState() =>
      _UnitInvitationMethodsScreenState();
}

class _UnitInvitationMethodsScreenState
    extends ConsumerState<UnitInvitationMethodsScreen> {
  final _linkController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _linkController.dispose();
    super.dispose();
  }

  Future<void> _scanQrCode() async {
    FocusScope.of(context).unfocus();
    final raw = await Navigator.of(context).push<String>(
      CupertinoPageRoute(
        builder: (_) => QrScanScreen(
          helperText: widget.qrScannerHelperText,
          cameraUnavailableMessage:
              'Camera unavailable. Paste your invitation link instead.',
        ),
      ),
    );
    if (raw == null || raw.isEmpty || !mounted) return;
    _continueWithInviteInput(raw);
  }

  void _continueWithPastedLink() {
    FocusScope.of(context).unfocus();
    _continueWithInviteInput(_linkController.text);
  }

  void _continueWithInviteInput(String raw) {
    final token = parseUnitInviteTokenFromInput(raw);
    if (token == null) {
      setState(() {
        _error =
            'Could not read an invitation from that link. Check the URL and try again.';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    context.push(RoutePaths.joinUnitInvitePath(token)).whenComplete(() {
      if (mounted) {
        setState(() => _submitting = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.navTitle),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              widget.headline,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            OnboardingOptionCard(
              title: 'Scan QR code',
              description: widget.qrDescription,
              icon: const Icon(
                CupertinoIcons.qrcode_viewfinder,
                size: 24,
                color: AppColors.primary,
              ),
              onTap: _submitting ? () {} : _scanQrCode,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: _linkController,
              label: 'Invitation link',
              placeholder: 'https://…/join/unit/…',
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _continueWithPastedLink(),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Continue with link',
              isLoading: _submitting,
              onPressed: _submitting ? null : _continueWithPastedLink,
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'If you opened an invitation link from email or text, the app '
                'will continue directly to the invitation preview.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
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
    );
  }
}

/// Tenant-specific defaults for [UnitInvitationMethodsScreen].
class TenantInvitationMethodsScreen extends StatelessWidget {
  const TenantInvitationMethodsScreen({super.key, required this.unitId});

  final String unitId;

  @override
  Widget build(BuildContext context) {
    return UnitInvitationMethodsScreen(
      unitId: unitId,
      qrDescription: 'Scan the QR code your landlord shared with you.',
      qrScannerHelperText:
          'Point your camera at the invitation QR code from your landlord.',
    );
  }
}

/// Household-member defaults for [UnitInvitationMethodsScreen].
class HouseholdInvitationMethodsScreen extends StatelessWidget {
  const HouseholdInvitationMethodsScreen({super.key, required this.unitId});

  final String unitId;

  @override
  Widget build(BuildContext context) {
    return UnitInvitationMethodsScreen(
      unitId: unitId,
      qrDescription:
          'Scan the QR code someone in your home shared with you.',
      qrScannerHelperText:
          'Point your camera at the invitation QR code from your household.',
    );
  }
}
