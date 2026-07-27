import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../widgets/app_page_scaffold.dart';
import '../controllers/verification_controller.dart';
import '../widgets/document_upload_card.dart';
import '../services/verification_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../onboarding/utils/unit_claim_flow.dart';

class VerificationDocumentsScreen extends ConsumerStatefulWidget {
  final String? buildingId;
  final String? unitId;
  final String? verificationType; // owner|tenant|resident
  final bool? aiVerificationEnabled;

  final bool resubmitMode;
  final String? verificationId;
  final List<String>? failedDocumentIds;
  final String? postSubmitRoute;

  const VerificationDocumentsScreen({
    super.key,
    this.buildingId,
    this.unitId,
    this.verificationType,
    this.aiVerificationEnabled,
    this.resubmitMode = false,
    this.verificationId,
    this.failedDocumentIds,
    this.postSubmitRoute,
  });

  @override
  ConsumerState<VerificationDocumentsScreen> createState() =>
      _VerificationDocumentsScreenState();
}

class _VerificationDocumentsScreenState
    extends ConsumerState<VerificationDocumentsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeController());
  }

  void _initializeController() {
    if (!mounted) return;

    final controller = ref.read(verificationControllerProvider.notifier);
    final session = ref.read(authProvider);
    final resolvedBuildingId = widget.buildingId ??
        (widget.unitId != null
            ? resolveBuildingIdForUnit(session, widget.unitId!)
            : null);
    if (resolvedBuildingId != null) {
      controller.setBuilding(resolvedBuildingId);
    }
    if (widget.unitId != null) controller.setUnit(unitId: widget.unitId!);
    if (widget.verificationType != null) {
      controller.setRole(widget.verificationType!.toLowerCase());
    }
    if (widget.aiVerificationEnabled != null) {
      controller.setAiVerificationEnabled(widget.aiVerificationEnabled!);
    } else if (resolvedBuildingId != null) {
      final resident = session.resident;
      if (resident != null) {
        final matches = resident.residentBuildings
            .where((bb) => bb.id == resolvedBuildingId)
            .toList();
        if (matches.isNotEmpty) {
          final settings = matches.first.verificationSettings;
          if (settings != null) {
            controller.setAiVerificationEnabled(settings.aiEnabled);
          }
        }
      }
    }
    if (widget.postSubmitRoute != null) {
      controller.setPostSubmitRoute(widget.postSubmitRoute!);
    }

    if (widget.resubmitMode && widget.verificationId != null) {
      _loadResubmitDocuments(controller);
    }
  }

  Future<void> _loadResubmitDocuments(VerificationController controller) async {
    try {
      final api = ref.read(verificationApiProvider);
      final model = await api.getVerification(widget.verificationId!);
      if (!mounted) return;
      for (final d in model.documents) {
        controller.setDocument(d);
      }
    } catch (_) {
      // ignore errors; user can still upload
    }
  }

  List<Map<String, String>> _requiredFor(String? type) {
    final t = (type ?? 'resident').toLowerCase();
    if (t == 'owner' || t == 'ownership') {
      return [
        {'category': 'government_id', 'label': 'Government ID'},
        {'category': 'ownership', 'label': 'Property ownership proof'},
      ];
    }
    if (t == 'tenant' || t == 'tenant_lease') {
      return [
        {'category': 'government_id', 'label': 'Government ID'},
        {'category': 'tenant_lease', 'label': 'Lease agreement'},
      ];
    }
    return [
      {'category': 'government_id', 'label': 'Government ID'},
    ];
  }

  @override
  Widget build(BuildContext context) {
    final controllerState = ref.watch(verificationControllerProvider);
    final type = widget.verificationType ?? controllerState.role ?? 'resident';
    List<Map<String, String>> required = _requiredFor(type);

    // If in resubmit mode, only require documents that were flagged for replacement
    if (widget.resubmitMode && controllerState.verification != null) {
      final flagged = controllerState.verification!.documents
          .where((d) => d.needsReplacement)
          .toList();
      if (flagged.isNotEmpty) {
        required = flagged
            .map(
              (d) => {
                'category': d.category,
                'label': _labelForCategory(d.category),
              },
            )
            .toList();
      }
    }

    final bool allReady = required.every((r) {
      final matches = controllerState.documents
          .where((d) => d.category == r['category'])
          .toList();
      return matches.isNotEmpty && matches.first.isReadyForSubmit;
    });

    final isSubmitting =
        controllerState.status == VerificationSubmissionStatus.uploading ||
        controllerState.status == VerificationSubmissionStatus.submitted;
    final progressMessage =
        controllerState.status == VerificationSubmissionStatus.uploading
        ? 'Uploading documents...'
        : (controllerState.status == VerificationSubmissionStatus.submitted
              ? 'Creating verification request...'
              : null);

    return WillPopScope(
      onWillPop: () async => !isSubmitting,
      child: AppPageScaffold(
        title: 'Verify your residency',
        body: Column(
          children: [
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (controllerState.aiVerificationEnabled == true)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: const [
                          Icon(
                            CupertinoIcons.sparkles,
                            size: 16,
                            color: CupertinoColors.systemGreen,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Instant verification available',
                            style: TextStyle(
                              fontSize: 13,
                              color: CupertinoColors.systemGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (controllerState.aiVerificationEnabled == false)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Building manager will review your documents',
                        style: TextStyle(
                          fontSize: 13,
                          color: CupertinoColors.systemGrey,
                        ),
                      ),
                    ),
                  const Text(
                    'Upload the required documents to continue',
                    style: TextStyle(
                      fontSize: 14,
                      color: CupertinoColors.systemGrey,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (progressMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          const CupertinoActivityIndicator(),
                          const SizedBox(width: 8),
                          Text(
                            progressMessage,
                            style: const TextStyle(
                              fontSize: 13,
                              color: CupertinoColors.systemGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (controllerState.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  color: CupertinoColors.systemRed.withOpacity(0.08),
                  child: Text(
                    controllerState.error!,
                    style: const TextStyle(color: CupertinoColors.systemRed),
                  ),
                ),
              ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemBuilder: (context, index) {
                  final spec = required[index];
                  final label = spec['label']!;
                  final category = spec['category']!;
                  return DocumentUploadCard(label: label, category: category);
                },
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemCount: required.length,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: const Text(
                'Documents are only sent when you submit verification.',
                style: TextStyle(
                  fontSize: 12,
                  color: CupertinoColors.systemGrey,
                ),
              ),
            ),
            SafeArea(
              minimum: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: CupertinoButton.filled(
                  onPressed: (!allReady || isSubmitting)
                      ? null
                      : () async {
                          await ref
                              .read(verificationControllerProvider.notifier)
                              .submit();
                        },
                  child: isSubmitting
                      ? const Text('Submitting...')
                      : Text(
                          allReady
                              ? 'Submit verification'
                              : 'Add required documents',
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _labelForCategory(String category) {
    switch (category) {
      case 'government_id':
        return 'Government ID';
      case 'ownership':
        return 'Property ownership proof';
      case 'tenant_lease':
        return 'Lease agreement';
      default:
        return 'Document';
    }
  }
}
