import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../models/staff_task.dart';
import 'staff_photo_picker_sheet.dart';

class StaffPhotosSection extends ConsumerWidget {
  const StaffPhotosSection({
    super.key,
    required this.kind,
    required this.taskId,
  });

  final StaffTaskKind kind;
  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photosAsync =
        ref.watch(staffPhotosForTaskProvider((kind: kind, id: taskId)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Field photos', style: AppTypography.label),
            const Spacer(),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => showStaffPhotoPicker(
                context: context,
                ref: ref,
                kind: kind,
                taskId: taskId,
              ),
              child: Text(
                'Add photo',
                style: AppTypography.caption.copyWith(color: AppColors.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        photosAsync.when(
          loading: () => const CupertinoActivityIndicator(),
          error: (e, _) => Text(e.toString()),
          data: (photos) {
            if (photos.isEmpty) {
              return Text(
                'Before, during, after, and evidence photos appear here.',
                style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
              );
            }
            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: photos.map((photo) {
                return Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        File(photo.localPath),
                        width: 88,
                        height: 88,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(photo.phase.label, style: AppTypography.caption),
                    if (photo.uploadState.name != 'uploaded')
                      Text(
                        photo.uploadState.name,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.warning,
                        ),
                      ),
                  ],
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
