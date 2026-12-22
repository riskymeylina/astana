import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/models/purchase_order_model.dart';
import 'package:mobile/screens/purchases/widgets/payment_info_card.dart';

void main() {
  testWidgets('shows full property total and separate Sandbox QR test amount', (
    tester,
  ) async {
    final order = PurchaseOrderModel(
      id: 1,
      propertyId: 1,
      propertyTitle: 'Properti Demo',
      propertyLocation: 'Yogyakarta',
      propertyThumbnailUrl: null,
      propertyPrice: 250000000,
      paymentMethod: 'QRIS',
      paymentAccountNumber: null,
      paymentAccountName: null,
      paymentBankNote: null,
      paymentAmount: 250000000,
      paymentDueAt: null,
      cancelledAt: null,
      buyerNameSnapshot: 'Pembeli',
      buyerPhoneSnapshot: null,
      buyerAddressSnapshot: null,
      notes: null,
      status: 'pending_payment',
      paymentProofUrl: null,
      paymentProofUploadedAt: null,
      processedByUserId: null,
      processedByName: null,
      rejectionReason: null,
      processedAt: null,
      midtransOrderId: 'ASTANA-1-123',
      midtransTransactionId: 'transaction-1',
      midtransQrUrl: null,
      midtransPaymentStatus: 'pending',
      midtransExpiryTime: null,
      midtransGrossAmount: 1000000,
      isSandboxSimulationAvailable: true,
      createdAt: null,
      updatedAt: null,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaymentInfoCard(
            order: order,
            formatPrice: (value) => 'IDR ${value.toStringAsFixed(0)}',
            formatDate: (_) => '-',
            statusLabel: (status) => status,
          ),
        ),
      ),
    );

    expect(find.text('IDR 250000000'), findsOneWidget);
    expect(find.text('Nominal QR Sandbox: IDR 1000000'), findsOneWidget);
    expect(
      find.textContaining('Nominal QR bukan pelunasan total properti'),
      findsOneWidget,
    );
    expect(find.text('QRIS Sandbox (Demo)'), findsNothing);
  });
}
