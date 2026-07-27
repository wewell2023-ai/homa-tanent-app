import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/active_context.dart';
import '../services/conversation_service.dart';

class CreateConversationScreen extends ConsumerStatefulWidget {
  const CreateConversationScreen({super.key, required this.type});

  final String type;

  @override
  ConsumerState<CreateConversationScreen> createState() =>
      _CreateConversationScreenState();
}

class _CreateConversationScreenState
    extends ConsumerState<CreateConversationScreen> {
  final _subjectController = TextEditingController();
  final _bodyController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _subjectController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final session = ref.read(authProvider).resident;
    final activeContext = ActiveContext.current(session);
    final occupancy = activeContext.activeOccupancy;
    final buildingId = activeContext.activeBuildingId ??
        session?.residentBuildings.firstOrNull?.id;
    if (buildingId == null) return;

    setState(() => _submitting = true);
    try {
      final created = await ref.read(conversationServiceProvider).create(
            buildingId: buildingId,
            unitId: occupancy?.unitId,
            type: widget.type,
            subject: _subjectController.text.trim(),
            body: _bodyController.text.trim(),
          );
      if (!mounted) return;
      context.go(RoutePaths.conversationDetail(created.id));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('New conversation'),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CupertinoTextField(
                controller: _subjectController,
                placeholder: 'Subject',
              ),
              const SizedBox(height: AppSpacing.md),
              CupertinoTextField(
                controller: _bodyController,
                placeholder: 'Describe your request…',
                maxLines: 6,
              ),
              const Spacer(),
              CupertinoButton.filled(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const CupertinoActivityIndicator()
                    : const Text('Submit'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
