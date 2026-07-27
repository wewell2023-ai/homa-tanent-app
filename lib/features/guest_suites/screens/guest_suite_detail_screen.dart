import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../core/debug/trace_ui_error.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/property_access.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/empty_state.dart';
import '../models/guest_suite.dart';
import '../services/guest_suite_service.dart';
import '../widgets/building_rules_section.dart';
import '../widgets/guest_suite_cards.dart';

class GuestSuiteDetailScreen extends ConsumerStatefulWidget {
  const GuestSuiteDetailScreen({super.key, required this.suiteId});

  final String suiteId;

  @override
  ConsumerState<GuestSuiteDetailScreen> createState() =>
      _GuestSuiteDetailScreenState();
}

class _GuestSuiteDetailScreenState
    extends ConsumerState<GuestSuiteDetailScreen> {
  int _photoIndex = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authProvider).resident;
    final access = PropertyAccess.fromSession(session: session);
    if (!access.canUseGuestSuite) {
      return const CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(middle: Text('Guest Suite')),
        child: SafeArea(
          child: EmptyState(
            title: 'Guest suite unavailable',
            message:
                'Reservations are not available for your current occupancy.',
            icon: CupertinoIcons.bed_double,
          ),
        ),
      );
    }

    final suiteAsync = ref.watch(guestSuiteProvider(widget.suiteId));
    final month = guestSuiteMonthKey(DateTime.now());
    final calendarAsync = ref.watch(
      guestSuiteCalendarProvider(
        GuestSuiteCalendarRequest(suiteId: widget.suiteId, month: month),
      ),
    );

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Guest Suite')),
      child: SafeArea(
        child: suiteAsync.when(
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (error, stackTrace) {
            log401UiTrace(
              'GuestSuiteDetailScreen.suite',
              error,
              stackTrace: stackTrace,
            );
            return const EmptyState(
              title: 'Unable to load suite',
              message: 'Please try again shortly.',
              icon: CupertinoIcons.exclamationmark_triangle,
            );
          },
          data: (suite) => Stack(
            children: [
              ListView(
                padding: const EdgeInsets.only(bottom: 100),
                children: [
                  _PhotoGallery(
                    photos: suite.photos.isNotEmpty
                        ? suite.photos
                        : (suite.photoUrl.isNotEmpty ? [suite.photoUrl] : []),
                    pageController: _pageController,
                    index: _photoIndex,
                    onChanged: (index) => setState(() => _photoIndex = index),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(suite.name, style: AppTypography.headline),
                        const SizedBox(height: 8),
                        if (suite.description.isNotEmpty)
                          Text(
                            suite.description,
                            style: AppTypography.body.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        const SizedBox(height: 20),
                        _InfoGrid(suite: suite),
                        if (suite.amenities.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          _BulletSection('Amenities', suite.amenities),
                        ],
                        if (suite.houseRules.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          _BulletSection('House Rules', suite.houseRules),
                        ],
                        const SizedBox(height: 22),
                        Text('Availability', style: AppTypography.title),
                        const SizedBox(height: 12),
                        calendarAsync.when(
                          loading: () =>
                              const Center(child: CupertinoActivityIndicator()),
                          error: (error, stackTrace) {
                            log401UiTrace(
                              'GuestSuiteDetailScreen.calendar',
                              error,
                              stackTrace: stackTrace,
                            );
                            return Text(
                              'Unable to load availability.',
                              style: AppTypography.bodySm.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            );
                          },
                          data: (calendar) => _AvailabilityCalendar(
                            month: DateTime.now(),
                            calendar: calendar,
                          ),
                        ),
                        const SizedBox(height: 22),
                        const BuildingRulesSection(),
                      ],
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: CupertinoButton.filled(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  onPressed: suite.available && access.canUseGuestSuite
                      ? () => context.push(
                          RoutePaths.guestSuiteReservePath(suite.id),
                        )
                      : null,
                  child: const Text('Reserve Suite'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoGallery extends StatelessWidget {
  const _PhotoGallery({
    required this.photos,
    required this.pageController,
    required this.index,
    required this.onChanged,
  });

  final List<String> photos;
  final PageController pageController;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) {
      return const GuestSuitePhoto(url: '', height: 300);
    }
    return SizedBox(
      height: 300,
      child: Stack(
        children: [
          PageView.builder(
            controller: pageController,
            itemCount: photos.length,
            onPageChanged: onChanged,
            itemBuilder: (context, pageIndex) =>
                GuestSuitePhoto(url: photos[pageIndex], height: 300),
          ),
          if (photos.length > 1)
            Positioned(
              bottom: 14,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < photos.length; i++)
                    Container(
                      width: i == index ? 18 : 7,
                      height: 7,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: CupertinoColors.white.withValues(
                          alpha: i == index ? 0.95 : 0.55,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoGrid extends StatelessWidget {
  const _InfoGrid({required this.suite});

  final GuestSuite suite;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _InfoTile(
          icon: CupertinoIcons.person_2_fill,
          label: 'Capacity',
          value: '${suite.capacity} guests',
        ),
        _InfoTile(
          icon: CupertinoIcons.bed_double_fill,
          label: 'Bedrooms',
          value: '${suite.bedrooms}',
        ),
        _InfoTile(
          icon: CupertinoIcons.drop_fill,
          label: 'Bathrooms',
          value: '${suite.bathrooms}',
        ),
        _InfoTile(
          icon: CupertinoIcons.money_dollar_circle_fill,
          label: 'Nightly rate',
          value: '${formatGuestSuiteMoney(suite.nightlyRate)}/night',
        ),
        _InfoTile(
          icon: CupertinoIcons.sparkles,
          label: 'Cleaning fee',
          value: formatGuestSuiteMoney(suite.cleaningFee),
        ),
        _InfoTile(
          icon: CupertinoIcons.shield_fill,
          label: 'Security deposit',
          value: formatGuestSuiteMoney(suite.securityDeposit),
        ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 156,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(height: 8),
            Text(
              label,
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            Text(value, style: AppTypography.label),
          ],
        ),
      ),
    );
  }
}

class _BulletSection extends StatelessWidget {
  const _BulletSection(this.title, this.items);

  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.title),
        const SizedBox(height: 10),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.check_mark_circled_solid,
                  size: 18,
                  color: AppColors.success,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(item, style: AppTypography.bodySm)),
              ],
            ),
          ),
      ],
    );
  }
}

class _AvailabilityCalendar extends StatelessWidget {
  const _AvailabilityCalendar({required this.month, required this.calendar});

  final DateTime month;
  final GuestSuiteCalendarMonth calendar;

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final startWeekday = firstDay.weekday % 7;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < startWeekday; i++)
            const SizedBox(width: 38, height: 38),
          for (var day = 1; day <= daysInMonth; day++)
            _DayCell(
              day: day,
              reserved: calendar.isReserved(
                DateTime(month.year, month.month, day),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.reserved});

  final int day;
  final bool reserved;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: reserved
            ? AppColors.warning.withValues(alpha: 0.14)
            : AppColors.success.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$day',
        style: AppTypography.caption.copyWith(
          color: reserved ? AppColors.warning : AppColors.success,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
