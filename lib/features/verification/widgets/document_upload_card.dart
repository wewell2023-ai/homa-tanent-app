import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/capture/document_capture_provider.dart';
import '../../verification/controllers/verification_controller.dart';
import '../../verification/models/verification_document.dart';

enum _DocumentCardDisplay { empty, localReady, uploading, uploaded }

class DocumentUploadCard extends ConsumerStatefulWidget {
  final String label;
  final String category;

  const DocumentUploadCard({
    super.key,
    required this.label,
    required this.category,
  });

  @override
  ConsumerState<DocumentUploadCard> createState() => _DocumentUploadCardState();
}

class _DocumentUploadCardState extends ConsumerState<DocumentUploadCard> {
  bool _picking = false;
  String? _error;

  Future<void> _pickDocument() async {
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final capture = ref.read(documentCaptureServiceProvider);
      final choice = await showCupertinoModalPopup<String?>(
        context: context,
        builder: (_) => CupertinoActionSheet(
          actions: [
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(context).pop('camera'),
              child: const Text('Take photo'),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(context).pop('picker'),
              child: const Text('Choose file'),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(context).pop(null),
            child: const Text('Cancel'),
          ),
        ),
      );

      if (choice == null) return;

      final path = choice == 'camera'
          ? await capture.captureImage(purpose: widget.category)
          : await capture.pickImageFromDevice(purpose: widget.category);

      if (path == null || path.isEmpty) return;
      if (VerificationDocumentModel.isHttpUrl(path)) {
        setState(() {
          _error = 'Please select a file from your device.';
        });
        return;
      }

      final fileName = path.split(Platform.pathSeparator).last;
      final doc = VerificationDocumentModel(
        localPath: path,
        category: widget.category,
        fileName: fileName.isNotEmpty ? fileName : widget.label,
      );
      ref.read(verificationControllerProvider.notifier).setDocument(doc);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  _DocumentCardDisplay _displayFor(VerificationDocumentModel? doc) {
    if (doc == null) return _DocumentCardDisplay.empty;
    if (doc.uploadStatus == UploadStatus.uploaded ||
        (doc.id != null && doc.hasRemotePreview)) {
      return _DocumentCardDisplay.uploaded;
    }
    if (_picking || doc.uploadStatus == UploadStatus.uploading) {
      return _DocumentCardDisplay.uploading;
    }
    if (doc.hasLocalFile) return _DocumentCardDisplay.localReady;
    if (doc.hasRemotePreview) return _DocumentCardDisplay.uploaded;
    return _DocumentCardDisplay.empty;
  }

  Widget _thumbnail(VerificationDocumentModel? doc, _DocumentCardDisplay display) {
    const size = 48.0;

    if (display == _DocumentCardDisplay.uploaded &&
        doc != null &&
        doc.hasRemotePreview) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          doc.remoteUrl!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Icon(CupertinoIcons.doc_text),
        ),
      );
    }

    if (display == _DocumentCardDisplay.localReady &&
        doc != null &&
        doc.hasLocalFile &&
        File(doc.localPath).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          File(doc.localPath),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Icon(CupertinoIcons.doc_text),
        ),
      );
    }

    return Icon(
      display == _DocumentCardDisplay.empty
          ? CupertinoIcons.cloud_upload
          : CupertinoIcons.doc_text,
      size: size,
      color: display == _DocumentCardDisplay.empty
          ? CupertinoColors.activeBlue
          : CupertinoColors.systemGrey,
    );
  }

  @override
  Widget build(BuildContext context) {
    final controllerState = ref.watch(verificationControllerProvider);
    final matches = controllerState.documents
        .where((d) => d.category == widget.category)
        .toList();
    final doc = matches.isNotEmpty ? matches.first : null;
    final display = _displayFor(doc);

    return CupertinoButton(
      padding: const EdgeInsets.all(12),
      color: CupertinoColors.systemGrey6,
      onPressed: display == _DocumentCardDisplay.uploading ? null : _pickDocument,
      child: Row(
        children: [
          _thumbnail(doc, display),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: CupertinoColors.label,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  switch (display) {
                    _DocumentCardDisplay.empty => 'Tap to upload',
                    _DocumentCardDisplay.uploading => 'Uploading…',
                    _DocumentCardDisplay.localReady =>
                      doc?.fileName ?? 'Ready',
                    _DocumentCardDisplay.uploaded =>
                      doc?.fileName ?? 'Uploaded',
                  },
                  style: const TextStyle(
                    fontSize: 13,
                    color: CupertinoColors.systemGrey,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (display == _DocumentCardDisplay.uploading)
            const CupertinoActivityIndicator()
          else if (display == _DocumentCardDisplay.localReady) ...[
            const Icon(
              CupertinoIcons.check_mark_circled_solid,
              color: CupertinoColors.activeGreen,
            ),
            const SizedBox(width: 4),
            const Text('Ready'),
          ] else if (display == _DocumentCardDisplay.uploaded) ...[
            const Icon(
              CupertinoIcons.checkmark_seal_fill,
              color: CupertinoColors.activeGreen,
            ),
            const SizedBox(width: 4),
            const Text('Uploaded'),
          ],
          if (doc != null && doc.needsReplacement) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: CupertinoColors.systemYellow,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Needs update',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(width: 8),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _pickDocument,
              child: const Text('Retry'),
            ),
          ],
        ],
      ),
    );
  }
}
