import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/tab_shell_padding.dart';
import '../analytics/staff_analytics.dart';
import '../models/staff_my_day.dart';
import '../services/staff_my_day_service.dart';

class StaffMyDayScreen extends ConsumerStatefulWidget {
  const StaffMyDayScreen({super.key, this.initialSection});

  final String? initialSection;

  @override
  ConsumerState<StaffMyDayScreen> createState() => _StaffMyDayScreenState();
}

class _StaffMyDayScreenState extends ConsumerState<StaffMyDayScreen> {
  @override
  void initState() {
    super.initState();
    StaffAnalytics.myDayOpened();
  }

  @override
  Widget build(BuildContext context) {
    final myDayAsync = ref.watch(staffMyDayProvider);

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('My day')),
      child: SafeArea(
        child: myDayAsync.when(
          loading: () => const LoadingIndicator(variant: LoadingVariant.skeletonList),
          error: (error, _) => ErrorState(
            message: error.toString(),
            onRetry: () => ref.invalidate(staffMyDayProvider),
          ),
          data: (myDay) => CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              CupertinoSliverRefreshControl(
                onRefresh: () async {
                  ref.invalidate(staffMyDayProvider);
                  await ref.read(staffMyDayProvider.future);
                },
              ),
              SliverPadding(
                padding: TabShellPadding.scroll(
                  context,
                  base: const EdgeInsets.all(AppSpacing.lg),
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    if (myDay.highPriority.isNotEmpty) ...[
                      Text('High priority', style: AppTypography.title),
                      const SizedBox(height: AppSpacing.sm),
                      ...myDay.highPriority.map((item) => _DayTile(item: item)),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    _Section(title: 'Today', items: myDay.today),
                    const SizedBox(height: AppSpacing.lg),
                    _Section(title: 'Overdue', items: myDay.overdue),
                    const SizedBox(height: AppSpacing.lg),
                    _Section(title: 'Upcoming', items: myDay.upcoming),
                    if (myDay.scheduledInspections.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _Section(
                        title: 'Scheduled inspections',
                        items: myDay.scheduledInspections,
                      ),
                    ],
                    if (myDay.complianceItems.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _Section(
                        title: 'Compliance',
                        items: myDay.complianceItems,
                      ),
                    ],
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.items});

  final String title;
  final List<StaffDayItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.title),
        const SizedBox(height: AppSpacing.sm),
        if (items.isEmpty)
          Text(
            'Nothing in this section',
            style: AppTypography.body.copyWith(color: AppColors.textSecondary),
          )
        else
          ...items.map((item) => _DayTile(item: item)),
      ],
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.item});

  final StaffDayItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: () => context.push(
          RoutePaths.staffTaskDetail(item.kind.value, item.id),
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.title, style: AppTypography.label),
              Text(
                '${item.kind.label}${item.priority != null ? ' · ${item.priority}' : ''}',
                style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
              ),
              if (item.isOverdue)
                Text(
                  'Overdue',
                  style: AppTypography.caption.copyWith(color: AppColors.error),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
