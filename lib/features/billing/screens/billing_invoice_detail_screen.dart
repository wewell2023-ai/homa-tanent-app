import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/cache/operational_fetch.dart';
import '../../../design_system/design_system.dart';
import '../../../services/api/dio_provider.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/status_chip.dart';
import '../models/billing_models.dart';
import '../providers/billing_provider.dart';
import '../services/billing_service.dart';

class BillingInvoiceDetailScreen extends ConsumerStatefulWidget {
  const BillingInvoiceDetailScreen({super.key, required this.invoiceId});

  final String invoiceId;

  @override
  ConsumerState<BillingInvoiceDetailScreen> createState() =>
      _BillingInvoiceDetailScreenState();
}

class _BillingInvoiceDetailScreenState
    extends ConsumerState<BillingInvoiceDetailScreen> {
  bool _isPaying = false;

  bool _canPayOnline(BillingInvoice invoice) {
    return invoice.balanceDue > 0 &&
        !{'paid', 'cancelled', 'draft'}.contains(invoice.status);
  }

  @override
  Widget build(BuildContext context) {
    final invoiceId = widget.invoiceId;
    final invoiceAsync = ref.watch(billingInvoiceDetailProvider(invoiceId));
    final overviewAsync = ref.watch(residentBillingOverviewProvider);
    final currency = overviewAsync.value?.currency ?? 'USD';

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Invoice'),
        trailing: invoiceAsync.maybeWhen(
          data: (invoice) => CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => ref
                .read(billingServiceProvider)
                .downloadInvoicePdf(invoice.id, invoice.invoiceNumber),
            child: const Text('PDF'),
          ),
          orElse: () => null,
        ),
      ),
      child: SafeArea(
        child: invoiceAsync.when(
          loading: () => const LoadingIndicator(message: 'Loading invoice…'),
          error: (error, _) => _isForbidden(error)
              ? const EmptyState(
                  title: 'No billing access for this building.',
                  message:
                      'Your account cannot view the building ledger. Assigned invoices will still appear in your billing list when available.',
                  icon: CupertinoIcons.money_dollar_circle,
                )
              : ErrorState(
                  message: operationalErrorMessage(error),
                  onRetry: () =>
                      ref.invalidate(billingInvoiceDetailProvider(invoiceId)),
                ),
          data: (invoice) {
            String formatDate(DateTime date) =>
                '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              invoice.invoiceNumber,
                              style: AppTypography.display.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              StatusChip(status: invoice.status),
                              const SizedBox(height: 6),
                              Builder(
                                builder: (context) {
                                  final payerUser = invoice.payerUser?.name;
                                  final scope = invoice.payerScope.replaceAll(
                                    '_',
                                    ' ',
                                  );
                                  return Text(
                                    payerUser != null && payerUser.isNotEmpty
                                        ? 'Billed to $payerUser • $scope'
                                        : scope,
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (invoice.dueDate != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Due ${formatDate(invoice.dueDate!)}',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Balance due',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        formatMoney(invoice.balanceDue, currency),
                        style: AppTypography.title.copyWith(
                          color: AppColors.accent,
                          fontSize: 28,
                        ),
                      ),
                      if (_canPayOnline(invoice)) ...[
                        const SizedBox(height: AppSpacing.md),
                        SizedBox(
                          width: double.infinity,
                          child: CupertinoButton.filled(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            onPressed: _isPaying
                                ? null
                                : () async {
                                    setState(() => _isPaying = true);
                                    try {
                                      await ref
                                          .read(billingServiceProvider)
                                          .openInvoiceCheckout(invoice.id);
                                    } catch (e) {
                                      if (context.mounted) {
                                        showCupertinoDialog(
                                          context: context,
                                          builder: (ctx) =>
                                              CupertinoAlertDialog(
                                                title: const Text('Payment'),
                                                content: Text(
                                                  e is DioException
                                                      ? mapDioException(
                                                          e,
                                                        ).message
                                                      : e.toString(),
                                                ),
                                                actions: [
                                                  CupertinoDialogAction(
                                                    onPressed: () =>
                                                        Navigator.pop(ctx),
                                                    child: const Text('OK'),
                                                  ),
                                                ],
                                              ),
                                        );
                                      }
                                    } finally {
                                      if (mounted) {
                                        setState(() => _isPaying = false);
                                      }
                                    }
                                  },
                            child: Text(
                              _isPaying ? 'Opening checkout…' : 'Pay now',
                            ),
                          ),
                        ),
                        Text(
                          'Secure payment via Stripe. Funds go to your building account.',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Line items',
                  style: AppTypography.title.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (invoice.items.isEmpty)
                  Text(
                    'No line items.',
                    style: AppTypography.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  )
                else
                  ...invoice.items.map(
                    (item) => Padding(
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
                                    item.title,
                                    style: AppTypography.title.copyWith(
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  if (item.description?.isNotEmpty == true)
                                    Text(
                                      item.description!,
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              formatMoney(item.amount, currency),
                              style: AppTypography.title.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Payments',
                  style: AppTypography.title.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (invoice.payments.isEmpty)
                  Text(
                    'No payments recorded on this invoice.',
                    style: AppTypography.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  )
                else
                  ...invoice.payments.map(
                    (payment) => Padding(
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
                                  if (payment.paymentDate != null)
                                    Text(
                                      formatDate(payment.paymentDate!),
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
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

bool _isForbidden(Object error) {
  return error is DioException && error.response?.statusCode == 403;
}
