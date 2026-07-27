import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../../../services/api/dio_provider.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/active_context.dart';
import '../../auth/utils/property_access.dart';
import '../services/amenities_service.dart';
import 'my_reservations_screen.dart' show myReservationsProvider;
import '../widgets/reservation_calendar.dart';

final amenityBookingBaseProvider = FutureProvider.autoDispose
    .family<BuildingAmenity, String>((ref, amenityId) async {
      try {
        return await ref.read(amenitiesServiceProvider).getById(amenityId);
      } on DioException catch (error, stackTrace) {
        logDioException(error, stackTrace);
        log401Trace(
          'amenityBookingBaseProvider',
          error,
          stackTrace: stackTrace,
        );
        rethrow;
      }
    });

final amenityCalendarProvider = FutureProvider.autoDispose
    .family<AmenityCalendarMonth, ({String amenityId, String month})>((
      ref,
      args,
    ) async {
      final parts = args.month.split('-');
      try {
        return await ref
            .read(amenitiesServiceProvider)
            .getCalendarMonth(
              args.amenityId,
              DateTime(int.parse(parts[0]), int.parse(parts[1])),
            );
      } on DioException catch (error, stackTrace) {
        logDioException(error, stackTrace);
        log401Trace('amenityCalendarProvider', error, stackTrace: stackTrace);
        rethrow;
      }
    });

final amenityDayAvailabilityProvider = FutureProvider.autoDispose
    .family<BuildingAmenity, ({String amenityId, DateTime date})>((
      ref,
      args,
    ) async {
      try {
        return await ref
            .read(amenitiesServiceProvider)
            .getById(args.amenityId, date: args.date);
      } on DioException catch (error, stackTrace) {
        logDioException(error, stackTrace);
        log401Trace(
          'amenityDayAvailabilityProvider',
          error,
          stackTrace: stackTrace,
        );
        rethrow;
      }
    });

class CreateReservationScreen extends ConsumerStatefulWidget {
  const CreateReservationScreen({
    super.key,
    required this.amenityId,
    this.editingReservation,
  });

  final String amenityId;
  final AmenityReservation? editingReservation;

  @override
  ConsumerState<CreateReservationScreen> createState() =>
      _CreateReservationScreenState();
}

class _CreateReservationScreenState
    extends ConsumerState<CreateReservationScreen> {
  late DateTime _visibleMonth;
  late DateTime _selectedDate;
  int? _startMinutes;
  double _durationHours = 2;
  final _notesController = TextEditingController();
  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final reservation = widget.editingReservation;
    if (reservation != null) {
      final startsAt = DateTime.tryParse(reservation.startsAt)?.toLocal();
      final endsAt = DateTime.tryParse(reservation.endsAt)?.toLocal();
      final selected = startsAt ?? DateTime.now().add(const Duration(days: 1));
      _selectedDate = DateTime(selected.year, selected.month, selected.day);
      _visibleMonth = DateTime(_selectedDate.year, _selectedDate.month);
      if (startsAt != null && endsAt != null) {
        _startMinutes = startsAt.hour * 60 + startsAt.minute;
        _durationHours = (endsAt.difference(startsAt).inMinutes / 60)
            .clamp(1, double.infinity)
            .toDouble();
      }
      _notesController.text = reservation.notes ?? '';
      return;
    }

    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _selectedDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
    _visibleMonth = DateTime(_selectedDate.year, _selectedDate.month);
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  String get _monthKey =>
      '${_visibleMonth.year}-${_visibleMonth.month.toString().padLeft(2, '0')}';

  DateTime _startsAt(ReservationRules rules) {
    if (rules.oneBookingPerDay) {
      return rules.fullDayStartAt(_selectedDate);
    }
    return DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      (_startMinutes ?? 0) ~/ 60,
      (_startMinutes ?? 0) % 60,
    );
  }

  DateTime _endsAt(ReservationRules rules) {
    if (rules.oneBookingPerDay) {
      return rules.fullDayEndAt(_selectedDate);
    }
    return _startsAt(
      rules,
    ).add(Duration(minutes: (_durationHours * 60).round()));
  }

  void _selectDate(DateTime date, DateTime maxDate) {
    final day = ReservationCalendar.dateOnly(date);
    if (day.isAfter(maxDate)) return;

    setState(() {
      _selectedDate = day;
      _startMinutes = null;
      _error = null;
    });
  }

  bool _slotIsAvailable(
    int startMinutes,
    double durationHours,
    List<BookedSlot> bookedSlots,
    ReservationRules rules,
  ) {
    final start = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      startMinutes ~/ 60,
      startMinutes % 60,
    );
    final end = start.add(Duration(minutes: (durationHours * 60).round()));
    final buffer = Duration(minutes: rules.bufferMinutes);

    for (final slot in bookedSlots) {
      final bufferedStart = slot.startLocal.subtract(buffer);
      final bufferedEnd = slot.endLocal.add(buffer);
      if (start.isBefore(bufferedEnd) && end.isAfter(bufferedStart)) {
        return false;
      }
    }

    return true;
  }

  Future<void> _submit(BuildingAmenity amenity) async {
    final rules = amenity.rules;
    final editingReservation = widget.editingReservation;

    if (!rules.oneBookingPerDay && _startMinutes == null) {
      setState(() => _error = 'Select an available start time.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final session = ref.read(authProvider).resident;
      final unitId = ActiveContext.current(session).activeUnitId;
      final service = ref.read(amenitiesServiceProvider);

      if (editingReservation == null) {
        await service.createReservation(
          amenityId: amenity.id,
          unitId: unitId,
          startsAt: _startsAt(rules),
          endsAt: _endsAt(rules),
          notes: _notesController.text.trim(),
          bookingDate: rules.oneBookingPerDay ? _selectedDate : null,
        );
      } else {
        await service.rescheduleReservation(
          reservationId: editingReservation.id,
          amenityId: amenity.id,
          unitId: unitId,
          startsAt: _startsAt(rules),
          endsAt: _endsAt(rules),
          notes: _notesController.text.trim(),
          bookingDate: rules.oneBookingPerDay ? _selectedDate : null,
        );
      }

      if (!mounted) return;
      ref.invalidate(myReservationsProvider);
      context.go(RoutePaths.myReservations);
    } catch (e) {
      if (e is DioException) {
        logDioException(e);
      }
      setState(() {
        _error = e is DioException ? mapDioException(e).message : e.toString();
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.editingReservation != null;
    final access = PropertyAccess.fromSession(
      session: ref.watch(authProvider).resident,
    );
    if (!access.canReserveAmenities) {
      return const CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(middle: Text('Book amenity')),
        child: SafeArea(
          child: EmptyState(
            title: 'Amenity booking unavailable',
            message:
                'Your building has not enabled amenity reservations for this occupancy.',
            icon: CupertinoIcons.building_2_fill,
          ),
        ),
      );
    }

    final amenityAsync = ref.watch(
      amenityBookingBaseProvider(widget.amenityId),
    );
    final calendarAsync = ref.watch(
      amenityCalendarProvider((amenityId: widget.amenityId, month: _monthKey)),
    );

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(isEditing ? 'Reschedule reservation' : 'Book amenity'),
      ),
      child: SafeArea(
        child: amenityAsync.when(
          loading: () =>
              const LoadingIndicator(variant: LoadingVariant.skeletonPage),
          error: (e, _) => ErrorState(message: e.toString()),
          data: (amenity) {
            final rules = amenity.rules;
            final isFullDay = rules.oneBookingPerDay;
            final minDate = ReservationCalendar.dateOnly(DateTime.now());
            final maxDate = minDate.add(
              Duration(days: rules.advanceBookingDays),
            );
            final maxDuration = rules.maxDurationHours;
            final durationOptions = <double>[
              for (var h = 1.0; h <= maxDuration; h += 0.5) h,
            ];

            final effectiveDuration = durationOptions.contains(_durationHours)
                ? _durationHours
                : durationOptions.first;

            if (!isFullDay && effectiveDuration != _durationHours) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => _durationHours = effectiveDuration);
              });
            }

            final reservedDates = calendarAsync.maybeWhen(
              data: (calendar) => calendar.reservedDates.toSet(),
              orElse: () => <String>{},
            );
            final closureDates = calendarAsync.maybeWhen(
              data: (calendar) => calendar.closureDates.toSet(),
              orElse: () => <String>{},
            );

            final editingReservation = widget.editingReservation;
            final editingReservationDay = editingReservation == null
                ? null
                : ReservationCalendar.dateOnly(
                    DateTime.parse(editingReservation.startsAt).toLocal(),
                  );
            final isSelectedDayFullyBooked =
                isFullDay &&
                reservedDates.contains(
                  ReservationCalendar.dateKey(_selectedDate),
                ) &&
                (editingReservationDay == null ||
                    ReservationCalendar.dateKey(editingReservationDay) !=
                        ReservationCalendar.dateKey(_selectedDate));
            final isSelectedDayClosed = closureDates.contains(
              ReservationCalendar.dateKey(_selectedDate),
            );

            final fullDayDuration = rules.fullDayDurationHours;

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Text(
                  amenity.name,
                  style: AppTypography.title.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (isFullDay) ...[
                  AppCard(
                    child: Row(
                      children: [
                        const Icon(
                          CupertinoIcons.calendar,
                          size: 18,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Select a date to reserve the full day.',
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ] else
                  AppCard(
                    child: Row(
                      children: [
                        const Icon(
                          CupertinoIcons.clock,
                          size: 18,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Reservations allowed ${ReservationRules.formatTimeMinutes(rules.dailyStartMinutes)} – ${ReservationRules.formatTimeMinutes(rules.dailyEndMinutes)}',
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: ReservationCalendar(
                    visibleMonth: _visibleMonth,
                    selectedDate: _selectedDate,
                    reservedDates: reservedDates,
                    closureDates: closureDates,
                    minDate: minDate,
                    maxDate: maxDate,
                    isLoading: calendarAsync.isLoading,
                    oneBookingPerDay: isFullDay,
                    onMonthChanged: (month) {
                      setState(
                        () => _visibleMonth = DateTime(month.year, month.month),
                      );
                      ref.invalidate(
                        amenityCalendarProvider((
                          amenityId: widget.amenityId,
                          month:
                              '${month.year}-${month.month.toString().padLeft(2, '0')}',
                        )),
                      );
                    },
                    onDateSelected: (date) => _selectDate(date, maxDate),
                  ),
                ),
                if (isSelectedDayClosed) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    child: Row(
                      children: [
                        const Icon(
                          CupertinoIcons.exclamationmark_triangle_fill,
                          size: 18,
                          color: AppColors.danger,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'This amenity is closed on the selected date.',
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (isSelectedDayFullyBooked) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    child: Row(
                      children: [
                        const Icon(
                          CupertinoIcons.xmark_circle_fill,
                          size: 18,
                          color: AppColors.danger,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'This date is fully booked. Only one reservation is allowed per day.',
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (isFullDay) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your reservation',
                          style: AppTypography.title.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _SummaryRow(
                          label: 'Date',
                          value: _formatDate(_selectedDate),
                        ),
                        _SummaryRow(
                          label: 'Start',
                          value: ReservationRules.formatTimeMinutes(
                            rules.dailyStartMinutes,
                          ),
                        ),
                        _SummaryRow(
                          label: 'End',
                          value: ReservationRules.formatTimeMinutes(
                            rules.dailyEndMinutes,
                          ),
                        ),
                        _SummaryRow(
                          label: 'Duration',
                          value: rules.formatDurationHours(fullDayDuration),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'The full operating window is reserved for your unit.',
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  _PartialDayBookingFields(
                    amenityId: widget.amenityId,
                    selectedDate: _selectedDate,
                    durationHours: _durationHours,
                    effectiveDuration: effectiveDuration,
                    durationOptions: durationOptions,
                    maxDuration: maxDuration,
                    startMinutes: _startMinutes,
                    rules: rules,
                    editingReservation: widget.editingReservation,
                    onDurationChanged: (hours) => setState(() {
                      _durationHours = hours;
                      _startMinutes = null;
                    }),
                    onStartMinutesChanged: (minutes) =>
                        setState(() => _startMinutes = minutes),
                    slotIsAvailable: _slotIsAvailable,
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: CupertinoTextField(
                    controller: _notesController,
                    placeholder: 'Notes for building staff (optional)',
                    maxLines: 3,
                  ),
                ),
                if (rules.requiresApproval) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'This booking requires manager approval.',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.warning,
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: _isSubmitting
                      ? (isEditing ? 'Saving…' : 'Submitting…')
                      : (isEditing ? 'Save changes' : 'Submit reservation'),
                  onPressed: _isSubmitting || isSelectedDayFullyBooked
                      ? null
                      : () => _submit(amenity),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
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
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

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

class _PartialDayBookingFields extends ConsumerWidget {
  const _PartialDayBookingFields({
    required this.amenityId,
    required this.selectedDate,
    required this.durationHours,
    required this.effectiveDuration,
    required this.durationOptions,
    required this.maxDuration,
    required this.startMinutes,
    required this.rules,
    required this.editingReservation,
    required this.onDurationChanged,
    required this.onStartMinutesChanged,
    required this.slotIsAvailable,
  });

  final String amenityId;
  final DateTime selectedDate;
  final double durationHours;
  final double effectiveDuration;
  final List<double> durationOptions;
  final double maxDuration;
  final int? startMinutes;
  final ReservationRules rules;
  final AmenityReservation? editingReservation;
  final ValueChanged<double> onDurationChanged;
  final ValueChanged<int?> onStartMinutesChanged;
  final bool Function(
    int startMinutes,
    double durationHours,
    List<BookedSlot> bookedSlots,
    ReservationRules rules,
  )
  slotIsAvailable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dayAsync = ref.watch(
      amenityDayAvailabilityProvider((
        amenityId: amenityId,
        date: selectedDate,
      )),
    );

    final bookedSlots = dayAsync.maybeWhen(
      data: (dayAmenity) {
        final slots = dayAmenity.bookedSlots;
        final reservation = editingReservation;
        if (reservation == null) return slots;

        final reservationStart = DateTime.tryParse(
          reservation.startsAt,
        )?.toLocal();
        final reservationEnd = DateTime.tryParse(reservation.endsAt)?.toLocal();
        final sameDay =
            reservationStart != null &&
            ReservationCalendar.dateKey(reservationStart) ==
                ReservationCalendar.dateKey(selectedDate);
        if (!sameDay || reservationEnd == null) return slots;

        return slots.where((slot) {
          return slot.startLocal != reservationStart ||
              slot.endLocal != reservationEnd;
        }).toList();
      },
      orElse: () => const <BookedSlot>[],
    );

    final availableStartTimes = rules
        .startSlotMinutes(effectiveDuration)
        .where(
          (minutes) =>
              slotIsAvailable(minutes, effectiveDuration, bookedSlots, rules),
        )
        .toList();

    if (startMinutes != null && !availableStartTimes.contains(startMinutes)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        onStartMinutesChanged(null);
      });
    }

    return Column(
      children: [
        if (dayAsync.isLoading) ...[
          const SizedBox(height: AppSpacing.sm),
          const LoadingIndicator(variant: LoadingVariant.skeletonCalendar),
        ] else if (bookedSlots.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Booked on this date',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final slot in bookedSlots)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Row(
                      children: [
                        const Icon(
                          CupertinoIcons.clock_fill,
                          size: 14,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${ReservationRules.formatTimeMinutes(slot.startLocal.hour * 60 + slot.startLocal.minute)} – ${ReservationRules.formatTimeMinutes(slot.endLocal.hour * 60 + slot.endLocal.minute)}',
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          reservationStatusLabel(slot.status),
                          style: AppTypography.caption.copyWith(
                            color:
                                slot.status == 'confirmed' ||
                                    slot.status == 'approved'
                                ? AppColors.success
                                : slot.status == 'pending'
                                ? AppColors.warning
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ] else ...[
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.checkmark_circle_fill,
                  size: 18,
                  color: AppColors.success,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'No bookings yet on this date.',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Start time',
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (availableStartTimes.isEmpty)
                Text(
                  'No open slots for this duration. Try another date or duration.',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.warning,
                  ),
                )
              else
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final minutes in availableStartTimes)
                      GestureDetector(
                        onTap: () => onStartMinutesChanged(minutes),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: startMinutes == minutes
                                ? AppColors.accent
                                : AppColors.muted,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Text(
                            ReservationRules.formatTimeMinutes(minutes),
                            style: AppTypography.bodySm.copyWith(
                              color: startMinutes == minutes
                                  ? AppColors.accentForeground
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Duration',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Max ${maxDuration}h',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final hours in durationOptions)
                    GestureDetector(
                      onTap: () => onDurationChanged(hours),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: effectiveDuration == hours
                              ? AppColors.accent
                              : AppColors.muted,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Text(
                          hours == hours.roundToDouble()
                              ? '${hours.toInt()}h'
                              : '${hours}h',
                          style: AppTypography.bodySm.copyWith(
                            color: effectiveDuration == hours
                                ? AppColors.accentForeground
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
