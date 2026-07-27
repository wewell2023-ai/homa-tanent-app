import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../../../core/debug/trace_ui_error.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../providers/conversation_provider.dart';
import '../services/conversation_service.dart';

class ConversationDetailScreen extends ConsumerStatefulWidget {
  const ConversationDetailScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ConversationDetailScreen> createState() =>
      _ConversationDetailScreenState();
}

class _ConversationDetailScreenState
    extends ConsumerState<ConversationDetailScreen> {
  final _controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (body.isEmpty) return;
    setState(() => _sending = true);
    try {
      await ref.read(conversationServiceProvider).sendMessage(widget.id, body);
      _controller.clear();
      ref.invalidate(conversationDetailProvider(widget.id));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncConv = ref.watch(conversationDetailProvider(widget.id));

    return asyncConv.when(
      loading: () => const CupertinoPageScaffold(
        child: SafeArea(
          child: LoadingIndicator(variant: LoadingVariant.skeletonPage),
        ),
      ),
      error: (e, _) => CupertinoPageScaffold(
        child: SafeArea(
          child: Builder(
            builder: (context) {
              log401UiTrace('ConversationDetailScreen.conversation', e);
              return ErrorState(
                message: 'Unable to load conversation right now.',
                onRetry: () =>
                    ref.invalidate(conversationDetailProvider(widget.id)),
              );
            },
          ),
        ),
      ),
      data: (conversation) => CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          middle: Text(conversation.subject, overflow: TextOverflow.ellipsis),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(
                        conversation.statusLabel,
                        style: AppTypography.bodySm,
                      ),
                    ),
                    if (conversation.assignedRole != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        conversation.assignedRole!.replaceAll('_', ' '),
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  itemCount: conversation.messages.length,
                  itemBuilder: (context, index) {
                    final msg = conversation.messages[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: msg.systemGenerated
                              ? AppColors.background
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (msg.senderName != null)
                              Text(
                                msg.senderName!,
                                style: AppTypography.bodySm.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            const SizedBox(height: 4),
                            Text(msg.body),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (conversation.status != 'closed' &&
                  conversation.status != 'resolved')
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      Expanded(
                        child: CupertinoTextField(
                          controller: _controller,
                          placeholder: 'Reply…',
                          maxLines: 3,
                        ),
                      ),
                      const SizedBox(width: 8),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: _sending ? null : _send,
                        child: _sending
                            ? const CupertinoActivityIndicator()
                            : const Icon(CupertinoIcons.paperplane_fill),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
