import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../widgets/app_page_scaffold.dart';
import '../../verification/controllers/verification_controller.dart';
import '../../verification/services/verification_service.dart';
import '../../verification/models/verification.dart';
import '../../../routes/app_router.dart';
import '../../../routes/route_paths.dart';

class VerificationPendingScreen extends ConsumerStatefulWidget {
  final String verificationId;
  final String? mode; // 'manual' or null

  const VerificationPendingScreen({
    super.key,
    required this.verificationId,
    this.mode,
  });

  @override
  ConsumerState<VerificationPendingScreen> createState() =>
      _VerificationPendingScreenState();
}

class _VerificationPendingScreenState
    extends ConsumerState<VerificationPendingScreen> {
  VerificationModel? _model;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = ref.read(verificationApiProvider);
      final model = await api.getVerification(widget.verificationId);
      setState(() {
        _model = model;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.mode == 'manual' ? 'manual' : 'ai';
    final title = mode == 'manual'
        ? 'Waiting for manager approval'
        : 'Additional review needed';
    final text = mode == 'manual'
        ? 'Your documents were sent to building management.'
        : 'We need a manager to confirm some details.';

    return AppPageScaffold(
      title: title,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            Text(text, style: const TextStyle(fontSize: 15)),
            const SizedBox(height: 12),
            if (_loading) const CupertinoActivityIndicator(),
            if (!_loading && _model != null) ...[
              const SizedBox(height: 12),
              Text('Submitted: ${_model!.submittedAt ?? '—'}'),
              if (ref.read(verificationControllerProvider).unitNumber != null)
                Text(
                  'Unit: ${ref.read(verificationControllerProvider).unitNumber}',
                ),
              Text('Type: ${_model!.verificationType}'),
              const SizedBox(height: 12),
            ],
            const Spacer(),
            CupertinoButton.filled(
              onPressed: () {
                // Back to home
                final router = ref.read(routerProvider);
                router.push(RoutePaths.home);
              },
              child: const Text('Back to Home'),
            ),
          ],
        ),
      ),
    );
  }
}
