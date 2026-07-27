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
import '../../../widgets/status_chip.dart';
import '../models/billing_models.dart';
import '../providers/billing_provider.dart';

class BillingPaymentsScreen extends ConsumerWidget {
  const BillingPaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentsAsync = ref.watch(residentPaymentsProvider);
    final overviewAsync = ref.watch(residentBillingOverviewProvider);
    final currency = overviewAsync.value?.currency ?? 'USD';

    return AppPageScaffold(
      title: 'Payment history',
      body: paymentsAsync.when(
        loading: () =>
            const LoadingIndicator(variant: LoadingVariant.skeletonPage),
        error: (error, _) => _isForbidden(error)
            ? const EmptyState(
                title: 'No billing access for this building.',
                message:
                    'Your account cannot view the building ledger. Assigned payments will appear when available.',
                icon: CupertinoIcons.money_dollar_circle,
              )
            : ErrorState(
                message: operationalErrorMessage(error),
                onRetry: () => ref.invalidate(residentPaymentsProvider),
              ),
        data: (payments) {
          if (payments.isEmpty) {
            return const EmptyState(
              title: 'No payments',
              message: 'Recorded payments for your unit will appear here.',
              icon: CupertinoIcons.money_dollar_circle,
            );
          }

          String formatDate(DateTime date) =>
              '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

          return OperationalRefreshScrollView(
            onRefresh: () async {
              ref.invalidate(residentPaymentsProvider);
              await ref.read(residentPaymentsProvider.future);
            },
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(AppSpacing.md),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final payment = payments[index];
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
                                    formatMoney(payment.amount, currency),
                                    style: AppTypography.title.copyWith(
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  if (payment.invoiceNumber != null)
                                    Text(
                                      payment.invoiceNumber!,
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  if (payment.paymentDate != null)
                                    Text(
                                      formatDate(payment.paymentDate!),
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  if (payment.referenceNumber?.isNotEmpty ==
                                      true)
                                    Text(
                                      payment.referenceNumber!,
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            StatusChip(status: payment.status),
                          ],
                        ),
                      ),
                    );
                  }, childCount: payments.length),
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
