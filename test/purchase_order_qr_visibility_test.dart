import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/purchase_order_model.dart';

PurchaseOrderModel _purchase({
  String status = 'pending_payment',
  String environment = 'production',
}) => PurchaseOrderModel.fromJson({
  'id': 42,
  'propertyId': 5,
  'propertyTitle': 'Hunian Contoh',
  'propertyLocation': 'Yogyakarta',
  'propertyPrice': 350000000,
  'paymentMethod': 'QRIS',
  'paymentAmount': 350000000,
  'buyerNameSnapshot': 'Angelina',
  'status': status,
  'midtransEnvironment': environment,
  'midtransQrUrl': 'https://example.test/qr',
  'midtransPaymentStatus': 'pending',
});

void main() {
  test('payment QR is visible only for pending non-sandbox QRIS orders', () {
    expect(_purchase().shouldDisplayPaymentQr, isTrue);
    expect(_purchase(status: 'confirmed').shouldDisplayPaymentQr, isFalse);
    expect(_purchase(environment: 'sandbox').shouldDisplayPaymentQr, isFalse);
  });
}
