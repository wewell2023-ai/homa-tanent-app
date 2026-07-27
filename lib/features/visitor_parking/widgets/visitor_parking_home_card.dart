import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../services/visitor_parking_service.dart';

class VisitorParkingHomeCard extends ConsumerWidget {
  const VisitorParkingHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passesAsync = ref.watch(myVisitorPassesProvider);

    return passesAsync.maybeWhen(
      data: (passes) {
        final pass = primaryVisitorPass(passes);
        if (pass == null) return const SizedBox.shrink();
        return _VisitorParkingPremiumCard(
          pass: pass,
          onTap: () => context.push(RoutePaths.visitorPassDetailPath(pass.id)),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _VisitorParkingPremiumCard extends StatelessWidget {
  const _VisitorParkingPremiumCard({
    required this.pass,
    required this.onTap,
  });

  final VisitorParkingPass pass;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final remaining = pass.expiresAtLocal.difference(DateTime.now());
    final statusLabel = visitorPassHomeStatusLabel(pass);
    final statusColor = _statusColor(pass.status);
    final statusBackground = statusColor.withValues(alpha: 0.14);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF173B2D),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFF2B5A46)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 24,
              offset: Offset(0, 10),
              spreadRadius: -4,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: CupertinoColors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: const Icon(
                    CupertinoIcons.car_fill,
                    color: CupertinoColors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Visitor parking',
                        style: AppTypography.caption.copyWith(
                          color: CupertinoColors.white.withValues(
                            alpha: 0.72,
                          ),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        pass.licensePlate,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title.copyWith(
                          color: CupertinoColors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                ),
                _VisitorPassStatusPill(
                  label: statusLabel,
                  color: statusColor,
                  background: statusBackground,
                ),
              ],
            ),
            if (pass.visitorName != null && pass.visitorName!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                pass.visitorName!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body.copyWith(
                  color: CupertinoColors.white.withValues(alpha: 0.92),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _InfoBlock(
                    label: 'Valid from',
                    value: formatPassDate(pass.startsAtLocal),
                  ),
                ),
                Expanded(
                  child: _InfoBlock(
                    label: 'Expires',
                    value: formatPassDate(pass.expiresAtLocal),
                  ),
                ),
                Expanded(
                  child: _InfoBlock(
                    label: 'Time left',
                    value: formatCountdown(remaining),
                  ),
                ),
              ],
            ),
            if (pass.slotNumber != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  _MiniBadge(
                    icon: CupertinoIcons.map_pin_ellipse,
                    label: 'Slot ${pass.slotNumber}',
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    color: CupertinoColors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    onPressed: onTap,
                    child: const Text(
                      'View reservation',
                      style: TextStyle(
                        color: CupertinoColors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _VisitorPassStatusPill extends StatelessWidget {
  const _VisitorPassStatusPill({
    required this.label,
    required this.color,
    required this.background,
  });

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(
            color: CupertinoColors.white.withValues(alpha: 0.72),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.body.copyWith(
            color: CupertinoColors.white,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: CupertinoColors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: CupertinoColors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: CupertinoColors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

Color _statusColor(String status) {
  return switch (status.toLowerCase()) {
    'active' => CupertinoColors.systemGreen,
    'scheduled' => CupertinoColors.activeBlue,
    'expired' => CupertinoColors.systemGrey,
    'revoked' => CupertinoColors.systemRed,
    _ => CupertinoColors.systemOrange,
  };
}
