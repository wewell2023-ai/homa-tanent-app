import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/status_chip.dart';
import '../services/visitor_parking_service.dart';

final visitorPassDetailProvider = FutureProvider.autoDispose
    .family<VisitorParkingPass, String>((ref, id) async {
  return ref.read(visitorParkingServiceProvider).getById(id);
});

class VisitorPassDetailScreen extends ConsumerStatefulWidget {
  const VisitorPassDetailScreen({
    super.key,
    required this.passId,
    this.initialQrToken,
  });

  final String passId;
  final String? initialQrToken;

  @override
  ConsumerState<VisitorPassDetailScreen> createState() =>
      _VisitorPassDetailScreenState();
}

class _VisitorPassDetailScreenState
    extends ConsumerState<VisitorPassDetailScreen> {
  Timer? _countdownTimer;
  String _countdown = '';

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdown(DateTime expiresAt) {
    _countdownTimer?.cancel();
    _updateCountdown(expiresAt);
    _countdownTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _updateCountdown(expiresAt);
    });
  }

  void _updateCountdown(DateTime expiresAt) {
    setState(() {
      _countdown = formatCountdown(expiresAt.difference(DateTime.now()));
    });
  }

  Future<void> _revoke() async {
    await ref.read(visitorParkingServiceProvider).revoke(widget.passId);
    ref.invalidate(visitorPassDetailProvider(widget.passId));
    ref.invalidate(myVisitorPassesProvider);
  }

  Future<void> _shareQr(String token) async {
    await Share.share('Visitor parking pass: $token');
  }

  @override
  Widget build(BuildContext context) {
    final passAsync = ref.watch(visitorPassDetailProvider(widget.passId));
    final qrToken = widget.initialQrToken;

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        leading: CupertinoNavigationBarBackButton(
          onPressed: () => context.go(RoutePaths.home),
        ),
        middle: const Text('Visitor pass'),
      ),
      child: SafeArea(
        child: passAsync.when(
          loading: () => const LoadingIndicator(message: 'Loading pass…'),
          error: (e, _) => ErrorState(message: e.toString()),
          data: (pass) {
            _startCountdown(pass.expiresAtLocal);
            final showQr = qrToken != null && pass.isActive;

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Row(
                  children: [
                    Text(
                      pass.licensePlate,
                      style: AppTypography.headline.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    StatusChip(status: visitorPassStatusLabel(pass.status)),
                  ],
                ),
                if (pass.visitorName != null &&
                    pass.visitorName!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    pass.visitorName!,
                    style: AppTypography.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _InfoRow(
                        label: 'Valid from',
                        value: formatPassDateTime(pass.startsAtLocal),
                      ),
                      _InfoRow(
                        label: 'Expires',
                        value: formatPassDateTime(pass.expiresAtLocal),
                      ),
                      _InfoRow(label: 'Time left', value: _countdown),
                      if (pass.slotNumber != null)
                        _InfoRow(label: 'Slot', value: pass.slotNumber!),
                      if (pass.unitNumber != null)
                        _InfoRow(label: 'Unit', value: pass.unitNumber!),
                    ],
                  ),
                ),
                if (showQr) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    child: Column(
                      children: [
                        Text(
                          'Show this QR at parking entry',
                          style: AppTypography.title.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: QrImageView(
                            data: qrToken,
                            size: 220,
                            backgroundColor: AppColors.surface,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          qrToken,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppButton(
                          label: 'Share pass',
                          variant: AppButtonVariant.secondary,
                          onPressed: () => _shareQr(qrToken),
                        ),
                      ],
                    ),
                  ),
                ],
                if (pass.isRevocable) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: 'Revoke pass',
                    variant: AppButtonVariant.secondary,
                    onPressed: () async {
                      await _revoke();
                      if (context.mounted) context.pop();
                    },
                  ),
                ],
              ],
            );
          },
        ),
      ),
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
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: AppTypography.bodySm.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
