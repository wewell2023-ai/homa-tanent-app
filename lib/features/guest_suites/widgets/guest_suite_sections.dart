import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../core/debug/trace_ui_error.dart';
import '../../../routes/route_paths.dart';
import '../models/guest_suite.dart';
import '../services/guest_suite_service.dart';
import 'guest_suite_status.dart';

class GuestSuiteHomeCard extends ConsumerWidget {
  const GuestSuiteHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reservations = ref.watch(guestSuiteReservationsProvider);

    return reservations.when(
      loading: () => const SizedBox.shrink(),
      error: (error, stackTrace) {
        log401UiTrace(
          'GuestSuiteHomeCard.reservations',
          error,
          stackTrace: stackTrace,
        );
        return const SizedBox.shrink();
      },
      data: (items) {
        final reservation = primaryGuestSuiteReservation(items);
        if (reservation == null) return const SizedBox.shrink();
        return GuestSuitePremiumCard(
          reservation: reservation,
          onTap: () => context.push(
            RoutePaths.guestSuiteReservationDetailPath(reservation.id),
          ),
        );
      },
    );
  }
}

class GuestSuiteUnitSection extends ConsumerWidget {
  const GuestSuiteUnitSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reservations = ref.watch(guestSuiteReservationsProvider);

    return reservations.when(
      loading: () => const SizedBox.shrink(),
      error: (error, stackTrace) {
        log401UiTrace(
          'GuestSuiteUnitSection.reservations',
          error,
          stackTrace: stackTrace,
        );
        return const SizedBox.shrink();
      },
      data: (items) {
        final current = currentGuestSuiteReservation(items);
        final upcoming = upcomingGuestSuiteReservation(items);
        final history = guestSuiteReservationHistory(items);

        if (current == null && upcoming == null && history.isEmpty) {
          return _GuestSuiteEmptyState(
            onBrowse: () => context.push(RoutePaths.guestSuites),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Guest Suite',
              style: AppTypography.title.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            if (current != null) ...[
              Text('Current Reservation', style: AppTypography.label),
              const SizedBox(height: 10),
              _CompactReservationTile(
                reservation: current,
                onTap: () => context.push(
                  RoutePaths.guestSuiteReservationDetailPath(current.id),
                ),
              ),
              const SizedBox(height: 18),
            ],
            if (upcoming != null &&
                (current == null || upcoming.id != current.id)) ...[
              Text('Upcoming Reservation', style: AppTypography.label),
              const SizedBox(height: 10),
              _CompactReservationTile(
                reservation: upcoming,
                onTap: () => context.push(
                  RoutePaths.guestSuiteReservationDetailPath(upcoming.id),
                ),
              ),
              const SizedBox(height: 18),
            ],
            Text('Reservation History', style: AppTypography.label),
            const SizedBox(height: 10),
            if (history.isEmpty)
              Text(
                'No previous bookings yet.',
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.textSecondary,
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    for (final reservation in history) ...[
                      _CompactReservationTile(
                        reservation: reservation,
                        onTap: () => context.push(
                          RoutePaths.guestSuiteReservationDetailPath(
                            reservation.id,
                          ),
                        ),
                      ),
                      if (reservation != history.last)
                        Container(height: 1, color: AppColors.border),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CompactReservationTile extends StatelessWidget {
  const _CompactReservationTile({
    required this.reservation,
    required this.onTap,
  });

  final GuestSuiteReservation reservation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(reservation.suiteName, style: AppTypography.label),
                  const SizedBox(height: 4),
                  Text(
                    '${formatGuestSuiteDate(reservation.checkIn)} - ${formatGuestSuiteDate(reservation.checkOut)}',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            GuestSuiteStatusChip(status: reservation.status),
          ],
        ),
      ),
    );
  }
}

class _GuestSuiteEmptyState extends StatelessWidget {
  const _GuestSuiteEmptyState({required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              CupertinoIcons.bed_double_fill,
              color: AppColors.primary,
              size: 30,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Reserve a suite for visiting family and guests.',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          CupertinoButton.filled(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            onPressed: onBrowse,
            child: const Text('Browse Guest Suites'),
          ),
        ],
      ),
    );
  }
}
