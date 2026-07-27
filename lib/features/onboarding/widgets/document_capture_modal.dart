import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Colors;
import 'package:building_management_app/design_system/design_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/capture/document_capture_provider.dart';

class DocumentCaptureModal extends ConsumerWidget {
  final String docType;
  const DocumentCaptureModal({Key? key, required this.docType})
    : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capture = ref.watch(documentCaptureServiceProvider);

    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      decoration: BoxDecoration(
        color: CupertinoColors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.modal),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.small),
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
            const SizedBox(height: AppSpacing.large),
            Text('Capture $docType', style: AppTypography.h2),
            const SizedBox(height: AppSpacing.medium),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.neutral100,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.camera,
                        size: 72,
                        color: AppColors.neutral300,
                      ),
                      const SizedBox(height: AppSpacing.medium),
                      Text(
                        'Camera placeholder',
                        style: AppTypography.body.copyWith(
                          color: AppColors.blue500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.medium),
              child: Row(
                children: [
                  Expanded(
                    child: CupertinoButton(
                      color: AppColors.gold,
                      onPressed: () async {
                        final path = await capture.captureImage(
                          purpose: docType,
                        );
                        if (path != null) {
                          final analysis = await capture.analyzeImage(path);
                          Navigator.of(context).pop(true);
                          showCupertinoDialog(
                            context: context,
                            builder: (_) => CupertinoAlertDialog(
                              title: const Text('Capture complete'),
                              content: Text(
                                'OCR: ${(analysis.ocrConfidence * 100).toStringAsFixed(0)}% · Face: ${(analysis.faceMatchConfidence * 100).toStringAsFixed(0)}%',
                              ),
                              actions: [
                                CupertinoDialogAction(
                                  child: const Text('OK'),
                                  onPressed: () => Navigator.of(context).pop(),
                                ),
                              ],
                            ),
                          );
                        }
                      },
                      child: const Text(
                        'Capture',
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
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
