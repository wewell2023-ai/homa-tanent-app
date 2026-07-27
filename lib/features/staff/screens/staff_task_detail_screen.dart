import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../analytics/staff_analytics.dart';
import '../models/staff_task.dart';
import '../providers/staff_action_providers.dart';
import '../utils/staff_task_action_rules.dart';
import '../widgets/staff_task_action_sheet.dart';
import '../widgets/staff_task_detail_body.dart';

class StaffTaskDetailScreen extends ConsumerStatefulWidget {
  const StaffTaskDetailScreen({
    super.key,
    required this.kind,
    required this.taskId,
  });

  final StaffTaskKind kind;
  final String taskId;

  @override
  ConsumerState<StaffTaskDetailScreen> createState() => _StaffTaskDetailScreenState();
}

class _StaffTaskDetailScreenState extends ConsumerState<StaffTaskDetailScreen> {
  ({StaffTaskKind kind, String id}) get _detailKey =>
      (kind: widget.kind, id: widget.taskId);

  @override
  void initState() {
    super.initState();
    StaffAnalytics.taskOpened(taskType: widget.kind.value, taskId: widget.taskId);
    if (widget.kind == StaffTaskKind.inspection) {
      StaffAnalytics.inspectionOpened(widget.taskId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final taskAsync = ref.watch(staffTaskActionControllerProvider(_detailKey));
    final isMutating = taskAsync.isLoading && taskAsync.hasValue;

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.kind.label),
        trailing: taskAsync.maybeWhen(
          data: (task) {
            if (task == null || staffActionsForTask(task).isEmpty) {
              return null;
            }
            return CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: isMutating
                  ? null
                  : () => showStaffTaskActionSheet(
                        context,
                        ref,
                        task: task,
                        detailKey: _detailKey,
                      ),
              child: Text(
                'Actions',
                style: AppTypography.label.copyWith(color: AppColors.primary),
              ),
            );
          },
          orElse: () => null,
        ),
      ),
      child: SafeArea(
        child: Stack(
          children: [
            taskAsync.when(
              loading: () =>
                  const LoadingIndicator(variant: LoadingVariant.skeletonPage),
              error: (error, _) => ErrorState(
                message: error.toString(),
                onRetry: () =>
                    ref.invalidate(staffTaskActionControllerProvider(_detailKey)),
              ),
              data: (task) {
                if (task == null) {
                  return const Center(child: Text('Task not found'));
                }
                return StaffTaskDetailBody(task: task);
              },
            ),
            if (isMutating)
              const ColoredBox(
                color: Color(0x33FFFFFF),
                child: Center(child: LoadingIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}
