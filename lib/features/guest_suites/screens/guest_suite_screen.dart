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
import '../widgets/guest_suite_status.dart';

class GuestSuitesScreen extends ConsumerStatefulWidget {
  const GuestSuitesScreen({super.key});

  @override
  ConsumerState<GuestSuitesScreen> createState() => _GuestSuitesScreenState();
}

class _GuestSuitesScreenState extends ConsumerState<GuestSuitesScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  int _minCapacity = 0;
  int _maxPrice = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<GuestSuite> _filterSuites(List<GuestSuite> suites) {
    return suites.where((suite) {
      final matchesQuery =
          _query.isEmpty ||
          suite.name.toLowerCase().contains(_query) ||
          suite.description.toLowerCase().contains(_query);
      final matchesCapacity =
          _minCapacity == 0 || suite.capacity >= _minCapacity;
      final matchesPrice = _maxPrice == 0 || suite.nightlyRate <= _maxPrice;
      return matchesQuery && matchesCapacity && matchesPrice;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authProvider).resident;
    final access = PropertyAccess.fromSession(session: session);
    if (!access.canUseGuestSuite) {
      return const CupertinoPageScaffold(
        backgroundColor: AppColors.background,
        navigationBar: CupertinoNavigationBar(middle: Text('Guest Suites')),
        child: SafeArea(
          child: EmptyState(
            title: 'Guest suites unavailable',
            message:
                'Your building has not enabled guest suite reservations for this occupancy.',
            icon: CupertinoIcons.bed_double,
          ),
        ),
      );
    }

    final suitesAsync = ref.watch(guestSuitesProvider);
    final reservationsAsync = ref.watch(guestSuiteReservationsProvider);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      navigationBar: const CupertinoNavigationBar(middle: Text('Guest Suites')),
      child: SafeArea(
        child: suitesAsync.when(
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (error, stackTrace) {
            log401UiTrace(
              'GuestSuiteScreen.suites',
              error,
              stackTrace: stackTrace,
            );
            return const EmptyState(
              title: 'Unable to load guest suites',
              message: 'Please try again shortly.',
              icon: CupertinoIcons.exclamationmark_triangle,
            );
          },
          data: (suites) {
            final filtered = _filterSuites(suites);
            final reservations =
                reservationsAsync.valueOrNull ??
                const <GuestSuiteReservation>[];
            final activeReservation = primaryGuestSuiteReservation(
              reservations,
            );
            final heroImage =
                suites.isNotEmpty && suites.first.photoUrl.isNotEmpty
                ? suites.first.photoUrl
                : '';

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              children: [
                if (heroImage.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: SizedBox(
                      height: 180,
                      child: GuestSuitePhoto(url: heroImage),
                    ),
                  ),
                if (heroImage.isNotEmpty) const SizedBox(height: AppSpacing.lg),
                const GuestSuiteSectionHeader(title: 'Available Suites'),
                const SizedBox(height: 12),
                CupertinoSearchTextField(
                  controller: _searchController,
                  placeholder: 'Search suites',
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _FilterPicker(
                        label: 'Capacity',
                        value: _minCapacity == 0 ? 'Any' : '$_minCapacity+',
                        options: const ['Any', '2+', '4+', '6+'],
                        onSelected: (value) {
                          setState(() {
                            _minCapacity = switch (value) {
                              '2+' => 2,
                              '4+' => 4,
                              '6+' => 6,
                              _ => 0,
                            };
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FilterPicker(
                        label: 'Max price',
                        value: _maxPrice == 0 ? 'Any' : '\$$_maxPrice',
                        options: const ['Any', '\$150', '\$250', '\$400'],
                        onSelected: (value) {
                          setState(() {
                            _maxPrice = switch (value) {
                              '\$150' => 150,
                              '\$250' => 250,
                              '\$400' => 400,
                              _ => 0,
                            };
                          });
                        },
                      ),
                    ),
                  ],
                ),
                if (activeReservation != null) ...[
                  const SizedBox(height: AppSpacing.xl),
                  const GuestSuiteSectionHeader(title: 'Upcoming Reservation'),
                  const SizedBox(height: 12),
                  GuestSuitePremiumCard(
                    reservation: activeReservation,
                    onTap: () => context.push(
                      RoutePaths.guestSuiteReservationDetailPath(
                        activeReservation.id,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                if (suites.isEmpty)
                  const _NoSuitesState()
                else if (filtered.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      'No suites match your filters.',
                      style: AppTypography.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                else
                  for (final suite in filtered)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: GuestSuiteListCard(suite: suite),
                    ),
                const SizedBox(height: AppSpacing.xl),
                const BuildingRulesSection(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FilterPicker extends StatelessWidget {
  const _FilterPicker({
    required this.label,
    required this.value,
    required this.options,
    required this.onSelected,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () {
              showCupertinoModalPopup<void>(
                context: context,
                builder: (context) => CupertinoActionSheet(
                  title: Text(label),
                  actions: [
                    for (final option in options)
                      CupertinoActionSheetAction(
                        onPressed: () {
                          Navigator.of(context).pop();
                          onSelected(option);
                        },
                        child: Text(option),
                      ),
                  ],
                  cancelButton: CupertinoActionSheetAction(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
              );
            },
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: AppTypography.label.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoSuitesState extends ConsumerWidget {
  const _NoSuitesState();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            'No suites available right now.',
            style: AppTypography.body.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const BuildingRulesSection(),
      ],
    );
  }
}

// Backward-compatible alias for existing imports.
typedef GuestSuiteScreen = GuestSuitesScreen;
