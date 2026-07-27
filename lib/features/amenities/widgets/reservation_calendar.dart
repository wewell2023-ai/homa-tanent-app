import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/skeleton_loader.dart';

enum ReservationDayStatus {
  unavailable,
  available,
  reserved,
  fullyBooked,
  closed,
  selected,
}

/// Month grid for amenity booking — shows available vs reserved dates.
class ReservationCalendar extends StatelessWidget {
  const ReservationCalendar({
    super.key,
    required this.visibleMonth,
    required this.selectedDate,
    required this.reservedDates,
    required this.closureDates,
    required this.minDate,
    required this.maxDate,
    required this.onMonthChanged,
    required this.onDateSelected,
    this.isLoading = false,
    this.oneBookingPerDay = false,
  });

  final DateTime visibleMonth;
  final DateTime selectedDate;
  final Set<String> reservedDates;
  final Set<String> closureDates;
  final DateTime minDate;
  final DateTime maxDate;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDateSelected;
  final bool isLoading;
  final bool oneBookingPerDay;

  static const _weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  static String dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  @override
  Widget build(BuildContext context) {
    final monthStart = DateTime(visibleMonth.year, visibleMonth.month);
    final daysInMonth = DateTime(monthStart.year, monthStart.month + 1, 0).day;
    final leadingEmpty = monthStart.weekday % 7;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => onMonthChanged(
                DateTime(visibleMonth.year, visibleMonth.month - 1),
              ),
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
              onPressed: () => onMonthChanged(
                DateTime(visibleMonth.year, visibleMonth.month + 1),
              ),
              child: const Icon(CupertinoIcons.chevron_right),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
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
        const SizedBox(height: AppSpacing.xs),
        if (isLoading)
          const SkeletonCalendar()
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemCount: leadingEmpty + daysInMonth,
            itemBuilder: (context, index) {
              if (index < leadingEmpty) return const SizedBox.shrink();

              final day = index - leadingEmpty + 1;
              final date = DateTime(monthStart.year, monthStart.month, day);
              final status = _statusFor(date);

              return _DayCell(
                day: day,
                status: status,
                onTap: status == ReservationDayStatus.unavailable ||
                        status == ReservationDayStatus.fullyBooked ||
                        status == ReservationDayStatus.closed
                    ? null
                    : () => onDateSelected(date),
              );
            },
          ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            const _LegendItem(color: AppColors.success, label: 'Available'),
            const _LegendItem(color: AppColors.danger, label: 'Closed'),
            if (oneBookingPerDay)
              const _LegendItem(color: AppColors.danger, label: 'Fully booked')
            else
              const _LegendItem(color: AppColors.warning, label: 'Has bookings'),
            const _LegendItem(color: AppColors.accent, label: 'Selected'),
          ],
        ),
      ],
    );
  }

  ReservationDayStatus _statusFor(DateTime date) {
    final day = dateOnly(date);
    final min = dateOnly(minDate);
    final max = dateOnly(maxDate);

    if (day.isBefore(min) || day.isAfter(max)) {
      return ReservationDayStatus.unavailable;
    }

    if (dateOnly(selectedDate) == day) {
      return ReservationDayStatus.selected;
    }

    if (closureDates.contains(dateKey(day))) {
      return ReservationDayStatus.closed;
    }

    if (reservedDates.contains(dateKey(day))) {
      return oneBookingPerDay
          ? ReservationDayStatus.fullyBooked
          : ReservationDayStatus.reserved;
    }

    return ReservationDayStatus.available;
  }

  String _monthLabel(DateTime month) {
    const names = [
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
    return '${names[month.month - 1]} ${month.year}';
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.status,
    this.onTap,
  });

  final int day;
  final ReservationDayStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Color background;
    Color textColor;
    Color? dotColor;

    switch (status) {
      case ReservationDayStatus.unavailable:
        background = AppColors.muted.withValues(alpha: 0.4);
        textColor = AppColors.textSecondary;
        dotColor = null;
      case ReservationDayStatus.available:
        background = AppColors.surface;
        textColor = AppColors.textPrimary;
        dotColor = AppColors.success;
      case ReservationDayStatus.reserved:
        background = AppColors.surface;
        textColor = AppColors.textPrimary;
        dotColor = AppColors.warning;
      case ReservationDayStatus.fullyBooked:
        background = AppColors.danger.withValues(alpha: 0.08);
        textColor = AppColors.textSecondary;
        dotColor = AppColors.danger;
      case ReservationDayStatus.closed:
        background = AppColors.danger.withValues(alpha: 0.12);
        textColor = AppColors.danger;
        dotColor = AppColors.danger;
      case ReservationDayStatus.selected:
        background = AppColors.accent.withValues(alpha: 0.12);
        textColor = AppColors.accent;
        dotColor = AppColors.accent;
    }

    final cell = Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: status == ReservationDayStatus.selected
            ? Border.all(color: AppColors.accent, width: 1.5)
            : Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$day',
            style: AppTypography.bodySm.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (dotColor != null) ...[
            const SizedBox(height: 2),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return cell;

    return GestureDetector(onTap: onTap, child: cell);
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
