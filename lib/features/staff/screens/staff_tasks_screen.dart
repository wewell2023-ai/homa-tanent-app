import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/tab_shell_padding.dart';
import '../models/staff_task.dart';
import '../providers/staff_providers.dart';

class StaffTasksScreen extends ConsumerWidget {
  const StaffTasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(staffTasksBundleProvider);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      navigationBar: const CupertinoNavigationBar(middle: Text('Tasks')),
      child: SafeArea(
        child: tasksAsync.when(
          loading: () => const LoadingIndicator(variant: LoadingVariant.skeletonList),
          error: (error, _) => ErrorState(
            message: error.toString(),
            onRetry: () => ref.invalidate(staffTasksBundleProvider),
          ),
          data: (bundle) => CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              CupertinoSliverRefreshControl(
                onRefresh: () async {
                  ref.invalidate(staffTasksBundleProvider);
                  await ref.read(staffTasksBundleProvider.future);
                },
              ),
              SliverPadding(
                padding: TabShellPadding.scroll(
                  context,
                  base: const EdgeInsets.all(AppSpacing.lg),
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _Section(
                      title: 'Assigned work orders',
                      tasks: bundle.workOrders,
                      emptyLabel: 'No assigned work orders',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _Section(
                      title: 'Assigned maintenance requests',
                      tasks: bundle.maintenance,
                      emptyLabel: 'No assigned maintenance requests',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _Section(
                      title: 'Assigned inspections',
                      tasks: bundle.inspections,
                      emptyLabel: 'No assigned inspections',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _Section(
                      title: 'Assigned compliance tasks',
                      tasks: bundle.compliance,
                      emptyLabel: 'No assigned compliance tasks',
                    ),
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
  const _Section({
    required this.title,
    required this.tasks,
    required this.emptyLabel,
  });

  final String title;
  final List<StaffTask> tasks;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.title),
        const SizedBox(height: AppSpacing.sm),
        if (tasks.isEmpty)
          Text(emptyLabel, style: AppTypography.body.copyWith(color: AppColors.textSecondary))
        else
          ...tasks.map((task) => _TaskTile(task: task)),
      ],
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({required this.task});

  final StaffTask task;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: () => context.push(RoutePaths.staffTaskDetail(task.kind.value, task.id)),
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
              Text(task.title, style: AppTypography.label),
              if (task.status != null)
                Text(
                  '${task.kind.label} · ${task.status}',
                  style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                ),
              if (task.isOverdue)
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
