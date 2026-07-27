import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/operational_bottom_sheet.dart';
import '../analytics/staff_analytics.dart';
import '../models/staff_local_photo.dart';
import '../models/staff_photo_phase.dart';
import '../models/staff_task.dart';
import '../services/staff_photo_service.dart';

Future<void> showStaffPhotoPicker({
  required BuildContext context,
  required WidgetRef ref,
  required StaffTaskKind kind,
  required String taskId,
}) async {
  StaffPhotoPhase? selectedPhase;

  await showCupertinoModalPopup<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setModalState) => CupertinoActionSheet(
        title: const Text('Add field photo'),
        message: const Text('Choose photo type'),
        actions: [
          for (final phase in StaffPhotoPhase.values)
            CupertinoActionSheetAction(
              onPressed: () {
                selectedPhase = phase;
                Navigator.pop(context);
              },
              child: Text(
                phase == selectedPhase ? '${phase.label} ✓' : phase.label,
              ),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    ),
  );

  if (selectedPhase == null || !context.mounted) return;

  await showOperationalActionSheet(
    context: context,
    title: 'Capture or upload',
    actions: [
      OperationalSheetAction(
        label: 'Take photo',
        onPressed: () => _pickAndUpload(
          context: context,
          ref: ref,
          kind: kind,
          taskId: taskId,
          phase: selectedPhase!,
          source: ImageSource.camera,
        ),
      ),
      OperationalSheetAction(
        label: 'Choose from gallery',
        onPressed: () => _pickAndUpload(
          context: context,
          ref: ref,
          kind: kind,
          taskId: taskId,
          phase: selectedPhase!,
          source: ImageSource.gallery,
        ),
      ),
    ],
  );
}

Future<void> _pickAndUpload({
  required BuildContext context,
  required WidgetRef ref,
  required StaffTaskKind kind,
  required String taskId,
  required StaffPhotoPhase phase,
  required ImageSource source,
}) async {
  final picker = ImagePicker();
  try {
    final file = await picker.pickImage(
      source: source,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 85,
    );
    if (file == null || !context.mounted) return;

    final service = ref.read(staffPhotoServiceProvider);
    final staged = await service.stagePhoto(
      kind: kind,
      taskId: taskId,
      phase: phase,
      file: file,
    );
    StaffAnalytics.photoCaptured(
      taskType: kind.value,
      taskId: taskId,
      phase: phase.value,
    );

    if (!context.mounted) return;
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Upload photo?'),
        content: Column(
          children: [
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(staged.localPath),
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('${phase.label} · ${kind.label}'),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Upload'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    await showCupertinoDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _UploadProgressDialog(
        onUpload: (onProgress) => service.uploadStaged(
          staged,
          onProgress: onProgress,
        ),
      ),
    );

    StaffAnalytics.photoUploaded(
      taskType: kind.value,
      taskId: taskId,
      phase: phase.value,
    );
    ref.invalidate(staffPhotosForTaskProvider((kind: kind, id: taskId)));
  } catch (e) {
    if (!context.mounted) return;
    await showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Upload failed'),
        content: Text(e.toString()),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

final staffPhotosForTaskProvider = FutureProvider.autoDispose
    .family<List<StaffLocalPhoto>, ({StaffTaskKind kind, String id})>((ref, args) {
  return ref
      .read(staffPhotoServiceProvider)
      .photosForTask(args.kind, args.id);
});

class _UploadProgressDialog extends StatefulWidget {
  const _UploadProgressDialog({required this.onUpload});

  final Future<StaffLocalPhoto> Function(void Function(double) onProgress) onUpload;

  @override
  State<_UploadProgressDialog> createState() => _UploadProgressDialogState();
}

class _UploadProgressDialogState extends State<_UploadProgressDialog> {
  var _progress = 0.0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    try {
      await widget.onUpload((p) {
        if (mounted) setState(() => _progress = p);
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('Uploading'),
      content: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.md),
        child: _error != null
            ? Text(_error!)
            : Column(
                children: [
                  CupertinoActivityIndicator(radius: 14),
                  const SizedBox(height: AppSpacing.sm),
                  Text('${(_progress * 100).round()}%'),
                ],
              ),
      ),
    );
  }
}
