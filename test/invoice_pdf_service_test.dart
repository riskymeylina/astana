import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/purchase_order_model.dart';
import 'package:mobile/services/invoice_pdf_service.dart';

void main() {
  test('transaction proof builds a downloadable PDF', () async {
    final order = PurchaseOrderModel.fromJson({
      'id': 42,
      'propertyId': 5,
      'propertyTitle': 'Hunian Contoh',
      'propertyLocation': 'Yogyakarta',
      'propertyPrice': 350000000,
      'paymentMethod': 'QRIS',
      'paymentAmount': 350000000,
      'buyerNameSnapshot': 'Angelina',
      'status': 'confirmed',
      'midtransTransactionId': 'txn-42',
      'midtransPaymentStatus': 'settlement',
      'processedAt': '2026-12-19T01:00:00.000Z',
      'createdAt': '2026-12-18T10:00:00.000Z',
    });

    final bytes = await InvoicePdfService().buildTransactionProof(order);

    expect(utf8.decode(bytes.take(4).toList()), '%PDF');
  });
}
