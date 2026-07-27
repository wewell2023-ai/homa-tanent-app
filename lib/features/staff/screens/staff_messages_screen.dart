import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../features/conversations/models/service_conversation.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/tab_shell_padding.dart';
import '../analytics/staff_analytics.dart';
import '../providers/staff_providers.dart';

class StaffMessagesScreen extends ConsumerWidget {
  const StaffMessagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bucketsAsync = ref.watch(staffMessageBucketsProvider);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      navigationBar: const CupertinoNavigationBar(middle: Text('Messages')),
      child: SafeArea(
        child: bucketsAsync.when(
          loading: () => const LoadingIndicator(variant: LoadingVariant.skeletonList),
          error: (error, _) => ErrorState(
            message: error.toString(),
            onRetry: () => ref.invalidate(staffMessageBucketsProvider),
          ),
          data: (buckets) => CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              CupertinoSliverRefreshControl(
                onRefresh: () async {
                  ref.invalidate(staffMessageBucketsProvider);
                  await ref.read(staffMessageBucketsProvider.future);
                },
              ),
              SliverPadding(
                padding: TabShellPadding.scroll(
                  context,
                  base: const EdgeInsets.all(AppSpacing.lg),
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _ConversationSection(
                      title: 'Manager conversations',
                      conversations: buckets.manager,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _ConversationSection(
                      title: 'Staff conversations',
                      conversations: buckets.staff,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _ConversationSection(
                      title: 'Building office',
                      conversations: buckets.buildingOffice,
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConversationSection extends StatelessWidget {
  const _ConversationSection({
    required this.title,
    required this.conversations,
  });

  final String title;
  final List<ServiceConversation> conversations;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.title),
        const SizedBox(height: AppSpacing.sm),
        if (conversations.isEmpty)
          Text(
            'No conversations',
            style: AppTypography.body.copyWith(color: AppColors.textSecondary),
          )
        else
          ...conversations.map(
            (c) => _ConversationTile(conversation: c),
          ),
      ],
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.conversation});

  final ServiceConversation conversation;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: () {
          StaffAnalytics.messageOpened(conversation.id);
          context.push(RoutePaths.conversationDetail(conversation.id));
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(conversation.subject, style: AppTypography.label),
              Text(
                conversation.statusLabel,
                style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
