import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_page_scaffold.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/tab_shell_padding.dart';
import '../models/resident_calendar_event.dart';
import '../providers/resident_calendar_providers.dart';

class ResidentCalendarScreen extends ConsumerStatefulWidget {
  const ResidentCalendarScreen({super.key});

  @override
  ConsumerState<ResidentCalendarScreen> createState() =>
      _ResidentCalendarScreenState();
}

class _ResidentCalendarScreenState
    extends ConsumerState<ResidentCalendarScreen> {
  late DateTime _visibleMonth;
  late DateTime _selectedDate;
  CalendarFilter _filter = CalendarFilter.all;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  void _goToday() {
    final now = DateTime.now();
    setState(() {
      _visibleMonth = DateTime(now.year, now.month);
      _selectedDate = DateTime(now.year, now.month, now.day);
    });
  }

  void _shiftMonth(int delta) {
    final nextMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    final selected = _selectedDate;
    final daysInMonth = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
    final clampedDay = selected.day.clamp(1, daysInMonth);
    setState(() {
      _visibleMonth = DateTime(nextMonth.year, nextMonth.month);
      _selectedDate = DateTime(nextMonth.year, nextMonth.month, clampedDay);
    });
  }

  void _selectDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    setState(() {
      if (normalized.year != _visibleMonth.year ||
          normalized.month != _visibleMonth.month) {
        _visibleMonth = DateTime(normalized.year, normalized.month);
      }
      _selectedDate = normalized;
    });
  }

  List<ResidentCalendarEvent> _eventsForFilter(
    List<ResidentCalendarEvent> events,
  ) {
    return events.where((event) {
      if (_filter == CalendarFilter.all) return true;
      return switch (_filter) {
        CalendarFilter.building =>
          event.source == ResidentCalendarEventSource.building,
        CalendarFilter.unit => event.source == ResidentCalendarEventSource.unit,
        CalendarFilter.personal =>
          event.source == ResidentCalendarEventSource.personal,
        CalendarFilter.all => true,
      };
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final calendarAsync = ref.watch(residentCalendarEventsProvider);

    return AppPageScaffold(
      title: 'Calendar',
      body: calendarAsync.when(
        loading: () => const LoadingIndicator(message: 'Loading calendar…'),
        error: (error, stackTrace) => ErrorState(
          message: 'Unable to load calendar right now.',
          onRetry: () => ref.invalidate(residentCalendarEventsProvider),
        ),
        data: (events) {
          final visibleEvents = _eventsForFilter(events);
          final selectedDayEvents = visibleEvents
              .where((event) => event.occursOn(_selectedDate))
              .toList();
          final groupedEvents = _groupEvents(selectedDayEvents);

          return ListView(
            padding: TabShellPadding.scroll(
              context,
              base: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.lg,
              ),
            ),
            children: [
              _CalendarHeader(
                month: _visibleMonth,
                onPreviousMonth: () => _shiftMonth(-1),
                onNextMonth: () => _shiftMonth(1),
                onToday: _goToday,
                onAdd: () => context.push(RoutePaths.calendarReminder),
              ),
              const SizedBox(height: AppSpacing.md),
              _MonthGridCard(
                visibleMonth: _visibleMonth,
                selectedDate: _selectedDate,
                events: visibleEvents,
                onDateSelected: _selectDate,
              ),
              const SizedBox(height: AppSpacing.md),
              _FilterRow(
                filter: _filter,
                onChanged: (value) => setState(() => _filter = value),
              ),
              const SizedBox(height: AppSpacing.lg),
              _AgendaHeader(
                date: _selectedDate,
                count: selectedDayEvents.length,
              ),
              const SizedBox(height: AppSpacing.md),
              if (selectedDayEvents.isEmpty)
                const EmptyState(
                  title: 'No events for this day',
                  message:
                      'Scheduled building, unit, and personal items will appear here.',
                  icon: CupertinoIcons.calendar,
                )
              else
                ...groupedEvents.entries.expand((entry) {
                  final widgets = <Widget>[
                    Text(
                      entry.key.label,
                      style: AppTypography.label.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ...entry.value.map(
                      (event) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: _CalendarEventCard(event: event),
                      ),
                    ),
                  ];
                  return [
                    if (entry.key != groupedEvents.keys.first)
                      const SizedBox(height: AppSpacing.md),
                    ...widgets,
                  ];
                }),
              if (selectedDayEvents.isNotEmpty)
                const SizedBox(height: AppSpacing.xl),
            ],
          );
        },
      ),
    );
  }

  Map<ResidentCalendarEventSource, List<ResidentCalendarEvent>> _groupEvents(
    List<ResidentCalendarEvent> events,
  ) {
    final grouped = <ResidentCalendarEventSource, List<ResidentCalendarEvent>>{
      ResidentCalendarEventSource.building: [],
      ResidentCalendarEventSource.unit: [],
      ResidentCalendarEventSource.personal: [],
    };
    for (final event in events) {
      grouped[event.source]!.add(event);
    }
    grouped.removeWhere((_, value) => value.isEmpty);
    return grouped;
  }
}

enum CalendarFilter { all, building, unit, personal }

extension on CalendarFilter {
  String get label => switch (this) {
    CalendarFilter.all => 'All',
    CalendarFilter.building => 'Building',
    CalendarFilter.unit => 'Unit',
    CalendarFilter.personal => 'Personal',
  };
}

class _CalendarHeader extends StatelessWidget {
  const _CalendarHeader({
    required this.month,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onToday,
    required this.onAdd,
  });

  final DateTime month;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onToday;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          onPressed: onPreviousMonth,
          child: const Icon(
            CupertinoIcons.chevron_left,
            size: 22,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            _formatMonth(month),
            textAlign: TextAlign.center,
            style: AppTypography.title.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          onPressed: onNextMonth,
          child: const Icon(
            CupertinoIcons.chevron_right,
            size: 22,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        _HeaderButton(label: 'Today', onPressed: onToday),
        const SizedBox(width: AppSpacing.sm),
        _HeaderButton(label: 'Add', onPressed: onAdd),
      ],
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: CupertinoColors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.sm,
        ),
        child: Text(
          label,
          style: AppTypography.bodySm.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.filter, required this.onChanged});

  final CalendarFilter filter;
  final ValueChanged<CalendarFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final value in CalendarFilter.values)
          _FilterChip(
            label: value.label,
            selected: filter == value,
            onTap: () => onChanged(value),
          ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      onPressed: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : CupertinoColors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
          boxShadow: AppShadows.sm,
        ),
        child: Text(
          label,
          style: AppTypography.bodySm.copyWith(
            color: selected ? CupertinoColors.white : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _MonthGridCard extends StatelessWidget {
  const _MonthGridCard({
    required this.visibleMonth,
    required this.selectedDate,
    required this.events,
    required this.onDateSelected,
  });

  final DateTime visibleMonth;
  final DateTime selectedDate;
  final List<ResidentCalendarEvent> events;
  final ValueChanged<DateTime> onDateSelected;

  @override
  Widget build(BuildContext context) {
    final cells = _monthCells(visibleMonth);
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (final label in const [
                'Mon',
                'Tue',
                'Wed',
                'Thu',
                'Fri',
                'Sat',
                'Sun',
              ])
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var row = 0; row < 6; row++) ...[
            Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: _MonthDayCell(
                      date: cells[row * 7 + col],
                      visibleMonth: visibleMonth,
                      selected:
                          cells[row * 7 + col] != null &&
                          _isSameDay(cells[row * 7 + col]!, selectedDate),
                      markers: _markersForDay(cells[row * 7 + col], events),
                      onTap: cells[row * 7 + col] == null
                          ? null
                          : () => onDateSelected(cells[row * 7 + col]!),
                    ),
                  ),
              ],
            ),
            if (row < 5) const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}

class _MonthDayCell extends StatelessWidget {
  const _MonthDayCell({
    required this.date,
    required this.visibleMonth,
    required this.selected,
    required this.markers,
    required this.onTap,
  });

  final DateTime? date;
  final DateTime visibleMonth;
  final bool selected;
  final List<Color> markers;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (date == null) return const SizedBox(height: 48);

    final inMonth = date!.month == visibleMonth.month;
    final dayLabel = '${date!.day}';
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      onPressed: onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.12) : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              dayLabel,
              style: AppTypography.body.copyWith(
                color: inMonth
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 6,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final marker in markers.take(3)) ...[
                    Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        color: marker,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AgendaHeader extends StatelessWidget {
  const _AgendaHeader({required this.date, required this.count});

  final DateTime date;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          _formatAgendaDate(date),
          style: AppTypography.title.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        Text(
          '$count event${count == 1 ? '' : 's'}',
          style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _CalendarEventCard extends StatelessWidget {
  const _CalendarEventCard({required this.event});

  final ResidentCalendarEvent event;

  @override
  Widget build(BuildContext context) {
    final sourceColor = event.sourceColor;
    return Container(
      decoration: BoxDecoration(
        color: CupertinoColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: sourceColor.withValues(alpha: 0.22)),
        boxShadow: AppShadows.sm,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 10,
              height: 54,
              decoration: BoxDecoration(
                color: sourceColor,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          event.title,
                          style: AppTypography.body.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _Badge(
                        label: event.sourceBadgeLabel,
                        background: sourceColor.withValues(alpha: 0.12),
                        foreground: sourceColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${event.displayTimeLabel} • ${event.kindLabel}',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    event.location ?? event.sourceLabel,
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (event.status != null &&
                      event.status!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _Badge(
                      label: event.status!,
                      background: AppColors.surface,
                      foreground: AppColors.textSecondary,
                    ),
                  ],
                  if (event.summary != null &&
                      event.summary!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      event.summary!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: foreground.withValues(alpha: 0.2)),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

List<DateTime?> _monthCells(DateTime month) {
  final firstDayOfMonth = DateTime(month.year, month.month, 1);
  final offset = (firstDayOfMonth.weekday + 6) % 7;
  final start = firstDayOfMonth.subtract(Duration(days: offset));
  return List<DateTime?>.generate(42, (index) {
    final day = start.add(Duration(days: index));
    return day;
  });
}

List<Color> _markersForDay(DateTime? day, List<ResidentCalendarEvent> events) {
  if (day == null) return const [];
  final colors = <Color>{};
  for (final event in events) {
    if (event.occursOn(day)) {
      colors.add(event.sourceColor);
    }
  }
  return colors.toList();
}

bool _isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

String _formatMonth(DateTime date) {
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

String _formatAgendaDate(DateTime date) {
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
