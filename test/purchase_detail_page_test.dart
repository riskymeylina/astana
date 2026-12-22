import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/models/buyer_record_model.dart';
import 'package:mobile/screens/purchases/purchase_detail_page.dart';

void main() {
  testWidgets('buyer and payment cards have matching desktop dimensions', (
    tester,
  ) async {
    await initializeDateFormatting('id_ID');
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final sale = HistoricalSale(
      id: 1,
      buyerRecordId: 1,
      propertyId: 1,
      propertyNameSnapshot: 'Rumah Contoh',
      transactionValue: 350000000,
      paymentMethod: 'QRIS',
      status: 'completed',
      recordedByUserId: 1,
      buyerFullName: 'Pembeli Contoh',
      buyerPhone: '081234567890',
      propertyTitleCurrent: 'Rumah Contoh',
      propertyLocation: 'Klaten',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PurchaseDetailPage(purchaseId: 1, historicalSale: sale),
      ),
    );
    await tester.pumpAndSettle();

    final buyerCard = find
        .ancestor(
          of: find.text('Data Pembeli'),
          matching: find.byType(Container),
        )
        .first;
    final paymentCard = find
        .ancestor(
          of: find.text('Informasi Pembayaran'),
          matching: find.byType(Container),
        )
        .first;
    final buyerSize = tester.getSize(buyerCard);
    final paymentSize = tester.getSize(paymentCard);

    expect(buyerSize.width, closeTo(paymentSize.width, 0.1));
    expect(buyerSize.height, closeTo(paymentSize.height, 0.1));
  });
}
