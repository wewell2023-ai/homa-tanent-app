import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../models/staff_field_note.dart';
import '../models/staff_task.dart';
import '../services/staff_notes_service.dart';

final staffNotesForTaskProvider = FutureProvider.autoDispose
    .family<List<StaffFieldNote>, ({StaffTaskKind kind, String id})>((ref, args) {
  return ref.read(staffNotesServiceProvider).notesForTask(args.kind, args.id);
});

class StaffNotesSection extends ConsumerStatefulWidget {
  const StaffNotesSection({
    super.key,
    required this.kind,
    required this.taskId,
  });

  final StaffTaskKind kind;
  final String taskId;

  @override
  ConsumerState<StaffNotesSection> createState() => _StaffNotesSectionState();
}

class _StaffNotesSectionState extends ConsumerState<StaffNotesSection> {
  final _controller = TextEditingController();
  var _noteType = StaffNoteType.internal;
  var _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _addNote() async {
    final body = _controller.text.trim();
    if (body.isEmpty) return;
    setState(() => _saving = true);
    try {
      await ref.read(staffNotesServiceProvider).addNote(
            kind: widget.kind,
            taskId: widget.taskId,
            noteType: _noteType,
            body: body,
          );
      _controller.clear();
      ref.invalidate(staffNotesForTaskProvider((kind: widget.kind, id: widget.taskId)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notesAsync =
        ref.watch(staffNotesForTaskProvider((kind: widget.kind, id: widget.taskId)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Field notes', style: AppTypography.label),
        const SizedBox(height: AppSpacing.sm),
        CupertinoSlidingSegmentedControl<StaffNoteType>(
          groupValue: _noteType,
          children: {
            for (final type in StaffNoteType.values)
              type: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(type.label, style: AppTypography.caption),
              ),
          },
          onValueChanged: (value) {
            if (value != null) setState(() => _noteType = value);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        CupertinoTextField(
          controller: _controller,
          placeholder: 'Add a note…',
          maxLines: 3,
        ),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerRight,
          child: CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            color: AppColors.primary,
            onPressed: _saving ? null : _addNote,
            child: _saving
                ? const CupertinoActivityIndicator(color: AppColors.primaryForeground)
                : const Text('Save note'),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        notesAsync.when(
          loading: () => const CupertinoActivityIndicator(),
          error: (e, _) => Text(e.toString()),
          data: (notes) {
            if (notes.isEmpty) {
              return Text(
                'No notes yet',
                style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
              );
            }
            return Column(
              children: notes.map((note) => _NoteTile(note: note)).toList(),
            );
          },
        ),
      ],
    );
  }
}

class _NoteTile extends StatelessWidget {
  const _NoteTile({required this.note});

  final StaffFieldNote note;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(note.noteType.label, style: AppTypography.caption),
          const SizedBox(height: AppSpacing.xs),
          Text(note.body, style: AppTypography.body),
          const SizedBox(height: AppSpacing.xs),
          Text(
            note.synced ? 'Synced' : 'Pending sync · tap to edit',
            style: AppTypography.caption.copyWith(
              color: note.synced ? AppColors.textSecondary : AppColors.warning,
            ),
          ),
        ],
      ),
    );
  }
}
