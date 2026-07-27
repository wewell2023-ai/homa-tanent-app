import 'package:flutter/cupertino.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../core/cache/operational_fetch.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_page_scaffold.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/operational_refresh.dart';
import '../../../widgets/status_chip.dart';
import '../models/billing_models.dart';
import '../providers/billing_provider.dart';

class BillingInvoicesScreen extends ConsumerWidget {
  const BillingInvoicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoicesAsync = ref.watch(residentInvoicesProvider);
    final overviewAsync = ref.watch(residentBillingOverviewProvider);
    final currency = overviewAsync.value?.currency ?? 'USD';

    return AppPageScaffold(
      title: 'Invoices',
      body: invoicesAsync.when(
        loading: () =>
            const LoadingIndicator(variant: LoadingVariant.skeletonPage),
        error: (error, _) => _isForbidden(error)
            ? const EmptyState(
                title: 'No billing access for this building.',
                message:
                    'Your account cannot view the building ledger. Assigned invoices will appear when available.',
                icon: CupertinoIcons.money_dollar_circle,
              )
            : ErrorState(
                message: operationalErrorMessage(error),
                onRetry: () => ref.invalidate(residentInvoicesProvider),
              ),
        data: (invoices) {
          if (invoices.isEmpty) {
            return const EmptyState(
              title: 'No invoices',
              message:
                  'When charges are grouped into an invoice, it will show here.',
              icon: CupertinoIcons.doc_text,
            );
          }

          String formatDate(DateTime date) =>
              '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

          return OperationalRefreshScrollView(
            onRefresh: () async {
              ref.invalidate(residentInvoicesProvider);
              await ref.read(residentInvoicesProvider.future);
            },
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(AppSpacing.md),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final invoice = invoices[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: AppCard(
                        onTap: () => context.push(
                          RoutePaths.billingInvoiceDetailPath(invoice.id),
                        ),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    invoice.invoiceNumber,
                                    style: AppTypography.title.copyWith(
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Builder(
                                    builder: (context) {
                                      final payerUser = invoice.payerUser?.name;
                                      final scope = invoice.payerScope
                                          .replaceAll('_', ' ');
                                      return Text(
                                        payerUser != null &&
                                                payerUser.isNotEmpty
                                            ? 'Billed to $payerUser • $scope'
                                            : scope,
                                        style: AppTypography.caption.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                      );
                                    },
                                  ),
                                  if (invoice.dueDate != null)
                                    Text(
                                      'Due ${formatDate(invoice.dueDate!)}',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  formatMoney(invoice.balanceDue, currency),
                                  style: AppTypography.title.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                StatusChip(status: invoice.status),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }, childCount: invoices.length),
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
