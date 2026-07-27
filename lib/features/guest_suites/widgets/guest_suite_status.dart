import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';
import '../models/guest_suite.dart';

class GuestSuiteStatusChip extends StatelessWidget {
  const GuestSuiteStatusChip({
    super.key,
    required this.status,
    this.lightText = false,
  });

  final GuestSuiteReservationStatus status;
  final bool lightText;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      GuestSuiteReservationStatus.pendingApproval =>
        CupertinoColors.systemOrange,
      GuestSuiteReservationStatus.upcoming ||
      GuestSuiteReservationStatus.confirmed =>
        CupertinoColors.activeBlue,
      GuestSuiteReservationStatus.checkedIn => CupertinoColors.systemGreen,
      GuestSuiteReservationStatus.completed => CupertinoColors.systemGrey,
      GuestSuiteReservationStatus.rejected => CupertinoColors.systemRed,
      GuestSuiteReservationStatus.cancelled => CupertinoColors.systemGrey2,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: lightText
            ? color.withValues(alpha: 0.18)
            : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: AppTypography.caption.copyWith(
          color: lightText ? CupertinoColors.white : color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class GuestSuiteDateBlock extends StatelessWidget {
  const GuestSuiteDateBlock({
    super.key,
    required this.label,
    required this.value,
    this.lightText = false,
  });

  final String label;
  final String value;
  final bool lightText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(
            color: lightText
                ? CupertinoColors.white.withValues(alpha: 0.72)
                : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTypography.body.copyWith(
            color: lightText ? CupertinoColors.white : AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class GuestSuitePremiumCard extends StatelessWidget {
  const GuestSuitePremiumCard({
    super.key,
    required this.reservation,
    required this.onTap,
    this.actionLabel = 'View Reservation',
  });

  final GuestSuiteReservation reservation;
  final VoidCallback onTap;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            colors: [Color(0xFF14213D), Color(0xFF2E6BFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: const [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Guest Suite',
              style: AppTypography.caption.copyWith(
                color: CupertinoColors.white.withValues(alpha: 0.72),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  CupertinoIcons.bed_double_fill,
                  color: CupertinoColors.white,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    reservation.suiteName,
                    style: AppTypography.title.copyWith(
                      color: CupertinoColors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                GuestSuiteStatusChip(status: reservation.status, lightText: true),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: GuestSuiteDateBlock(
                    label: 'Check In',
                    value: formatGuestSuiteDate(reservation.checkIn),
                    lightText: true,
                  ),
                ),
                Expanded(
                  child: GuestSuiteDateBlock(
                    label: 'Check Out',
                    value: formatGuestSuiteDate(reservation.checkOut),
                    lightText: true,
                  ),
                ),
                Expanded(
                  child: GuestSuiteDateBlock(
                    label: 'Days Remaining',
                    value: '${reservation.daysRemaining}',
                    lightText: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                color: CupertinoColors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
                onPressed: onTap,
                child: Text(
                  actionLabel,
                  style: const TextStyle(
                    color: CupertinoColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GuestSuiteHomeReservationCard extends StatelessWidget {
  const GuestSuiteHomeReservationCard({
    super.key,
    required this.reservation,
    required this.onTap,
    this.actionLabel = 'View reservation',
  });

  final GuestSuiteReservation reservation;
  final VoidCallback onTap;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF14213D),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFF274A86)),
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
                    CupertinoIcons.bed_double_fill,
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
                        'Guest suite reservation',
                        style: AppTypography.caption.copyWith(
                          color: CupertinoColors.white.withValues(alpha: 0.72),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        reservation.suiteName,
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
                GuestSuiteStatusChip(
                  status: reservation.status,
                  lightText: true,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${formatGuestSuiteDate(reservation.checkIn)} - ${formatGuestSuiteDate(reservation.checkOut)}',
              style: AppTypography.body.copyWith(
                color: CupertinoColors.white.withValues(alpha: 0.88),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: GuestSuiteDateBlock(
                    label: 'Check in',
                    value: formatGuestSuiteDate(reservation.checkIn),
                    lightText: true,
                  ),
                ),
                Expanded(
                  child: GuestSuiteDateBlock(
                    label: 'Check out',
                    value: formatGuestSuiteDate(reservation.checkOut),
                    lightText: true,
                  ),
                ),
                Expanded(
                  child: GuestSuiteDateBlock(
                    label: 'Days left',
                    value: '${reservation.daysRemaining}',
                    lightText: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerLeft,
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                color: CupertinoColors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
                onPressed: onTap,
                child: Text(
                  actionLabel,
                  style: const TextStyle(
                    color: CupertinoColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
