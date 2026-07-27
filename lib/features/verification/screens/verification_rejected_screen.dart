import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../widgets/app_page_scaffold.dart';
import '../../verification/services/verification_service.dart';
import '../../verification/models/verification.dart';
import '../../verification/controllers/verification_controller.dart';
import '../../../routes/app_router.dart';
import '../../../routes/route_paths.dart';
import '../../auth/providers/auth_provider.dart';

class VerificationRejectedScreen extends ConsumerStatefulWidget {
  final String verificationId;
  final bool resubmitMode;
  final List<String>? failedDocumentIds;
  const VerificationRejectedScreen({
    super.key,
    required this.verificationId,
    this.resubmitMode = false,
    this.failedDocumentIds,
  });

  @override
  ConsumerState<VerificationRejectedScreen> createState() =>
      _VerificationRejectedScreenState();
}

class _VerificationRejectedScreenState
    extends ConsumerState<VerificationRejectedScreen> {
  bool _loading = true;
  VerificationModel? _model;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = ref.read(verificationApiProvider);
      final m = await api.getVerification(widget.verificationId);
      setState(() {
        _model = m;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  void _contactManagement() {
    showCupertinoDialog(
      context: context,
      builder: (c) => CupertinoAlertDialog(
        title: const Text('Contact management'),
        content: const Text(
          'Please contact your building management for more details.',
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () => Navigator.of(c).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPageScaffold(
      title: 'Verification needs attention',
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              CupertinoIcons.clear_circled_solid,
              size: 56,
              color: CupertinoColors.systemRed,
            ),
            const SizedBox(height: 12),
            Text(
              widget.resubmitMode
                  ? 'Some documents need replacement. Please update and resubmit.'
                  : 'Your verification was not approved. Please review and resubmit.',
            ),
            const SizedBox(height: 12),
            if (_loading) const CupertinoActivityIndicator(),
            if (!_loading &&
                _model != null &&
                _model!.rejectionReason != null) ...[
              const SizedBox(height: 12),
              Text('Reason: ${_model!.rejectionReason}'),
            ],
            if (!_loading &&
                _model != null &&
                _model!.documents.isNotEmpty) ...[
              const SizedBox(height: 12),
              ..._model!.documents.map((d) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(child: Text(d.fileName)),
                      if (d.needsReplacement)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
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
                  ),
                );
              }).toList(),
            ],
            const Spacer(),
            CupertinoButton.filled(
              onPressed: () {
                final router = ref.read(routerProvider);
                final controllerNotifier = ref.read(
                  verificationControllerProvider.notifier,
                );
                final controllerState = ref.read(
                  verificationControllerProvider,
                );
                final session = ref.read(authProvider);
                bool? aiEnabled;
                final resident = session.resident;
                if (resident != null && controllerState.buildingId != null) {
                  final matches = resident.residentBuildings
                      .where((bb) => bb.id == controllerState.buildingId)
                      .toList();
                  if (matches.isNotEmpty) {
                    aiEnabled = matches.first.verificationSettings?.aiEnabled;
                  }
                }

                // Prefill controller documents from the fetched model so the
                // documents screen shows existing uploads and highlights replacements.
                if (_model != null) {
                  final docs = _model!.documents;
                  for (final d in docs) {
                    controllerNotifier.setDocument(d);
                  }
                }

                router.push(
                  RoutePaths.verificationDocuments,
                  extra: {
                    'buildingId':
                        _model?.buildingId ?? controllerState.buildingId,
                    'unitId': _model?.unitId ?? controllerState.unitId,
                    'verificationType':
                        _model?.verificationType ?? controllerState.role,
                    'aiVerificationEnabled': aiEnabled,
                    'resubmit': true,
                    'verificationId': widget.verificationId,
                    'failedDocumentIds':
                        widget.failedDocumentIds ??
                        _model?.documents
                            .where((d) => d.needsReplacement)
                            .map((d) => d.id)
                            .where((id) => id != null)
                            .cast<String>()
                            .toList(),
                  },
                );
              },
              child: Text(
                widget.resubmitMode
                    ? 'Replace documents'
                    : 'Upload new documents',
              ),
            ),
            const SizedBox(height: 8),
            CupertinoButton(
              onPressed: _contactManagement,
              child: const Text('Contact management'),
            ),
          ],
        ),
      ),
    );
  }
}
