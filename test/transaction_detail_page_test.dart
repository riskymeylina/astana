import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/models/purchase_order_model.dart';
import 'package:mobile/screens/admin/transaction_detail_page.dart';

PurchaseOrderModel _order(String paymentMethod) => PurchaseOrderModel.fromJson({
  'id': 42,
  'propertyId': 5,
  'propertyTitle': 'Hunian Contoh',
  'propertyLocation': 'Yogyakarta',
  'propertyPrice': 350000000,
  'paymentMethod': paymentMethod,
  'paymentAmount': 350000000,
  'buyerNameSnapshot': 'Pembeli Contoh',
  'status': 'confirmed',
  'createdAt': '2026-12-18T10:00:00.000Z',
});

void main() {
  testWidgets('QRIS transactions do not show a receipt proof card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: TransactionDetailPage(transaction: _order('QRIS'))),
    );

    expect(find.text('Bukti Transfer'), findsNothing);
    expect(find.text('Bukti Kwitansi'), findsNothing);
    expect(find.text('Informasi Properti'), findsOneWidget);
    expect(find.text('Ringkasan Transaksi'), findsOneWidget);
    expect(find.text('Riwayat Transaksi'), findsOneWidget);
    final invoiceButton = tester.getRect(find.text('Cetak Invoice'));
    expect(invoiceButton.right, greaterThan(1500));
    expect(invoiceButton.bottom, greaterThan(800));
  });

  testWidgets('cash transactions identify uploaded proof as a receipt', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: TransactionDetailPage(transaction: _order('Cash Payment')),
      ),
    );

    expect(find.text('Bukti Kwitansi'), findsOneWidget);
    expect(find.text('Belum ada kwitansi'), findsOneWidget);
    expect(find.text('Bukti Transfer'), findsNothing);
  });
}
