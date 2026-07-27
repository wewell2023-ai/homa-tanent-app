import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/operational_bottom_sheet.dart';
import '../services/lost_found_service.dart';

const _maxPhotos = 5;

class LostFoundFormScreen extends ConsumerStatefulWidget {
  const LostFoundFormScreen({required this.itemState, super.key});

  final String itemState;

  @override
  ConsumerState<LostFoundFormScreen> createState() =>
      _LostFoundFormScreenState();
}

class _LostFoundFormScreenState extends ConsumerState<LostFoundFormScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  final _color = TextEditingController();
  final _picker = ImagePicker();
  final List<XFile> _photos = [];
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    _color.dispose();
    super.dispose();
  }

  Future<void> _showPhotoOptions() async {
    if (_photos.length >= _maxPhotos) return;

    await showOperationalActionSheet(
      context: context,
      title: 'Add photo',
      message: 'Take a photo or choose from your gallery.',
      actions: [
        OperationalSheetAction(
          label: 'Take photo',
          onPressed: () => _pickPhoto(ImageSource.camera),
        ),
        OperationalSheetAction(
          label: 'Upload photo',
          onPressed: () => _pickPhoto(ImageSource.gallery),
        ),
      ],
    );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 85,
    );
    if (file == null || !mounted) return;
    setState(() => _photos.add(file));
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final service = ref.read(lostFoundServiceProvider);
      final photoIds = <String>[];
      for (final photo in _photos) {
        photoIds.add(await service.uploadPhoto(photo));
      }

      await service.createItem({
        'item_state': widget.itemState,
        'item_type': 'other',
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'location': _location.text.trim(),
        if (_color.text.trim().isNotEmpty) 'color': _color.text.trim(),
        if (photoIds.isNotEmpty) 'photo_document_ids': photoIds,
      });
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.itemState == 'lost' ? 'lost item' : 'found item';

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(middle: Text('Report $label')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            CupertinoTextField(controller: _title, placeholder: 'Title'),
            const SizedBox(height: AppSpacing.sm),
            CupertinoTextField(
              controller: _description,
              placeholder: 'Description',
              maxLines: 4,
            ),
            const SizedBox(height: AppSpacing.sm),
            CupertinoTextField(controller: _location, placeholder: 'Location'),
            const SizedBox(height: AppSpacing.sm),
            CupertinoTextField(
              controller: _color,
              placeholder: 'Color (optional)',
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                ..._photos.asMap().entries.map((entry) {
                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(entry.value.path),
                          width: 88,
                          height: 88,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: CupertinoButton(
                          padding: EdgeInsets.zero,
                          minSize: 24,
                          onPressed: () =>
                              setState(() => _photos.removeAt(entry.key)),
                          child: const Icon(
                            CupertinoIcons.xmark_circle_fill,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  );
                }),
                if (_photos.length < _maxPhotos)
                  CupertinoButton(
                    onPressed: _showPhotoOptions,
                    child: const Text('Add photo'),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            CupertinoButton.filled(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Submit report'),
            ),
          ],
        ),
      ),
    );
  }
}
