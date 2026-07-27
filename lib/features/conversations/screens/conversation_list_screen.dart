import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../core/debug/trace_ui_error.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../providers/conversation_provider.dart';

class ConversationListScreen extends ConsumerWidget {
  const ConversationListScreen({
    super.key,
    required this.type,
    required this.title,
  });

  final String type;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncList = ref.watch(conversationsByTypeProvider(type));

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(title),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.push(RoutePaths.createConversation(type)),
          child: const Icon(CupertinoIcons.plus),
        ),
      ),
      child: SafeArea(
        child: asyncList.when(
          loading: () => const LoadingIndicator(
            variant: LoadingVariant.skeletonConversations,
            skeletonRows: 6,
          ),
          error: (error, stackTrace) {
            log401UiTrace(
              'ConversationListScreen.conversations',
              error,
              stackTrace: stackTrace,
            );
            return ErrorState(
              message: 'Unable to load conversations right now.',
              onRetry: () => ref.invalidate(conversationsByTypeProvider(type)),
            );
          },
          data: (items) {
            if (items.isEmpty) {
              return EmptyState(
                title: 'No conversations yet',
                message: 'Start a message with the $title team.',
                icon: CupertinoIcons.chat_bubble_2,
                actionLabel: 'New conversation',
                onAction: () =>
                    context.push(RoutePaths.createConversation(type)),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final item = items[index];
                return GestureDetector(
                  onTap: () =>
                      context.push(RoutePaths.conversationDetail(item.id)),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.subject,
                          style: AppTypography.title.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.statusLabel,
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
