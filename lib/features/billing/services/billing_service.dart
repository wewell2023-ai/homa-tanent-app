import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../services/api/dio_provider.dart';
import '../models/billing_models.dart';

final billingServiceProvider = Provider<BillingService>((ref) {
  return BillingService(ref.watch(dioProvider));
});

class BillingService {
  BillingService(this._dio);

  final Dio _dio;

  Future<ResidentBillingSummary> fetchOverview() async {
    final response = await _dio.get<Map<String, dynamic>>('/financial/my/overview');
    final json =
        response.data?['data'] as Map<String, dynamic>? ?? <String, dynamic>{};
    return ResidentBillingSummary.fromJson(json);
  }

  Future<List<FinancialCharge>> listCharges() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/financial/my/charges',
      queryParameters: {'per_page': 50},
    );
    final data = response.data?['data'] as List<dynamic>? ?? [];
    return data
        .map((e) => FinancialCharge.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<BillingInvoice>> listInvoices() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/financial/my/invoices',
      queryParameters: {'per_page': 50},
    );
    final data = response.data?['data'] as List<dynamic>? ?? [];
    return data
        .map((e) => BillingInvoice.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<BillingInvoice> fetchInvoice(String invoiceId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/financial/my/invoices/$invoiceId',
    );
    final json =
        response.data?['data'] as Map<String, dynamic>? ?? <String, dynamic>{};
    return BillingInvoice.fromJson(json);
  }

  Future<List<BillingPayment>> listPayments() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/financial/my/payments',
      queryParameters: {'per_page': 50},
    );
    final data = response.data?['data'] as List<dynamic>? ?? [];
    return data
        .map((e) => BillingPayment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<BillingStatement>> listStatements() async {
    final response = await _dio.get<Map<String, dynamic>>('/financial/my/statements');
    final data = response.data?['data'] as List<dynamic>? ?? [];
    return data
        .map((e) => BillingStatement.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> downloadStatementPdf(String statementId) async {
    await _downloadPdf(
      '/financial/my/statements/$statementId/pdf',
      'statement-$statementId.pdf',
    );
  }

  Future<String> createInvoiceCheckout(String invoiceId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/financial/my/invoices/$invoiceId/checkout',
    );
    final data = response.data?['data'] as Map<String, dynamic>? ?? {};
    final url = data['checkout_url'] as String?;
    if (url == null || url.isEmpty) {
      throw Exception('Checkout URL was not returned.');
    }
    return url;
  }

  Future<Map<String, dynamic>> fetchInvoicePaymentSession(String invoiceId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/financial/my/invoices/$invoiceId/payment-session',
    );
    return response.data?['data'] as Map<String, dynamic>? ?? {};
  }

  Future<void> openInvoiceCheckout(String invoiceId) async {
    final url = await createInvoiceCheckout(invoiceId);
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not open payment checkout.');
    }
  }

  Future<void> downloadInvoicePdf(String invoiceId, String invoiceNumber) async {
    await _downloadPdf(
      '/financial/my/invoices/$invoiceId/pdf',
      '$invoiceNumber.pdf',
    );
  }

  Future<void> _downloadPdf(String path, String filename) async {
    final response = await _dio.get<List<int>>(
      path,
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) {
      throw Exception('PDF download failed.');
    }
    final file = File('${Directory.systemTemp.path}/$filename');
    await file.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(file.path)], text: filename);
  }
}
