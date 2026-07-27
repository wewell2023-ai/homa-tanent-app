import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/tab_shell_padding.dart';
import '../providers/staff_providers.dart';
import '../services/staff_shift_service.dart';
import '../widgets/role_switcher.dart';
import '../widgets/staff_dashboard_cards.dart';
import '../widgets/staff_presence_banner.dart';
import '../widgets/staff_quick_actions.dart';

class StaffHomeScreen extends ConsumerStatefulWidget {
  const StaffHomeScreen({super.key});

  @override
  ConsumerState<StaffHomeScreen> createState() => _StaffHomeScreenState();
}

class _StaffHomeScreenState extends ConsumerState<StaffHomeScreen> {
  @override
  Widget build(BuildContext context) {
    final dashboardAsync = ref.watch(staffDashboardProvider);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Staff Dashboard'),
      ),
      child: SafeArea(
        bottom: false,
        child: dashboardAsync.when(
          loading: () => const LoadingIndicator(variant: LoadingVariant.skeletonPage),
          error: (error, _) => ErrorState(
            message: error.toString(),
            onRetry: () => ref.invalidate(staffDashboardProvider),
          ),
          data: (dashboard) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(staffDashboardProvider);
              await ref.read(staffDashboardProvider.future);
            },
            child: ListView(
              padding: TabShellPadding.scroll(
                context,
                base: const EdgeInsets.all(AppSpacing.lg),
              ),
              children: [
                const RoleSwitcher(),
                const SizedBox(height: AppSpacing.md),
                const StaffPresenceBanner(),
                const SizedBox(height: AppSpacing.lg),
                StaffQuickActions(
                  onStartShift: () =>
                      ref.read(staffShiftProvider.notifier).startShift(),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('Today', style: AppTypography.title),
                const SizedBox(height: AppSpacing.md),
                StaffDashboardCard(
                  title: 'My day',
                  value: '${dashboard.assignedTasks}',
                  icon: CupertinoIcons.sun_max_fill,
                  onTap: () => context.push(RoutePaths.staffMyDay),
                ),
                const SizedBox(height: AppSpacing.sm),
                StaffDashboardCard(
                  title: 'Preventive maintenance',
                  value: '${dashboard.assignedMaintenanceTasks}',
                  icon: CupertinoIcons.calendar,
                  onTap: () => context.push(RoutePaths.staffPreventiveMaintenance),
                ),
                const SizedBox(height: AppSpacing.sm),
                StaffDashboardCard(
                  title: 'All tasks',
                  value: '${dashboard.assignedTasks}',
                  icon: CupertinoIcons.checkmark_square,
                  onTap: () => context.push(RoutePaths.staffTasks),
                ),
                const SizedBox(height: AppSpacing.sm),
                StaffDashboardCard(
                  title: 'Open work orders',
                  value: '${dashboard.openWorkOrders}',
                  icon: CupertinoIcons.wrench,
                  onTap: () => context.push(RoutePaths.staffTasks),
                ),
                const SizedBox(height: AppSpacing.sm),
                StaffDashboardCard(
                  title: 'Overdue work orders',
                  value: '${dashboard.overdueWorkOrders}',
                  icon: CupertinoIcons.exclamationmark_triangle,
                  onTap: () => context.push(RoutePaths.staffTasks),
                ),
                const SizedBox(height: AppSpacing.sm),
                StaffDashboardCard(
                  title: 'Pending inspections',
                  value: '${dashboard.pendingInspections}',
                  icon: CupertinoIcons.search,
                  onTap: () => context.push(RoutePaths.staffTasks),
                ),
                const SizedBox(height: AppSpacing.sm),
                StaffDashboardCard(
                  title: 'Unread messages',
                  value: '${dashboard.unreadMessages}',
                  icon: CupertinoIcons.chat_bubble_2,
                  onTap: () => context.go(RoutePaths.staffMessages),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cupertino-style pull to refresh wrapper.
class RefreshIndicator extends StatefulWidget {
  const RefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  State<RefreshIndicator> createState() => _RefreshIndicatorState();
}

class _RefreshIndicatorState extends State<RefreshIndicator> {
  var _refreshing = false;

  Future<void> _handleRefresh() async {
    setState(() => _refreshing = true);
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        CupertinoSliverRefreshControl(onRefresh: _handleRefresh),
        if (_refreshing)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: LoadingIndicator(),
            ),
          ),
        SliverToBoxAdapter(child: widget.child),
      ],
    );
  }
}
