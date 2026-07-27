class BillingReminderHistoryEntry {
  const BillingReminderHistoryEntry({
    required this.id,
    required this.reminderType,
    required this.reminderTypeLabel,
    this.invoiceNumber,
    this.sentAt,
    this.deliveryStatus,
  });

  final String id;
  final String reminderType;
  final String reminderTypeLabel;
  final String? invoiceNumber;
  final DateTime? sentAt;
  final String? deliveryStatus;

  factory BillingReminderHistoryEntry.fromJson(Map<String, dynamic> json) {
    return BillingReminderHistoryEntry(
      id: json['id'] as String,
      reminderType: json['reminder_type'] as String? ?? '',
      reminderTypeLabel: json['reminder_type_label'] as String? ?? '',
      invoiceNumber: json['invoice_number'] as String?,
      sentAt: _parseDate(json['sent_at']),
      deliveryStatus: json['delivery_status'] as String?,
    );
  }
}

class OldestUnpaidInvoice {
  const OldestUnpaidInvoice({
    required this.id,
    required this.invoiceNumber,
    required this.balanceDue,
    required this.daysOverdue,
    this.dueDate,
  });

  final String id;
  final String invoiceNumber;
  final double balanceDue;
  final int daysOverdue;
  final DateTime? dueDate;

  factory OldestUnpaidInvoice.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const OldestUnpaidInvoice(
        id: '',
        invoiceNumber: '',
        balanceDue: 0,
        daysOverdue: 0,
      );
    }
    return OldestUnpaidInvoice(
      id: json['id'] as String? ?? '',
      invoiceNumber: json['invoice_number'] as String? ?? '',
      balanceDue: (json['balance_due'] as num?)?.toDouble() ?? 0,
      daysOverdue: json['days_overdue'] as int? ?? 0,
      dueDate: _parseDate(json['due_date']),
    );
  }
}

class ResidentBillingSummary {
  const ResidentBillingSummary({
    required this.currentBalance,
    required this.outstandingCharges,
    required this.paidAmount,
    required this.overdueAmount,
    required this.openInvoicesCount,
    required this.currency,
    this.unitId,
    this.pastDueAmount = 0,
    this.daysOverdue = 0,
    this.billingStatus = 'current',
    this.billingStatusLabel = 'Current',
    this.oldestUnpaidInvoice,
    this.reminderHistory = const [],
  });

  final double currentBalance;
  final double outstandingCharges;
  final double paidAmount;
  final double overdueAmount;
  final int openInvoicesCount;
  final String currency;
  final String? unitId;
  final double pastDueAmount;
  final int daysOverdue;
  final String billingStatus;
  final String billingStatusLabel;
  final OldestUnpaidInvoice? oldestUnpaidInvoice;
  final List<BillingReminderHistoryEntry> reminderHistory;

  factory ResidentBillingSummary.fromJson(Map<String, dynamic> json) {
    final remindersJson = json['reminder_history'] as List<dynamic>? ?? [];
    final oldestJson = json['oldest_unpaid_invoice'] as Map<String, dynamic>?;

    return ResidentBillingSummary(
      currentBalance: (json['current_balance'] as num?)?.toDouble() ?? 0,
      outstandingCharges:
          (json['outstanding_charges'] as num?)?.toDouble() ?? 0,
      paidAmount: (json['paid_amount'] as num?)?.toDouble() ?? 0,
      overdueAmount: (json['overdue_amount'] as num?)?.toDouble() ?? 0,
      openInvoicesCount: json['open_invoices'] as int? ?? 0,
      currency: json['currency'] as String? ?? 'USD',
      unitId: json['unit_id'] as String?,
      pastDueAmount: (json['past_due_amount'] as num?)?.toDouble() ?? 0,
      daysOverdue: json['days_overdue'] as int? ?? 0,
      billingStatus: json['billing_status'] as String? ?? 'current',
      billingStatusLabel: json['billing_status_label'] as String? ?? 'Current',
      oldestUnpaidInvoice: oldestJson != null
          ? OldestUnpaidInvoice.fromJson(oldestJson)
          : null,
      reminderHistory: remindersJson
          .map(
            (e) =>
                BillingReminderHistoryEntry.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}

class FinancialCharge {
  const FinancialCharge({
    required this.id,
    required this.chargeType,
    required this.chargeTypeLabel,
    required this.status,
    required this.amount,
    required this.title,
    required this.payerScope,
    this.description,
    this.dueDate,
    this.createdAt,
    this.invoiceId,
    this.payerUserId,
    this.payerUser,
  });

  final String id;
  final String chargeType;
  final String chargeTypeLabel;
  final String status;
  final double amount;
  final String title;
  final String payerScope;
  final String? description;
  final DateTime? dueDate;
  final DateTime? createdAt;
  final String? invoiceId;
  final String? payerUserId;
  final BillingUser? payerUser;

  factory FinancialCharge.fromJson(Map<String, dynamic> json) {
    return FinancialCharge(
      id: json['id'] as String,
      chargeType: json['charge_type'] as String? ?? 'other',
      chargeTypeLabel: json['charge_type_label'] as String? ?? 'Charge',
      status: json['status'] as String? ?? 'pending',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      title: json['title'] as String? ?? 'Charge',
      payerScope: json['payer_scope'] as String? ?? 'owner',
      description: json['description'] as String?,
      dueDate: _parseDate(json['due_date']),
      createdAt: _parseDate(json['created_at']),
      invoiceId: json['invoice_id'] as String?,
      payerUserId: json['payer_user_id']?.toString(),
      payerUser: json['payer_user'] is Map<String, dynamic>
          ? BillingUser.fromJson(json['payer_user'] as Map<String, dynamic>)
          : null,
    );
  }
}

class BillingInvoiceItem {
  const BillingInvoiceItem({
    required this.id,
    required this.title,
    required this.amount,
    this.description,
  });

  final String id;
  final String title;
  final double amount;
  final String? description;

  factory BillingInvoiceItem.fromJson(Map<String, dynamic> json) {
    return BillingInvoiceItem(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Item',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      description: json['description'] as String?,
    );
  }
}

class BillingInvoice {
  const BillingInvoice({
    required this.id,
    required this.invoiceNumber,
    required this.status,
    required this.subtotal,
    required this.balanceDue,
    required this.payerScope,
    this.issueDate,
    this.dueDate,
    this.items = const [],
    this.payments = const [],
    this.payerUserId,
    this.payerUser,
  });

  final String id;
  final String invoiceNumber;
  final String status;
  final double subtotal;
  final double balanceDue;
  final String payerScope;
  final DateTime? issueDate;
  final DateTime? dueDate;
  final List<BillingInvoiceItem> items;
  final List<BillingPayment> payments;
  final String? payerUserId;
  final BillingUser? payerUser;

  factory BillingInvoice.fromJson(Map<String, dynamic> json) {
    final itemsJson = json['items'] as List<dynamic>? ?? [];
    final paymentsJson = json['payments'] as List<dynamic>? ?? [];

    return BillingInvoice(
      id: json['id'] as String,
      invoiceNumber: json['invoice_number'] as String? ?? '',
      status: json['status'] as String? ?? 'issued',
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
      balanceDue: (json['balance_due'] as num?)?.toDouble() ?? 0,
      payerScope: json['payer_scope'] as String? ?? 'owner',
      issueDate: _parseDate(json['issue_date']),
      dueDate: _parseDate(json['due_date']),
      items: itemsJson
          .map((e) => BillingInvoiceItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      payments: paymentsJson
          .map((e) => BillingPayment.fromJson(e as Map<String, dynamic>))
          .toList(),
      payerUserId: json['payer_user_id']?.toString(),
      payerUser: json['payer_user'] is Map<String, dynamic>
          ? BillingUser.fromJson(json['payer_user'] as Map<String, dynamic>)
          : null,
    );
  }
}

class BillingUser {
  const BillingUser({required this.id, required this.name, this.email});

  final String id;
  final String name;
  final String? email;

  factory BillingUser.fromJson(Map<String, dynamic> json) {
    return BillingUser(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String?,
    );
  }
}

class BillingPayment {
  const BillingPayment({
    required this.id,
    required this.amount,
    required this.status,
    this.paymentDate,
    this.referenceNumber,
    this.notes,
    this.invoiceNumber,
  });

  final String id;
  final double amount;
  final String status;
  final DateTime? paymentDate;
  final String? referenceNumber;
  final String? notes;
  final String? invoiceNumber;

  factory BillingPayment.fromJson(Map<String, dynamic> json) {
    final invoice = json['invoice'] as Map<String, dynamic>?;

    return BillingPayment(
      id: json['id'] as String,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      status: json['status'] as String? ?? 'completed',
      paymentDate: _parseDate(json['payment_date']),
      referenceNumber: json['reference_number'] as String?,
      notes: json['notes'] as String?,
      invoiceNumber: invoice?['invoice_number'] as String?,
    );
  }
}

class BillingStatement {
  const BillingStatement({
    required this.id,
    required this.unitId,
    required this.periodStart,
    required this.periodEnd,
    required this.periodType,
    this.sentAt,
    this.createdAt,
    this.documentId,
  });

  final String id;
  final String unitId;
  final String periodStart;
  final String periodEnd;
  final String periodType;
  final DateTime? sentAt;
  final DateTime? createdAt;
  final String? documentId;

  factory BillingStatement.fromJson(Map<String, dynamic> json) {
    return BillingStatement(
      id: json['id'] as String,
      unitId: json['unit_id'] as String,
      periodStart: json['period_start'] as String? ?? '',
      periodEnd: json['period_end'] as String? ?? '',
      periodType: json['period_type'] as String? ?? 'current_month',
      sentAt: _parseDate(json['sent_at']),
      createdAt: _parseDate(json['created_at']),
      documentId: json['document_id'] as String?,
    );
  }
}

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value as String);
}

String formatMoney(double amount, String currency) {
  final symbol = switch (currency.toUpperCase()) {
    'USD' => '\$',
    'CAD' => 'CA\$',
    'EUR' => '€',
    'GBP' => '£',
    _ => '$currency ',
  };
  return '$symbol${amount.toStringAsFixed(2)}';
}
