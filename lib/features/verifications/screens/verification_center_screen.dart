import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../design_system/design_system.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../features/auth/utils/property_access.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_page_scaffold.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/operational_refresh.dart';
import '../../../widgets/status_chip.dart';
import '../models/verification_models.dart';
import '../providers/verification_provider.dart';
import '../services/verification_service.dart';
import '../widgets/verification_document_download.dart';

class VerificationCenterScreen extends ConsumerStatefulWidget {
  const VerificationCenterScreen({super.key});

  @override
  ConsumerState<VerificationCenterScreen> createState() =>
      _VerificationCenterScreenState();
}

class _VerificationCenterScreenState
    extends ConsumerState<VerificationCenterScreen> {
  String _selectedType = 'tenant_lease';
  final _notesController = TextEditingController();
  bool _isSubmitting = false;
  String? _error;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(myVerificationsProvider);
    await ref.read(myVerificationsProvider.future);
  }

  Future<void> _pickAndSubmit({OperationalVerification? resubmit}) async {
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null) return;
      final service = ref.read(verificationServiceProvider);
      final type = resubmit?.verificationType ?? _selectedType;
      final docId = await service.uploadDocument(
        file,
        categoryForVerificationType(type),
      );
      if (resubmit != null) {
        await service.resubmit(verificationId: resubmit.id, documentId: docId);
      } else {
        await service.submit(
          verificationType: type,
          documentId: docId,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        );
        _notesController.clear();
      }
      await _refresh();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authProvider).resident;
    final access = PropertyAccess.fromSession(session: session);
    if (session == null ||
        (!access.canSubmitVerifications && !access.canViewPropertyDocuments)) {
      return const AppPageScaffold(
        title: 'Verification',
        body: EmptyState(
          title: 'Verification unavailable',
          message: 'Complete onboarding before submitting documents.',
          icon: CupertinoIcons.shield,
        ),
      );
    }

    final async = ref.watch(myVerificationsProvider);
    return AppPageScaffold(
      title: 'Verification',
      body: async.when(
        loading: () => const LoadingIndicator(message: 'Loading…'),
        error: (e, _) => ErrorState(
          message: e.toString(),
          onRetry: () => ref.invalidate(myVerificationsProvider),
        ),
        data: (items) => OperationalRefreshScrollView(
          onRefresh: _refresh,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.md),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  AppCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Submit document for staff review'),
                        const SizedBox(height: 8),
                        CupertinoSlidingSegmentedControl<String>(
                          groupValue: _selectedType,
                          children: const {
                            'tenant_lease': Text('Lease'),
                            'insurance': Text('Insurance'),
                            'ownership': Text('Ownership'),
                          },
                          onValueChanged: (v) {
                            if (v != null) setState(() => _selectedType = v);
                          },
                        ),
                        const SizedBox(height: 8),
                        CupertinoTextField(
                          controller: _notesController,
                          placeholder: 'Optional notes',
                        ),
                        const SizedBox(height: 8),
                        AppButton(
                          label: _isSubmitting ? 'Uploading…' : 'Upload',
                          onPressed: _isSubmitting ? null : () => _pickAndSubmit(),
                        ),
                      ],
                    ),
                  ),
                  if (_error != null)
                    Text(_error!, style: const TextStyle(color: CupertinoColors.systemRed)),
                  const SizedBox(height: 16),
                  ...items.map(
                    (v) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(v.verificationTypeLabel),
                                ),
                                StatusChip(status: v.status),
                              ],
                            ),
                            if (v.rejectionReason != null)
                              Text(v.rejectionReason!),
                            if (v.document != null) ...[
                              const SizedBox(height: 8),
                              CupertinoButton(
                                padding: EdgeInsets.zero,
                                onPressed: _isSubmitting
                                    ? null
                                    : () => downloadVerificationDocument(
                                          ref,
                                          v.document!,
                                        ),
                                child: Text(
                                  'Download ${v.document!.originalName}',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                            ],
                            if (v.needsAction)
                              AppButton(
                                label: 'Re-upload',
                                variant: AppButtonVariant.secondary,
                                onPressed: _isSubmitting
                                    ? null
                                    : () => _pickAndSubmit(resubmit: v),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
