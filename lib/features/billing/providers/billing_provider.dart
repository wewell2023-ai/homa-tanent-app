import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/billing_models.dart';
import '../services/billing_service.dart';

final residentBillingOverviewProvider =
    FutureProvider<ResidentBillingSummary>((ref) async {
  return ref.watch(billingServiceProvider).fetchOverview();
});

final residentFinancialChargesProvider =
    FutureProvider<List<FinancialCharge>>((ref) async {
  return ref.watch(billingServiceProvider).listCharges();
});

final residentInvoicesProvider =
    FutureProvider<List<BillingInvoice>>((ref) async {
  return ref.watch(billingServiceProvider).listInvoices();
});

final residentPaymentsProvider =
    FutureProvider<List<BillingPayment>>((ref) async {
  return ref.watch(billingServiceProvider).listPayments();
});

final residentStatementsProvider =
    FutureProvider<List<BillingStatement>>((ref) async {
  return ref.watch(billingServiceProvider).listStatements();
});

final billingInvoiceDetailProvider = FutureProvider.autoDispose
    .family<BillingInvoice, String>((ref, invoiceId) async {
  return ref.watch(billingServiceProvider).fetchInvoice(invoiceId);
});
