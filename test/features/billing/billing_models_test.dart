import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/billing/models/billing_models.dart';

void main() {
  test('parses payer scope and payer user on charges and invoices', () {
    final charge = FinancialCharge.fromJson({
      'id': 'c1',
      'charge_type': 'monthly_fee',
      'charge_type_label': 'Monthly fee',
      'status': 'pending',
      'amount': 125.5,
      'title': 'Monthly fee',
      'payer_scope': 'current_occupant',
      'payer_user_id': '42',
      'payer_user': {
        'id': '42',
        'name': 'Taylor Resident',
        'email': 'taylor@example.com',
      },
    });

    expect(charge.payerScope, 'current_occupant');
    expect(charge.payerUserId, '42');
    expect(charge.payerUser?.name, 'Taylor Resident');
    expect(charge.payerUser?.email, 'taylor@example.com');

    final invoice = BillingInvoice.fromJson({
      'id': 'i1',
      'invoice_number': 'FIN-2026-0001',
      'status': 'issued',
      'subtotal': 125.5,
      'balance_due': 125.5,
      'payer_scope': 'specific_user',
      'payer_user_id': '42',
      'payer_user': {
        'id': '42',
        'name': 'Taylor Resident',
        'email': 'taylor@example.com',
      },
      'items': [],
      'payments': [],
    });

    expect(invoice.payerScope, 'specific_user');
    expect(invoice.payerUserId, '42');
    expect(invoice.payerUser?.name, 'Taylor Resident');
  });
}
