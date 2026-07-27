import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme.dart';
import '../../../widgets/app_button.dart';
import '../services/household_service.dart';

class HouseholdInviteShareCard extends StatefulWidget {
  const HouseholdInviteShareCard({
    super.key,
    required this.inviteUrl,
    this.title = 'Ready to share',
    this.subtitle = 'Send this to the person you\'re inviting.',
  });

  final String inviteUrl;
  final String title;
  final String subtitle;

  @override
  State<HouseholdInviteShareCard> createState() =>
      _HouseholdInviteShareCardState();
}

class _HouseholdInviteShareCardState extends State<HouseholdInviteShareCard> {
  bool _showQr = false;
  bool _copied = false;

  Future<void> _shareInvitation() async {
    await Share.share(
      'Join our home: ${widget.inviteUrl}',
      subject: 'You\'re invited',
    );
  }

  Future<void> _copyLink() async {
    await Clipboard.setData(ClipboardData(text: widget.inviteUrl));
    setState(() => _copied = true);
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            widget.subtitle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          if (_showQr) ...[
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: CupertinoColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: QrImageView(
                  data: widget.inviteUrl,
                  size: 220,
                  backgroundColor: CupertinoColors.white,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Share',
            onPressed: widget.inviteUrl.isEmpty ? null : _shareInvitation,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: _showQr ? 'Hide QR code' : 'QR code',
            variant: AppButtonVariant.secondary,
            onPressed: widget.inviteUrl.isEmpty
                ? null
                : () => setState(() => _showQr = !_showQr),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: _copied ? 'Copied!' : 'Copy link',
            variant: AppButtonVariant.secondary,
            onPressed: widget.inviteUrl.isEmpty ? null : _copyLink,
          ),
        ],
      ),
    );
  }
}

class HouseholdInviteShareCardFromInvite extends StatelessWidget {
  const HouseholdInviteShareCardFromInvite({
    super.key,
    required this.invite,
    this.title = 'Ready to share',
  });

  final UnitInvite invite;
  final String title;

  @override
  Widget build(BuildContext context) {
    final shareValue = invite.inviteUrl ?? invite.plainToken ?? '';
    return HouseholdInviteShareCard(
      inviteUrl: shareValue,
      title: title,
    );
  }
}
