import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../services/api/dio_provider.dart';
import '../../../core/debug/auth_debug.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/active_context.dart';
import '../../auth/utils/property_access.dart';
import '../services/visitor_parking_service.dart';
import '../widgets/visitor_parking_calendar.dart';

final visitorParkingRulesProvider = FutureProvider.autoDispose
    .family<VisitorParkingRules, String>((ref, unitId) async {
      return ref.read(visitorParkingServiceProvider).getRules(unitId);
    });

final visitorSlotAvailabilityProvider = FutureProvider.autoDispose
    .family<
      VisitorParkingDayAvailability,
      ({String unitId, DateTime date, DateTime? startsAt, DateTime? expiresAt})
    >((ref, args) async {
      return ref
          .read(visitorParkingServiceProvider)
          .getAvailability(
            unitId: args.unitId,
            date: args.date,
            startsAt: args.startsAt,
            expiresAt: args.expiresAt,
          );
    });

final visitorParkingCalendarProvider = FutureProvider.autoDispose
    .family<VisitorParkingCalendarMonth, ({String unitId, String month})>((
      ref,
      args,
    ) async {
      final parts = args.month.split('-');
      return ref
          .read(visitorParkingServiceProvider)
          .getCalendarMonth(
            unitId: args.unitId,
            month: DateTime(int.parse(parts[0]), int.parse(parts[1])),
          );
    });

class CreateVisitorPassScreen extends ConsumerStatefulWidget {
  const CreateVisitorPassScreen({super.key});

  @override
  ConsumerState<CreateVisitorPassScreen> createState() =>
      _CreateVisitorPassScreenState();
}

class _CreateVisitorPassScreenState
    extends ConsumerState<CreateVisitorPassScreen> {
  final _visitorNameController = TextEditingController();
  final _plateController = TextEditingController();
  final _makeController = TextEditingController();
  final _modelController = TextEditingController();
  final _colorController = TextEditingController();
  final _notesController = TextEditingController();

  late DateTime _selectedDate;
  late DateTime _visibleMonth;
  DateTime _startsAt = DateTime.now().add(const Duration(minutes: 30));
  DateTime _expiresAt = DateTime.now().add(const Duration(hours: 4));
  String? _selectedSlotId;
  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _selectedDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
    _visibleMonth = DateTime(_selectedDate.year, _selectedDate.month);
    _syncTimesToSelectedDate();
  }

  String get _monthKey =>
      '${_visibleMonth.year}-${_visibleMonth.month.toString().padLeft(2, '0')}';

  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = VisitorParkingCalendar.dateOnly(date);
      _selectedSlotId = null;
      _syncTimesToSelectedDate();
      _error = null;
    });
  }

  @override
  void dispose() {
    _visitorNameController.dispose();
    _plateController.dispose();
    _makeController.dispose();
    _modelController.dispose();
    _colorController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? get _unitId =>
      ActiveContext.current(ref.read(authProvider).resident).activeUnitId;

  void _syncTimesToSelectedDate() {
    _startsAt = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _startsAt.hour,
      _startsAt.minute,
    );
    _expiresAt = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _expiresAt.hour,
      _expiresAt.minute,
    );
    if (!_expiresAt.isAfter(_startsAt)) {
      _expiresAt = _startsAt.add(const Duration(hours: 4));
    }
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => Container(
        height: 280,
        color: AppColors.surface,
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: CupertinoButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              ),
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                initialDateTime: isStart ? _startsAt : _expiresAt,
                onDateTimeChanged: (value) {
                  setState(() {
                    if (isStart) {
                      _startsAt = DateTime(
                        _selectedDate.year,
                        _selectedDate.month,
                        _selectedDate.day,
                        value.hour,
                        value.minute,
                      );
                      if (!_expiresAt.isAfter(_startsAt)) {
                        _expiresAt = _startsAt.add(const Duration(hours: 4));
                      }
                    } else {
                      _expiresAt = DateTime(
                        _selectedDate.year,
                        _selectedDate.month,
                        _selectedDate.day,
                        value.hour,
                        value.minute,
                      );
                    }
                    _selectedSlotId = null;
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final plate = _plateController.text.trim();
    final unitId = _unitId;

    if (plate.isEmpty) {
      setState(() => _error = 'License plate is required.');
      return;
    }
    if (unitId == null) {
      setState(() => _error = 'No active unit found.');
      return;
    }
    if (_selectedSlotId == null) {
      setState(() => _error = 'Select an available parking slot.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final pass = await ref
          .read(visitorParkingServiceProvider)
          .create(
            unitId: unitId,
            slotId: _selectedSlotId!,
            licensePlate: plate,
            startsAt: _startsAt,
            expiresAt: _expiresAt,
            visitorName: _visitorNameController.text.trim(),
            vehicleMake: _makeController.text.trim(),
            vehicleModel: _modelController.text.trim(),
            vehicleColor: _colorController.text.trim(),
            notes: _notesController.text.trim(),
          );

      if (!mounted) return;
      context.go('/visitor-parking/${pass.id}', extra: pass.plainQrToken);
    } catch (e) {
      if (e is DioException) logDioException(e);
      setState(() {
        _error = e is DioException ? mapDioException(e).message : e.toString();
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final access = PropertyAccess.fromSession(
      session: ref.read(authProvider).resident,
    );
    if (!access.canUseVisitorParking) {
      return const CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          middle: Text('Create visitor pass'),
        ),
        child: SafeArea(
          child: EmptyState(
            title: 'Visitor parking unavailable',
            message:
                'Your building has not enabled visitor parking for this occupancy.',
            icon: CupertinoIcons.car_fill,
          ),
        ),
      );
    }

    final unitId = _unitId;

    if (unitId == null) {
      return const CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          middle: Text('Create visitor pass'),
        ),
        child: SafeArea(child: ErrorState(message: 'No active unit found.')),
      );
    }

    final rulesAsync = ref.watch(visitorParkingRulesProvider(unitId));
    final calendarAsync = ref.watch(
      visitorParkingCalendarProvider((unitId: unitId, month: _monthKey)),
    );
    final availabilityAsync = ref.watch(
      visitorSlotAvailabilityProvider((
        unitId: unitId,
        date: _selectedDate,
        startsAt: _startsAt,
        expiresAt: _expiresAt,
      )),
    );

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Create visitor pass'),
      ),
      child: SafeArea(
        child: rulesAsync.when(
          loading: () =>
              const LoadingIndicator(variant: LoadingVariant.skeletonPage),
          error: (e, _) => ErrorState(message: e.toString()),
          data: (rules) {
            final maxDate = DateTime.now().add(
              Duration(days: rules.maxVisitorPassDurationHours * 7),
            );

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Building rules',
                        style: AppTypography.title.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Hours ${rules.visitorParkingDayStartTime}–${rules.visitorParkingDayEndTime}'
                        '${rules.overnightVisitorParkingAllowed ? ' · overnight allowed' : ''}',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        'Max ${rules.maxVisitorPassDurationHours}h per pass · '
                        '${rules.maxVisitorHoursPerUnitPerWeek}h per unit/week',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: calendarAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                      child: LoadingIndicator(
                        variant: LoadingVariant.skeletonCalendar,
                      ),
                    ),
                    error: (e, _) => Text(
                      e.toString(),
                      style: const TextStyle(color: AppColors.danger),
                    ),
                    data: (calendar) => VisitorParkingCalendar(
                      visibleMonth: _visibleMonth,
                      selectedDate: _selectedDate,
                      restrictedDates: calendar.restrictedDates,
                      fullyBookedDates: calendar.fullyBookedDates,
                      minDate: DateTime.now(),
                      maxDate: maxDate,
                      onMonthChanged: (month) =>
                          setState(() => _visibleMonth = month),
                      onDateSelected: _selectDate,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatPassDate(_selectedDate),
                        style: AppTypography.title.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Arrival',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => _pickDateTime(isStart: true),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            formatPassDateTime(_startsAt),
                            style: AppTypography.body.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Departure',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => _pickDateTime(isStart: false),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            formatPassDateTime(_expiresAt),
                            style: AppTypography.body.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                availabilityAsync.when(
                  loading: () => const AppCard(
                    child: LoadingIndicator(
                      variant: LoadingVariant.skeletonList,
                      skeletonRows: 3,
                    ),
                  ),
                  error: (e, _) => AppCard(
                    child: Text(
                      e.toString(),
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ),
                  data: (availability) {
                    final availableSlots = availability.slots
                        .where((slot) => slot.isAvailable)
                        .toList();

                    return AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${availability.availableCount} of ${availability.totalSlots} slots available',
                            style: AppTypography.title.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if (availableSlots.isEmpty)
                            Text(
                              'No slots available for this date and time.',
                              style: AppTypography.bodySm.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            )
                          else
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: availableSlots.map((slot) {
                                final selected = _selectedSlotId == slot.id;
                                return GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedSlotId = slot.id),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md,
                                      vertical: AppSpacing.sm,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppColors.accent.withValues(
                                              alpha: 0.15,
                                            )
                                          : AppColors.surface,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.md,
                                      ),
                                      border: Border.all(
                                        color: selected
                                            ? AppColors.accent
                                            : AppColors.border,
                                      ),
                                    ),
                                    child: Text(
                                      slot.slotNumber,
                                      style: AppTypography.bodySm.copyWith(
                                        color: selected
                                            ? AppColors.accent
                                            : AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppTextField(
                        controller: _plateController,
                        label: 'License plate',
                        placeholder: 'ABC-1234',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _visitorNameController,
                        label: 'Visitor name',
                        placeholder: 'Optional',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _makeController,
                        label: 'Vehicle make',
                        placeholder: 'Optional',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _modelController,
                        label: 'Vehicle model',
                        placeholder: 'Optional',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _colorController,
                        label: 'Vehicle color',
                        placeholder: 'Optional',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: CupertinoTextField(
                    controller: _notesController,
                    placeholder: 'Notes for concierge (optional)',
                    maxLines: 3,
                    padding: const EdgeInsets.all(AppSpacing.md),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: _isSubmitting ? 'Creating…' : 'Create pass',
                  onPressed: _isSubmitting ? null : _submit,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
