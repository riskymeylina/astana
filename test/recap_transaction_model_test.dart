import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/buyer_record_model.dart';
import 'package:mobile/models/purchase_order_model.dart';
import 'package:mobile/models/recap_transaction_model.dart';

PurchaseOrderModel _order({
  int id = 1,
  int propertyId = 20,
  String status = 'confirmed',
  String? midtransPaymentStatus = 'simulated',
  String? midtransEnvironment,
  bool isSandboxSimulated = true,
  int? processedByUserId,
  String? processedAt = '2026-01-03T00:00:00Z',
}) => PurchaseOrderModel(
  id: id,
  buyerUserId: 10,
  buyerRecordId: 7,
  propertyId: propertyId,
  propertyTitle: 'Properti demo',
  propertyLocation: 'Jakarta',
  propertyThumbnailUrl: null,
  propertyPrice: 250000000,
  paymentMethod: 'QRIS',
  paymentAccountNumber: null,
  paymentAccountName: null,
  paymentBankNote: null,
  paymentAmount: 250000000,
  paymentDueAt: null,
  cancelledAt: null,
  buyerNameSnapshot: 'Pembeli demo',
  buyerPhoneSnapshot: null,
  buyerAddressSnapshot: null,
  notes: null,
  status: status,
  paymentProofUrl: null,
  paymentProofUploadedAt: null,
  processedByUserId: processedByUserId,
  processedByName: 'Sandbox Simulation',
  rejectionReason: null,
  processedAt: processedAt,
  midtransOrderId: 'ASTANA-1',
  midtransEnvironment: midtransEnvironment,
  midtransPaymentStatus: midtransPaymentStatus,
  isSandboxSimulated: isSandboxSimulated,
  createdAt: '2026-01-03T00:00:00Z',
  updatedAt: '2026-01-03T00:00:00Z',
);

HistoricalSale _historicalSale({
  String status = 'completed',
  DateTime? transactionDate,
}) => HistoricalSale(
  id: 2,
  buyerRecordId: 7,
  propertyId: 20,
  propertyNameSnapshot: 'Properti demo',
  transactionDate: transactionDate ?? DateTime.utc(2025, 12, 1),
  transactionValue: 275000000,
  paymentMethod: 'Transfer',
  status: status,
  recordedByUserId: 1,
  buyerFullName: 'Pembeli demo',
);

void main() {
  test('sandbox simulations are not counted as confirmed revenue', () {
    final transactions = RecapTransaction.combine(
      orders: [_order()],
      historicalSales: const [],
    );

    expect(transactions, hasLength(1));
    expect(transactions.single.isConfirmed, isFalse);
  });

  test('a simulated order does not hide a matching historical sale', () {
    final transactions = RecapTransaction.combine(
      orders: [_order()],
      historicalSales: [_historicalSale()],
    );

    expect(transactions, hasLength(1));
    expect(transactions.single.isHistorical, isTrue);
    expect(transactions.single.isConfirmed, isTrue);
    expect(transactions.single.amount, 275000000);
  });

  test('Sandbox settlement confirmed by staff is not counted as revenue', () {
    final order = _order(
      midtransPaymentStatus: 'sandbox_settlement',
      isSandboxSimulated: false,
      processedByUserId: 8,
    );
    final transaction = RecapTransaction.fromOrder(order);

    expect(transaction.isConfirmed, isFalse);
    expect(order.midtransDisplayStatus, 'Dikonfirmasi Staf');
  });

  test('Sandbox settlement does not replace matching completed history', () {
    final transactions = RecapTransaction.combine(
      orders: [
        _order(
          midtransPaymentStatus: 'sandbox_settlement',
          isSandboxSimulated: false,
        ),
      ],
      historicalSales: [_historicalSale()],
    );

    expect(transactions, hasLength(1));
    expect(transactions.single.isHistorical, isTrue);
    expect(transactions.single.isConfirmed, isTrue);
    expect(transactions.single.amount, 275000000);
  });

  test('staff confirmation takes precedence over a stale gateway status', () {
    expect(
      _order(
        midtransPaymentStatus: 'pending',
        isSandboxSimulated: false,
      ).midtransDisplayStatus,
      'Lunas',
    );
  });

  test('valid settlement in review counts as revenue but not sold', () {
    final transaction = RecapTransaction.fromOrder(
      _order(
        id: 1,
        propertyId: 20,
        status: 'payment_review',
        midtransPaymentStatus: 'settlement',
        midtransEnvironment: 'production',
        isSandboxSimulated: false,
      ),
    );

    expect(transaction.isConfirmed, isFalse);
    expect(transaction.isRevenue, isTrue);
  });

  test('Sandbox settlement in review is not counted as real revenue', () {
    final transaction = RecapTransaction.fromOrder(
      _order(
        status: 'payment_review',
        midtransPaymentStatus: 'sandbox_settlement',
        isSandboxSimulated: false,
      ),
    );

    expect(transaction.isRevenue, isFalse);
  });

  test('unknown legacy settlement is awaiting staff confirmation', () {
    final transaction = RecapTransaction.fromOrder(
      _order(midtransPaymentStatus: 'settlement', isSandboxSimulated: false),
    );

    expect(transaction.status, 'payment_review');
    expect(transaction.isConfirmed, isFalse);
    expect(transaction.isRevenue, isFalse);
    expect(
      transaction.order!.midtransDisplayStatus,
      'Menunggu Konfirmasi Staf',
    );
  });

  test('staff confirmation verifies an unknown-environment settlement', () {
    final transaction = RecapTransaction.fromOrder(
      _order(
        midtransPaymentStatus: 'settlement',
        isSandboxSimulated: false,
        processedByUserId: 8,
      ),
    );

    expect(transaction.status, 'confirmed');
    expect(transaction.isConfirmed, isTrue);
    expect(transaction.isRevenue, isTrue);
  });

  test('local summary counts unknown settlements as review, not revenue', () {
    final summary = RecapTransactionSummary.fromData(
      orders: [
        _order(
          status: 'payment_review',
          midtransPaymentStatus: 'settlement',
          midtransEnvironment: 'production',
          isSandboxSimulated: false,
        ),
        _order(
          id: 2,
          propertyId: 21,
          status: 'confirmed',
          midtransPaymentStatus: 'settlement',
          isSandboxSimulated: false,
        ),
        _order(
          id: 3,
          propertyId: 22,
          status: 'confirmed',
          midtransPaymentStatus: 'settlement',
          isSandboxSimulated: false,
          processedByUserId: 8,
        ),
      ],
      historicalSales: const [],
    );

    expect(summary.totalRevenue, 500000000);
    expect(summary.soldUnits, 1);
    expect(summary.paymentReviewTransactions, 2);
    expect(summary.paymentReviewRevenue, 250000000);
  });

  test('payment review and pending historical sale have equal priority', () {
    final transactions = RecapTransaction.combine(
      orders: [
        _order(
          status: 'payment_review',
          midtransPaymentStatus: 'pending',
          isSandboxSimulated: false,
        ),
      ],
      historicalSales: [
        _historicalSale(
          status: 'pending',
          transactionDate: DateTime.utc(2025, 12, 1),
        ),
      ],
    );

    expect(transactions, hasLength(1));
    expect(transactions.single.isHistorical, isFalse);
  });
}
