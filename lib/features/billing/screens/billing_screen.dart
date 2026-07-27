import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/active_building_provider.dart';
import '../../../core/cache/operational_fetch.dart';
import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_page_scaffold.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/operational_refresh.dart';
import '../../../widgets/status_chip.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/property_access.dart';
import '../models/billing_models.dart';
import '../providers/billing_provider.dart';

class BillingScreen extends ConsumerWidget {
  const BillingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authProvider).resident;
    final access = PropertyAccess.fromSession(
      session: session,
      buildingId: ref.watch(activeBuildingIdProvider),
    );

    if (session == null) {
      return const AppPageScaffold(
        title: 'Billing',
        body: EmptyState(
          title: 'Billing unavailable',
          message: 'Sign in to view billing.',
          icon: CupertinoIcons.money_dollar_circle,
        ),
      );
    }

    if (access.canManageProperty) {
      return const _OwnerBillingBody();
    }

    return const _AssignedBillingBody();
  }
}

class _NoBillingAccessState extends StatelessWidget {
  const _NoBillingAccessState();

  @override
  Widget build(BuildContext context) {
    return const AppPageScaffold(
      title: 'Billing',
      body: EmptyState(
        title: 'No billing access for this building.',
        message:
            'Your account cannot view the building ledger. Assigned charges will still appear when available.',
        icon: CupertinoIcons.money_dollar_circle,
      ),
    );
  }
}

class _OwnerBillingBody extends ConsumerWidget {
  const _OwnerBillingBody();

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(residentBillingOverviewProvider);
    ref.invalidate(residentInvoicesProvider);
    ref.invalidate(residentPaymentsProvider);
    try {
      await ref.read(residentBillingOverviewProvider.future);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(residentBillingOverviewProvider);
    final invoicesAsync = ref.watch(residentInvoicesProvider);

    if (overviewAsync.isLoading && !overviewAsync.hasValue) {
      return const AppPageScaffold(
        title: 'Billing',
        body: LoadingIndicator(variant: LoadingVariant.skeletonPage),
      );
    }

    if (overviewAsync.hasError && !overviewAsync.hasValue) {
      if (_isForbidden(overviewAsync.error)) {
        return const _NoBillingAccessState();
      }
      return AppPageScaffold(
        title: 'Billing',
        body: ErrorState(
          message: operationalErrorMessage(overviewAsync.error!),
          onRetry: () => _refresh(ref),
        ),
      );
    }

    final overview = overviewAsync.value;
    final invoices = invoicesAsync.value ?? [];
    final currency = overview?.currency ?? 'USD';

    String formatDate(DateTime date) =>
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    return AppPageScaffold(
      title: 'Billing',
      body: OperationalRefreshScrollView(
        pageStorageKey: const PageStorageKey('billing-owner'),
        onRefresh: () => _refresh(ref),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.md),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (overview != null) ...[
                  AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Billing status',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            _BillingStatusBadge(
                              status: overview.billingStatus,
                              label: overview.billingStatusLabel,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Current balance',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          formatMoney(overview.currentBalance, currency),
                          style: AppTypography.display.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: _SummaryStat(
                                label: 'Outstanding charges',
                                value: formatMoney(
                                  overview.outstandingCharges,
                                  currency,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _SummaryStat(
                                label: 'Past due',
                                value: formatMoney(
                                  overview.pastDueAmount,
                                  currency,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (overview.oldestUnpaidInvoice != null &&
                            overview.oldestUnpaidInvoice!.id.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Oldest unpaid: ${overview.oldestUnpaidInvoice!.invoiceNumber} '
                            '(${overview.oldestUnpaidInvoice!.daysOverdue} days)',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: _SummaryStat(
                                label: 'Open invoices',
                                value: '${overview.openInvoicesCount}',
                              ),
                            ),
                            Expanded(
                              child: _SummaryStat(
                                label: 'Paid to date',
                                value: formatMoney(
                                  overview.paidAmount,
                                  currency,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'View invoices and payment history below. Online payment is not available yet — pay per building instructions.',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                _NavTile(
                  title: 'Open invoices',
                  subtitle: '${invoices.length} invoice(s)',
                  icon: CupertinoIcons.doc_text,
                  onTap: () => context.push(RoutePaths.billingInvoices),
                ),
                const SizedBox(height: AppSpacing.sm),
                _NavTile(
                  title: 'Payment history',
                  subtitle: 'Recorded payments for your unit',
                  icon: CupertinoIcons.money_dollar_circle,
                  onTap: () => context.push(RoutePaths.billingPayments),
                ),
                const SizedBox(height: AppSpacing.sm),
                _NavTile(
                  title: 'Statement history',
                  subtitle: 'Download past unit statements',
                  icon: CupertinoIcons.doc_plaintext,
                  onTap: () => context.push(RoutePaths.billingStatements),
                ),
                if (overview != null &&
                    overview.reminderHistory.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Reminder history',
                    style: AppTypography.title.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ...overview.reminderHistory
                      .take(5)
                      .map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: AppCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.reminderTypeLabel,
                                  style: AppTypography.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (entry.invoiceNumber != null)
                                  Text(
                                    'Invoice ${entry.invoiceNumber}',
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                if (entry.sentAt != null)
                                  Text(
                                    formatDate(entry.sentAt!),
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Recent invoices',
                  style: AppTypography.title.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (invoicesAsync.isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                    child: LoadingIndicator(message: 'Loading invoices…'),
                  )
                else if (invoices.isEmpty)
                  Text(
                    'No open invoices yet.',
                    style: AppTypography.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  )
                else
                  ...invoices
                      .take(5)
                      .map(
                        (invoice) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: _InvoicePreviewTile(
                            invoice: invoice,
                            currency: currency,
                            formatDate: formatDate,
                            onTap: () => context.push(
                              RoutePaths.billingInvoiceDetailPath(invoice.id),
                            ),
                          ),
                        ),
                      ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _AssignedBillingBody extends ConsumerWidget {
  const _AssignedBillingBody();

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(residentFinancialChargesProvider);
    ref.invalidate(residentInvoicesProvider);
    try {
      await Future.wait([
        ref.read(residentFinancialChargesProvider.future),
        ref.read(residentInvoicesProvider.future),
      ]);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chargesAsync = ref.watch(residentFinancialChargesProvider);
    final invoicesAsync = ref.watch(residentInvoicesProvider);

    if ((chargesAsync.isLoading && !chargesAsync.hasValue) &&
        (invoicesAsync.isLoading && !invoicesAsync.hasValue)) {
      return const AppPageScaffold(
        title: 'Billing',
        body: LoadingIndicator(variant: LoadingVariant.skeletonPage),
      );
    }

    if (_isForbidden(chargesAsync.error) || _isForbidden(invoicesAsync.error)) {
      return const _NoBillingAccessState();
    }

    if ((chargesAsync.hasError && !chargesAsync.hasValue) ||
        (invoicesAsync.hasError && !invoicesAsync.hasValue)) {
      final error = chargesAsync.error ?? invoicesAsync.error!;
      return AppPageScaffold(
        title: 'Billing',
        body: ErrorState(
          message: operationalErrorMessage(error),
          onRetry: () => _refresh(ref),
        ),
      );
    }

    final charges = chargesAsync.value ?? [];
    final invoices = invoicesAsync.value ?? [];
    const currency = 'USD';

    String formatDate(DateTime date) =>
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    if (charges.isEmpty && invoices.isEmpty) {
      return const AppPageScaffold(
        title: 'Billing',
        body: EmptyState(
          title: 'No billing items yet',
          message:
              'Assigned charges and invoices will appear here when your building bills your unit directly.',
          icon: CupertinoIcons.money_dollar_circle,
        ),
      );
    }

    return AppPageScaffold(
      title: 'Billing',
      body: OperationalRefreshScrollView(
        pageStorageKey: const PageStorageKey('billing-assigned'),
        onRefresh: () => _refresh(ref),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.md),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (charges.isNotEmpty) ...[
                  Text(
                    'My assigned charges',
                    style: AppTypography.title.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ...charges
                      .take(10)
                      .map(
                        (charge) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: _AssignedChargeTile(
                            charge: charge,
                            currency: currency,
                            formatDate: formatDate,
                          ),
                        ),
                      ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                Text(
                  'My assigned invoices',
                  style: AppTypography.title.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (invoices.isEmpty)
                  Text(
                    'No assigned invoices yet.',
                    style: AppTypography.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  )
                else
                  ...invoices
                      .take(10)
                      .map(
                        (invoice) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: _AssignedInvoiceTile(
                            invoice: invoice,
                            currency: currency,
                            formatDate: formatDate,
                            onTap: () => context.push(
                              RoutePaths.billingInvoiceDetailPath(invoice.id),
                            ),
                          ),
                        ),
                      ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

bool _isForbidden(Object? error) {
  return error is DioException && error.response?.statusCode == 403;
}

class _BillingStatusBadge extends StatelessWidget {
  const _BillingStatusBadge({required this.status, required this.label});

  final String status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'delinquent' => AppColors.error,
      'past_due' => AppColors.warning,
      _ => AppColors.success,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
        Text(
          value,
          style: AppTypography.title.copyWith(color: AppColors.textPrimary),
        ),
      ],
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(icon, color: AppColors.accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.title.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            CupertinoIcons.chevron_right,
            color: AppColors.textSecondary,
            size: 18,
          ),
        ],
      ),
    );
  }
}

class _InvoicePreviewTile extends StatelessWidget {
  const _InvoicePreviewTile({
    required this.invoice,
    required this.currency,
    required this.formatDate,
    required this.onTap,
  });

  final BillingInvoice invoice;
  final String currency;
  final String Function(DateTime) formatDate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final payerUser = invoice.payerUser?.name;
    final payerScope = invoice.payerScope.replaceAll('_', ' ');

    return AppCard(
      onTap: onTap,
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
                Text(
                  payerUser != null && payerUser.isNotEmpty
                      ? 'Billed to $payerUser • $payerScope'
                      : payerScope,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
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
    );
  }
}

class _AssignedChargeTile extends StatelessWidget {
  const _AssignedChargeTile({
    required this.charge,
    required this.currency,
    required this.formatDate,
  });

  final FinancialCharge charge;
  final String currency;
  final String Function(DateTime) formatDate;

  @override
  Widget build(BuildContext context) {
    final payerUser = charge.payerUser?.name;
    final payerScope = charge.payerScope.replaceAll('_', ' ');

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  charge.title,
                  style: AppTypography.title.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              StatusChip(status: charge.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${charge.chargeTypeLabel} • $payerScope',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          if (payerUser != null && payerUser.isNotEmpty)
            Text(
              'Billed to $payerUser',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  formatMoney(charge.amount, currency),
                  style: AppTypography.title.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (charge.dueDate != null)
                Text(
                  'Due ${formatDate(charge.dueDate!)}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AssignedInvoiceTile extends StatelessWidget {
  const _AssignedInvoiceTile({
    required this.invoice,
    required this.currency,
    required this.formatDate,
    required this.onTap,
  });

  final BillingInvoice invoice;
  final String currency;
  final String Function(DateTime) formatDate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final payerUser = invoice.payerUser?.name;
    final payerScope = invoice.payerScope.replaceAll('_', ' ');

    return AppCard(
      onTap: onTap,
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
                Text(
                  payerUser != null && payerUser.isNotEmpty
                      ? 'Billed to $payerUser • $payerScope'
                      : payerScope,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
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
    );
  }
}
