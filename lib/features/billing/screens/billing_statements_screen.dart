import 'package:flutter/cupertino.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/cache/operational_fetch.dart';
import '../../../design_system/design_system.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_page_scaffold.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/operational_refresh.dart';
import '../providers/billing_provider.dart';
import '../services/billing_service.dart';

class BillingStatementsScreen extends ConsumerWidget {
  const BillingStatementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statementsAsync = ref.watch(residentStatementsProvider);

    return AppPageScaffold(
      title: 'Statement history',
      body: statementsAsync.when(
        loading: () =>
            const LoadingIndicator(variant: LoadingVariant.skeletonPage),
        error: (error, _) => _isForbidden(error)
            ? const EmptyState(
                title: 'No billing access for this building.',
                message:
                    'Your account cannot view the building ledger. Assigned statements will appear when available.',
                icon: CupertinoIcons.money_dollar_circle,
              )
            : ErrorState(
                message: operationalErrorMessage(error),
                onRetry: () => ref.invalidate(residentStatementsProvider),
              ),
        data: (statements) {
          if (statements.isEmpty) {
            return const EmptyState(
              title: 'No statements',
              message: 'Statements sent by your building will appear here.',
              icon: CupertinoIcons.doc_text,
            );
          }

          return OperationalRefreshScrollView(
            onRefresh: () async {
              ref.invalidate(residentStatementsProvider);
              await ref.read(residentStatementsProvider.future);
            },
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(AppSpacing.md),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final statement = statements[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${statement.periodStart} — ${statement.periodEnd}',
                                    style: AppTypography.title.copyWith(
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  if (statement.sentAt != null)
                                    Text(
                                      'Sent ${statement.sentAt!.toIso8601String().split('T').first}',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              onPressed: () => ref
                                  .read(billingServiceProvider)
                                  .downloadStatementPdf(statement.id),
                              child: const Text('Download'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }, childCount: statements.length),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

bool _isForbidden(Object error) {
  return error is DioException && error.response?.statusCode == 403;
}
