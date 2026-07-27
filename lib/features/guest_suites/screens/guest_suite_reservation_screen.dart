import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../core/debug/trace_ui_error.dart';
import '../../../routes/route_paths.dart';
import '../models/guest_suite.dart';
import '../services/guest_suite_service.dart';
import '../widgets/building_rules_section.dart';

class GuestSuiteReservationScreen extends ConsumerStatefulWidget {
  const GuestSuiteReservationScreen({super.key, required this.suiteId});

  final String suiteId;

  @override
  ConsumerState<GuestSuiteReservationScreen> createState() =>
      _GuestSuiteReservationScreenState();
}

class _GuestSuiteReservationScreenState
    extends ConsumerState<GuestSuiteReservationScreen> {
  int _step = 0;
  DateTime _checkIn = DateTime.now().add(const Duration(days: 7));
  DateTime _checkOut = DateTime.now().add(const Duration(days: 9));
  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month);
  _RangeSelectionPhase _rangeSelectionPhase = _RangeSelectionPhase.selectCheckIn;
  bool _checkoutConfirmed = false;
  int _guests = 2;
  bool _submitting = false;
  final _notes = TextEditingController();

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  int get _nights => _checkOut.difference(_checkIn).inDays.clamp(1, 365);

  void _setCalendarMonth(DateTime month) {
    setState(() {
      _calendarMonth = DateTime(month.year, month.month);
    });
  }

  void _selectCalendarDate(
    DateTime date,
    GuestSuitePolicy policy,
    Set<String> reservedDates,
  ) {
    final selected = DateTime(date.year, date.month, date.day);
    final today = DateTime.now();
    final minDate = DateTime(today.year, today.month, today.day);
    final maxDate = minDate.add(Duration(days: policy.advanceBookingDays));
    if (selected.isBefore(minDate) || selected.isAfter(maxDate)) return;
    if (reservedDates.contains(_dateKey(selected))) return;

    final currentCheckIn =
        DateTime(_checkIn.year, _checkIn.month, _checkIn.day);
    switch (_rangeSelectionPhase) {
      case _RangeSelectionPhase.selectCheckIn:
        setState(() {
          _checkIn = selected;
          _checkOut = selected;
          _checkoutConfirmed = false;
          _rangeSelectionPhase = _RangeSelectionPhase.selectCheckOut;
        });
        return;
      case _RangeSelectionPhase.selectCheckOut:
        if (selected.isBefore(currentCheckIn) || selected == currentCheckIn) {
          setState(() {
            _checkIn = selected;
            _checkOut = selected;
            _checkoutConfirmed = false;
          });
          return;
        }

        final nextCheckOut = _findValidCheckOut(
          start: currentCheckIn,
          policy: policy,
          reservedDates: reservedDates,
          preferredCheckOut: selected,
        );
        if (!nextCheckOut.isAfter(currentCheckIn)) return;
        setState(() {
          _checkOut = nextCheckOut;
          _checkoutConfirmed = true;
          _rangeSelectionPhase = _RangeSelectionPhase.completed;
        });
        return;
      case _RangeSelectionPhase.completed:
        setState(() {
          _checkIn = selected;
          _checkOut = selected;
          _checkoutConfirmed = false;
          _rangeSelectionPhase = _RangeSelectionPhase.selectCheckOut;
        });
        return;
    }
  }

  DateTime _findValidCheckOut({
    required DateTime start,
    required GuestSuitePolicy policy,
    required Set<String> reservedDates,
    DateTime? preferredCheckOut,
  }) {
    final minStay = policy.minimumNights.clamp(1, policy.maximumNights);
    final maxStay = policy.maximumNights.clamp(minStay, 365);
    final minimumCheckout = start.add(Duration(days: minStay));
    final maximumCheckout = start.add(Duration(days: maxStay));
    var candidate = preferredCheckOut ?? minimumCheckout;
    if (candidate.isBefore(minimumCheckout)) candidate = minimumCheckout;
    if (candidate.isAfter(maximumCheckout)) candidate = maximumCheckout;

    while (candidate.isAfter(minimumCheckout) || candidate == minimumCheckout) {
      if (_rangeIsAvailable(start, candidate, reservedDates)) {
        return candidate;
      }
      candidate = candidate.subtract(const Duration(days: 1));
    }
    return minimumCheckout;
  }

  bool _rangeIsAvailable(
    DateTime start,
    DateTime end,
    Set<String> reservedDates,
  ) {
    final startDay = DateTime(start.year, start.month, start.day);
    final endDay = DateTime(end.year, end.month, end.day);
    if (!endDay.isAfter(startDay)) return false;

    var cursor = startDay.add(const Duration(days: 1));
    while (!cursor.isAfter(endDay)) {
      if (reservedDates.contains(_dateKey(cursor))) return false;
      cursor = cursor.add(const Duration(days: 1));
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final suiteAsync = ref.watch(guestSuiteProvider(widget.suiteId));
    final policyAsync = ref.watch(guestSuitePolicyProvider);
    final calendarAsync = ref.watch(
      guestSuiteCalendarProvider(
        GuestSuiteCalendarRequest(
          suiteId: widget.suiteId,
          month: _monthKey(_calendarMonth),
        ),
      ),
    );
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text('Reserve Suite (${_step + 1}/4)'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _step == 0
              ? () => Navigator.of(context).maybePop()
              : () => setState(() => _step -= 1),
          child: Icon(
            _step == 0 ? CupertinoIcons.back : CupertinoIcons.chevron_back,
          ),
        ),
      ),
      child: SafeArea(
        child: suiteAsync.when(
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (error, stackTrace) {
            log401UiTrace(
              'GuestSuiteReservationScreen.suite',
              error,
              stackTrace: stackTrace,
            );
            return Center(
              child: Text(
                'Unable to load suite.',
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            );
          },
          data: (suite) => policyAsync.when(
            loading: () => const Center(child: CupertinoActivityIndicator()),
            error: (error, stackTrace) {
              log401UiTrace(
                'GuestSuiteReservationScreen.policy',
                error,
                stackTrace: stackTrace,
              );
              return Center(
                child: Text(
                  'Unable to load booking rules.',
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              );
            },
            data: (policy) => ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Text(suite.name, style: AppTypography.headline),
                const SizedBox(height: 8),
                _StepIndicator(currentStep: _step),
                const SizedBox(height: 24),
                switch (_step) {
                  0 => _DatesStep(
                    suiteName: suite.name,
                    policy: policy,
                    visibleMonth: _calendarMonth,
                    calendarAsync: calendarAsync,
                    checkIn: _checkIn,
                    checkOut: _checkOut,
                    checkoutConfirmed: _checkoutConfirmed,
                    onMonthChanged: _setCalendarMonth,
                    onDateSelected: (date, reservedDates) =>
                        _selectCalendarDate(date, policy, reservedDates),
                  ),
                  1 => _GuestStep(
                    guests: _guests,
                    capacity: suite.capacity,
                    notesController: _notes,
                    onGuestsChanged: (value) => setState(() => _guests = value),
                  ),
                  2 => _SummaryStep(
                    nights: _nights,
                    nightlyRate: suite.nightlyRate,
                    cleaningFee: suite.cleaningFee,
                    securityDeposit: suite.securityDeposit,
                  ),
                  _ => const BuildingRulesSection(),
                },
                const SizedBox(height: 24),
                CupertinoButton.filled(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  onPressed: _submitting || (_step == 0 && !_checkoutConfirmed)
                      ? null
                      : () => _handlePrimaryAction(suite),
                  child: _submitting
                      ? const CupertinoActivityIndicator(
                          color: CupertinoColors.white,
                        )
                      : Text(_primaryLabel()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _primaryLabel() {
    return switch (_step) {
      0 || 1 || 2 => 'Continue',
      _ => 'Submit Reservation Request',
    };
  }

  Future<void> _handlePrimaryAction(GuestSuite suite) async {
    if (_step < 3) {
      setState(() => _step += 1);
      return;
    }

    setState(() => _submitting = true);
    try {
      final reservation = await ref
          .read(guestSuiteServiceProvider)
          .createReservation(
            suiteId: suite.id,
            checkIn: _checkIn,
            checkOut: _checkOut,
            notes: guestSuiteNotesWithGuests(_guests, _notes.text),
          );
      ref.invalidate(guestSuiteReservationsProvider);
      if (!mounted) return;
      context.go(RoutePaths.guestSuiteReservationDetailPath(reservation.id));
    } catch (error) {
      if (!mounted) return;
      log401UiTrace('GuestSuiteReservationScreen.createReservation', error);
      await showCupertinoDialog<void>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: const Text('Reservation failed'),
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
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.currentStep});

  final int currentStep;

  @override
  Widget build(BuildContext context) {
    const labels = ['Dates', 'Guests', 'Summary', 'Submit'];
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= currentStep
                        ? AppColors.primary
                        : AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  labels[i],
                  style: AppTypography.caption.copyWith(
                    color: i <= currentStep
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (i != labels.length - 1) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _DatesStep extends StatelessWidget {
  const _DatesStep({
    required this.suiteName,
    required this.policy,
    required this.visibleMonth,
    required this.calendarAsync,
    required this.checkIn,
    required this.checkOut,
    required this.checkoutConfirmed,
    required this.onMonthChanged,
    required this.onDateSelected,
  });

  final String suiteName;
  final GuestSuitePolicy policy;
  final DateTime visibleMonth;
  final AsyncValue<GuestSuiteCalendarMonth> calendarAsync;
  final DateTime checkIn;
  final DateTime checkOut;
  final bool checkoutConfirmed;
  final ValueChanged<DateTime> onMonthChanged;
  final void Function(DateTime date, Set<String> reservedDates) onDateSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DateInfoPillRow(
          checkIn: checkIn,
          checkOut: checkOut,
          checkoutConfirmed: checkoutConfirmed,
          maximumNights: policy.maximumNights,
          advanceBookingDays: policy.advanceBookingDays,
        ),
        const SizedBox(height: 14),
        calendarAsync.when(
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (error, stackTrace) {
            log401UiTrace(
              'GuestSuiteReservationScreen.calendar',
              error,
              stackTrace: stackTrace,
            );
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'Unable to load date availability.',
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            );
          },
          data: (calendar) => _ReservationCalendar(
            visibleMonth: visibleMonth,
            policy: policy,
            calendar: calendar,
            checkIn: checkIn,
            checkOut: checkOut,
            checkoutConfirmed: checkoutConfirmed,
            onMonthChanged: onMonthChanged,
            onDateSelected: (date) =>
                onDateSelected(date, calendar.reservedDates),
          ),
        ),
      ],
    );
  }
}

class _GuestStep extends StatelessWidget {
  const _GuestStep({
    required this.guests,
    required this.capacity,
    required this.notesController,
    required this.onGuestsChanged,
  });

  final int guests;
  final int capacity;
  final TextEditingController notesController;
  final ValueChanged<int> onGuestsChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Guest information', style: AppTypography.title),
        const SizedBox(height: 12),
        _FieldShell(
          label: 'Number of guests',
          value: '$guests guest${guests == 1 ? '' : 's'}',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: guests > 1
                    ? () => onGuestsChanged(guests - 1)
                    : null,
                child: const Icon(CupertinoIcons.minus_circle),
              ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: guests < capacity
                    ? () => onGuestsChanged(guests + 1)
                    : null,
                child: const Icon(CupertinoIcons.plus_circle),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        CupertinoTextField(
          controller: notesController,
          minLines: 4,
          maxLines: 6,
          placeholder: 'Notes for the building team',
          padding: const EdgeInsets.all(12),
        ),
      ],
    );
  }
}

class _SummaryStep extends StatelessWidget {
  const _SummaryStep({
    required this.nights,
    required this.nightlyRate,
    required this.cleaningFee,
    required this.securityDeposit,
  });

  final int nights;
  final int nightlyRate;
  final int cleaningFee;
  final int securityDeposit;

  @override
  Widget build(BuildContext context) {
    final subtotal = nights * nightlyRate;
    final total = subtotal + cleaningFee + securityDeposit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Cost summary', style: AppTypography.title),
        const SizedBox(height: 12),
        _SummaryCard(
          nights: nights,
          nightlyRate: nightlyRate,
          cleaningFee: cleaningFee,
          securityDeposit: securityDeposit,
          total: total,
        ),
      ],
    );
  }
}

class _DateInfoPillRow extends StatelessWidget {
  const _DateInfoPillRow({
    required this.checkIn,
    required this.checkOut,
    required this.checkoutConfirmed,
    required this.maximumNights,
    required this.advanceBookingDays,
  });

  final DateTime checkIn;
  final DateTime checkOut;
  final bool checkoutConfirmed;
  final int maximumNights;
  final int advanceBookingDays;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _DateInfoPill(
            icon: CupertinoIcons.calendar,
            label: 'Check-in',
            value: _shortDate(checkIn),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _DateInfoPill(
            icon: CupertinoIcons.clock,
            label: 'Check-out',
            value: checkoutConfirmed ? _shortDate(checkOut) : 'Select date',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _DateInfoPill(
            icon: CupertinoIcons.clock,
            label: 'Max stay',
            value: '$maximumNights nights',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _DateInfoPill(
            icon: CupertinoIcons.calendar_today,
            label: 'Book ahead',
            value: '$advanceBookingDays days',
          ),
        ),
      ],
    );
  }
}

class _DateInfoPill extends StatelessWidget {
  const _DateInfoPill({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 15,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 10.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReservationCalendar extends StatelessWidget {
  const _ReservationCalendar({
    required this.visibleMonth,
    required this.policy,
    required this.calendar,
    required this.checkIn,
    required this.checkOut,
    required this.checkoutConfirmed,
    required this.onMonthChanged,
    required this.onDateSelected,
  });

  final DateTime visibleMonth;
  final GuestSuitePolicy policy;
  final GuestSuiteCalendarMonth calendar;
  final DateTime checkIn;
  final DateTime checkOut;
  final bool checkoutConfirmed;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDateSelected;

  static const _weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  @override
  Widget build(BuildContext context) {
    final monthStart = DateTime(visibleMonth.year, visibleMonth.month, 1);
    final daysInMonth = DateTime(monthStart.year, monthStart.month + 1, 0).day;
    final leadingEmpty = monthStart.weekday % 7;
    final today = DateTime.now();
    final startLimit = DateTime(today.year, today.month, today.day);
    final endLimit = startLimit.add(Duration(days: policy.advanceBookingDays));
    final currentMonth = DateTime(startLimit.year, startLimit.month, 1);
    final maxVisibleMonth = DateTime(endLimit.year, endLimit.month, 1);
    final canGoBack = monthStart.isAfter(currentMonth);
    final nextMonthStart = DateTime(visibleMonth.year, visibleMonth.month + 1, 1);
    final canGoForward = !nextMonthStart.isAfter(maxVisibleMonth);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: canGoBack
                    ? () => onMonthChanged(
                        DateTime(visibleMonth.year, visibleMonth.month - 1),
                      )
                    : null,
                child: const Icon(CupertinoIcons.chevron_left),
              ),
              Expanded(
                child: Text(
                  _monthLabel(visibleMonth),
                  textAlign: TextAlign.center,
                  style: AppTypography.title.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: canGoForward
                    ? () => onMonthChanged(
                        DateTime(visibleMonth.year, visibleMonth.month + 1),
                      )
                    : null,
                child: const Icon(CupertinoIcons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Tap a check-in date first, then choose a checkout date within ${policy.maximumNights} nights.',
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final day in _weekdays)
                Expanded(
                  child: Text(
                    day,
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1,
            ),
            itemCount: leadingEmpty + daysInMonth,
            itemBuilder: (context, index) {
              if (index < leadingEmpty) return const SizedBox.shrink();
              final day = index - leadingEmpty + 1;
              final date = DateTime(monthStart.year, monthStart.month, day);
              final dayOnly = DateTime(date.year, date.month, date.day);
              final isPast = dayOnly.isBefore(startLimit);
              final isTooFar = dayOnly.isAfter(endLimit);
              final reserved = calendar.isReserved(dayOnly);
              final selectedIn = _sameDate(dayOnly, checkIn);
              final selectedOut =
                  checkoutConfirmed && _sameDate(dayOnly, checkOut);
              final inRange = checkoutConfirmed &&
                  dayOnly.isAfter(checkIn) &&
                  dayOnly.isBefore(checkOut);
              final enabled = !(isPast || isTooFar || reserved);

              return GestureDetector(
                onTap: enabled ? () => onDateSelected(dayOnly) : null,
                child: _CalendarDayCell(
                  day: day,
                  reserved: reserved,
                  available: enabled && !reserved,
                  selectedIn: selectedIn,
                  selectedOut: selectedOut,
                  inRange: inRange,
                  enabled: enabled,
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          const _CalendarLegend(),
        ],
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.day,
    required this.reserved,
    required this.available,
    required this.selectedIn,
    required this.selectedOut,
    required this.inRange,
    required this.enabled,
  });

  final int day;
  final bool reserved;
  final bool available;
  final bool selectedIn;
  final bool selectedOut;
  final bool inRange;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    Color background = AppColors.surface;
    Color textColor = AppColors.textPrimary;
    Color borderColor = AppColors.border;

    if (!enabled) {
      background = AppColors.muted.withValues(alpha: 0.22);
      textColor = AppColors.textSecondary;
      borderColor = AppColors.border;
    } else if (reserved) {
      background = AppColors.muted.withValues(alpha: 0.22);
      textColor = AppColors.textSecondary;
      borderColor = AppColors.muted.withValues(alpha: 0.4);
    } else if (selectedIn || selectedOut) {
      background = AppColors.primary;
      textColor = CupertinoColors.white;
      borderColor = AppColors.primary;
    } else if (inRange) {
      background = AppColors.primary.withValues(alpha: 0.10);
      textColor = AppColors.primary;
      borderColor = AppColors.primary.withValues(alpha: 0.20);
    }

    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$day',
            style: AppTypography.caption.copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          if (available && enabled && !selectedIn && !selectedOut)
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: AppColors.success,
                shape: BoxShape.circle,
              ),
            )
          else
            const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _CalendarLegend extends StatelessWidget {
  const _CalendarLegend();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: const [
        _LegendChip(color: AppColors.success, label: 'Available'),
        _LegendChip(color: AppColors.muted, label: 'Booked'),
        _LegendChip(color: AppColors.primary, label: 'Selected'),
      ],
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.22),
            shape: BoxShape.circle,
            border: Border.all(color: color.withValues(alpha: 0.7)),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.caption.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _FieldShell extends StatelessWidget {
  const _FieldShell({required this.label, required this.value, this.trailing});

  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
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
                Text(
                  label,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(value, style: AppTypography.label),
              ],
            ),
          ),
          // ignore: use_null_aware_elements
          if (trailing case final trailingChild?) trailingChild,
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.nights,
    required this.nightlyRate,
    required this.cleaningFee,
    required this.securityDeposit,
    required this.total,
  });

  final int nights;
  final int nightlyRate;
  final int cleaningFee;
  final int securityDeposit;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.14)),
      ),
      child: Column(
        children: [
          _SummaryRow(
            label: 'Nightly rate',
            value: formatGuestSuiteMoney(nightlyRate),
          ),
          _SummaryRow(label: 'Nights', value: '$nights'),
          _SummaryRow(
            label: 'Cleaning fee',
            value: formatGuestSuiteMoney(cleaningFee),
          ),
          _SummaryRow(
            label: 'Security deposit',
            value: formatGuestSuiteMoney(securityDeposit),
          ),
          Container(height: 1, color: AppColors.border),
          _SummaryRow(
            label: 'Total',
            value: formatGuestSuiteMoney(total),
            strong: true,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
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
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTypography.bodySm)),
          Text(
            value,
            style: (strong ? AppTypography.title : AppTypography.bodySm)
                .copyWith(
                  fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

enum _RangeSelectionPhase { selectCheckIn, selectCheckOut, completed }

String _dateKey(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String _monthKey(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';
}

bool _sameDate(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

String _monthLabel(DateTime date) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${months[date.month - 1]} ${date.year}';
}

String _shortDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}';
}
