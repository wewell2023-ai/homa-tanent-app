import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../widgets/app_page_scaffold.dart';
import '../../verification/widgets/verification_status_stepper.dart';
import '../controllers/verification_controller.dart';

class VerificationProcessingScreen extends ConsumerStatefulWidget {
  final String verificationId;
  const VerificationProcessingScreen({super.key, required this.verificationId});

  @override
  ConsumerState<VerificationProcessingScreen> createState() =>
      _VerificationProcessingScreenState();
}

class _VerificationProcessingScreenState
    extends ConsumerState<VerificationProcessingScreen> {
  static const _steps = [
    'Reading documents',
    'Verifying identity',
    'Matching unit information',
    'Final decision',
  ];

  @override
  void initState() {
    super.initState();
    // start controller polling for this verification
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(verificationControllerProvider.notifier)
          .startStatusPolling(widget.verificationId);
    });
  }

  @override
  void dispose() {
    // stop polling when leaving the processing screen
    ref.read(verificationControllerProvider.notifier).stopStatusPolling();
    super.dispose();
  }

  int _stepIndexFromStatus(String? status) {
    if (status == null) return 0;
    final s = status.toLowerCase();
    if (s.contains('read') || s.contains('reading')) return 0;
    if (s.contains('verify') ||
        s.contains('verifying') ||
        s.contains('identity'))
      return 1;
    if (s.contains('match') || s.contains('matching')) return 2;
    if (s.contains('approved') ||
        s.contains('rejected') ||
        s.contains('decision'))
      return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final controllerState = ref.watch(verificationControllerProvider);
    final remoteStatus = controllerState.verification?.status;
    final currentStep = _stepIndexFromStatus(
      remoteStatus ?? controllerState.status.name,
    );

    return AppPageScaffold(
      title: 'Verifying residency',
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'We\'re checking your documents securely',
              style: TextStyle(color: CupertinoColors.systemGrey),
            ),
            const SizedBox(height: 16),
            VerificationStatusStepper(steps: _steps, currentIndex: currentStep),
            const SizedBox(height: 20),
            Center(child: CupertinoActivityIndicator()),
            const SizedBox(height: 12),
            Center(child: Text(remoteStatus ?? 'Processing')),
          ],
        ),
      ),
    );
  }
}
