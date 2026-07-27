import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:building_management_app/design_system/design_tokens.dart';
import '../../../services/capture/document_capture_provider.dart';
import 'document_capture_modal.dart';

class RolePickerSheet extends ConsumerStatefulWidget {
  final String unitNumber;
  const RolePickerSheet({Key? key, required this.unitNumber}) : super(key: key);

  @override
  ConsumerState<RolePickerSheet> createState() => _RolePickerSheetState();
}

class _RolePickerSheetState extends ConsumerState<RolePickerSheet> {
  String _selectedRole = 'Resident';
  bool _loading = false;

  List<String> roles = ['Owner', 'Tenant', 'Resident'];

  void _startCapture() async {
    final result = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (_) => DocumentCaptureModal(docType: _selectedRole),
    );

    if (!mounted) return;

    if (result == true) {
      // Show confirmation dialog while this State is still mounted,
      // then pop the dialog and the sheet using the dialog's context.
      showCupertinoDialog(
        context: context,
        builder: (dialogContext) => CupertinoAlertDialog(
          title: const Text('Ready to submit'),
          content: const Text('Documents captured — ready to submit'),
          actions: [
            CupertinoDialogAction(
              child: const Text('OK'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(dialogContext).pop();
              },
            ),
          ],
        ),
      );
    }
  }

  void _startUpload() async {
    setState(() => _loading = true);
    final capture = ref.read(documentCaptureServiceProvider);
    try {
      final path = await capture.pickImageFromDevice(purpose: _selectedRole);
      if (!mounted) return;
      if (path != null) {
        final analysis = await capture.analyzeImage(path);
        if (!mounted) return;
        // Show confirmation dialog first (while this State is still mounted),
        // then pop the dialog and the sheet from the dialog's context to avoid
        // using a disposed State.context after the sheet is removed.
        showCupertinoDialog(
          context: context,
          builder: (dialogContext) => CupertinoAlertDialog(
            title: const Text('Upload complete'),
            content: Text(
              'OCR: ${(analysis.ocrConfidence * 100).toStringAsFixed(0)}% · Face: ${(analysis.faceMatchConfidence * 100).toStringAsFixed(0)}%',
            ),
            actions: [
              CupertinoDialogAction(
                child: const Text('OK'),
                onPressed: () {
                  // First pop the dialog, then pop the underlying sheet.
                  Navigator.of(dialogContext).pop();
                  Navigator.of(dialogContext).pop();
                },
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: CupertinoColors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.modal),
        ),
      ),
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                height: 4,
                width: 56,
                decoration: BoxDecoration(
                  color: AppColors.neutral300,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
            Text('Claim ${widget.unitNumber}', style: AppTypography.h2),
            const SizedBox(height: AppSpacing.small),
            CupertinoSegmentedControl<String>(
              groupValue: _selectedRole,
              children: Map.fromEntries(
                roles.map(
                  (r) => MapEntry(
                    r,
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Text(r),
                    ),
                  ),
                ),
              ),
              onValueChanged: (v) => setState(() => _selectedRole = v),
            ),
            const SizedBox(height: AppSpacing.medium),
            Text(
              'Required documents',
              style: AppTypography.small.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppSpacing.xsmall),
            if (_selectedRole == 'Owner') ...[
              Text('• Government ID', style: AppTypography.body),
              Text(
                '• Property title or tax statement',
                style: AppTypography.body,
              ),
            ] else if (_selectedRole == 'Tenant') ...[
              Text('• Government ID', style: AppTypography.body),
              Text('• Lease agreement', style: AppTypography.body),
            ] else ...[
              Text('• Government ID', style: AppTypography.body),
            ],
            const SizedBox(height: AppSpacing.large),
            Row(
              children: [
                Expanded(
                  child: CupertinoButton(
                    color: AppColors.gold,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    onPressed: _startCapture,
                    child: const Text(
                      'Start capture',
                      style: TextStyle(color: CupertinoColors.white),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  onPressed: _loading ? null : _startUpload,
                  child: _loading
                      ? const CupertinoActivityIndicator()
                      : const Text('Upload'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.large),
          ],
        ),
      ),
    );
  }
}
