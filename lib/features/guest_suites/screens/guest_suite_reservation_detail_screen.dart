import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../core/debug/trace_ui_error.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/empty_state.dart';
import '../models/guest_suite.dart';
import '../services/guest_suite_service.dart';
import '../widgets/guest_suite_status.dart';

class GuestSuiteReservationDetailScreen extends ConsumerWidget {
  const GuestSuiteReservationDetailScreen({
    super.key,
    required this.reservationId,
  });

  final String reservationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reservations = ref.watch(guestSuiteReservationsProvider);

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        leading: CupertinoNavigationBarBackButton(
          onPressed: () => context.go(RoutePaths.home),
        ),
        middle: const Text('Reservation Detail'),
      ),
      child: SafeArea(
        child: reservations.when(
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (error, stackTrace) {
            log401UiTrace(
              'GuestSuiteReservationDetailScreen.reservations',
              error,
              stackTrace: stackTrace,
            );
            return const EmptyState(
              title: 'Unable to load reservation',
              message: 'Please try again shortly.',
              icon: CupertinoIcons.exclamationmark_triangle,
            );
          },
          data: (items) {
            GuestSuiteReservation? reservation;
            for (final item in items) {
              if (item.id == reservationId) {
                reservation = item;
                break;
              }
            }

            if (reservation == null) {
              return EmptyState(
                title: 'Reservation not found',
                message: 'This reservation may have been removed.',
                icon: CupertinoIcons.doc_text_search,
                actionLabel: 'Browse Guest Suites',
                onAction: () => context.go(RoutePaths.guestSuites),
              );
            }

            return _ReservationDetailBody(reservation: reservation);
          },
        ),
      ),
    );
  }
}

class _ReservationDetailBody extends ConsumerStatefulWidget {
  const _ReservationDetailBody({required this.reservation});

  final GuestSuiteReservation reservation;

  @override
  ConsumerState<_ReservationDetailBody> createState() =>
      _ReservationDetailBodyState();
}

class _ReservationDetailBodyState
    extends ConsumerState<_ReservationDetailBody> {
  bool _cancelling = false;

  bool get _canCancel {
    return widget.reservation.status ==
            GuestSuiteReservationStatus.pendingApproval ||
        widget.reservation.status == GuestSuiteReservationStatus.upcoming ||
        widget.reservation.status == GuestSuiteReservationStatus.confirmed;
  }

  Future<void> _cancel() async {
    setState(() => _cancelling = true);
    try {
      await ref
          .read(guestSuiteServiceProvider)
          .cancelReservation(widget.reservation.id);
      ref.invalidate(guestSuiteReservationsProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      log401UiTrace(
        'GuestSuiteReservationDetailScreen.cancelReservation',
        error,
      );
      await showCupertinoDialog<void>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: const Text('Cancellation failed'),
          content: const Text('Please try again.'),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reservation = widget.reservation;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Reservation #${reservation.reservationNumber}',
                      style: AppTypography.title.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  GuestSuiteStatusChip(status: reservation.status),
                ],
              ),
              const SizedBox(height: 16),
              _DetailRow(label: 'Suite', value: reservation.suiteName),
              _DetailRow(
                label: 'Check In',
                value: formatGuestSuiteDate(reservation.checkIn),
              ),
              _DetailRow(
                label: 'Check Out',
                value: formatGuestSuiteDate(reservation.checkOut),
              ),
              _DetailRow(
                label: 'Guest Count',
                value: reservation.guests > 0
                    ? '${reservation.guests}'
                    : 'Not provided',
              ),
              if (reservation.notes != null &&
                  reservation.notes!.trim().isNotEmpty)
                _DetailRow(label: 'Notes', value: reservation.notes!.trim()),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pricing Summary', style: AppTypography.title),
              const SizedBox(height: 12),
              _DetailRow(
                label: 'Nightly rate',
                value: formatGuestSuiteMoney(reservation.nightlyRate),
              ),
              _DetailRow(label: 'Nights', value: '${reservation.nights}'),
              _DetailRow(
                label: 'Subtotal',
                value: formatGuestSuiteMoney(reservation.subtotal),
              ),
              _DetailRow(
                label: 'Cleaning fee',
                value: formatGuestSuiteMoney(reservation.cleaningFee),
              ),
              _DetailRow(
                label: 'Security deposit',
                value: formatGuestSuiteMoney(reservation.depositAmount),
              ),
              if (reservation.taxAmount > 0)
                _DetailRow(
                  label: 'Tax',
                  value: formatGuestSuiteMoney(reservation.taxAmount),
                ),
              Container(height: 1, color: AppColors.border),
              _DetailRow(
                label: 'Total',
                value: formatGuestSuiteMoney(reservation.totalCost),
                strong: true,
              ),
            ],
          ),
        ),
        if (_canCancel) ...[
          const SizedBox(height: 20),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(vertical: 14),
            color: AppColors.danger.withValues(alpha: 0.12),
            onPressed: _cancelling ? null : () => _cancel(),
            child: _cancelling
                ? const CupertinoActivityIndicator()
                : Text(
                    'Cancel Reservation',
                    style: AppTypography.label.copyWith(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ],
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.strong = false,
  });

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: (strong ? AppTypography.title : AppTypography.bodySm)
                  .copyWith(
                    fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
