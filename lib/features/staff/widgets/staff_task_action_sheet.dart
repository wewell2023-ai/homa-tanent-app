import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/staff_task.dart';
import '../providers/staff_action_providers.dart';
import '../utils/staff_task_action_rules.dart';

Future<void> showStaffTaskActionSheet(
  BuildContext context,
  WidgetRef ref, {
  required StaffTask task,
  required ({StaffTaskKind kind, String id}) detailKey,
}) async {
  final actions = staffActionsForTask(task);
  if (actions.isEmpty) return;

  await showCupertinoModalPopup<void>(
    context: context,
    builder: (context) => CupertinoActionSheet(
      title: const Text('Update task'),
      actions: [
        for (final action in actions)
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              ref
                  .read(staffTaskActionControllerProvider(detailKey).notifier)
                  .apply(action);
            },
            child: Text(action.label),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
    ),
  );
}
