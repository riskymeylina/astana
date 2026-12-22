import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/services/purchase_service.dart';

void main() {
  final service = PurchaseService();

  test('parses an empty purchase-status response', () {
    expect(service.parseOrders('{"purchases":[]}'), isEmpty);
  });

  test('rejects a response without the purchases contract', () {
    expect(
      () => service.parseOrders('{"orders":[]}'),
      throwsA(isA<FormatException>()),
    );
  });
}
