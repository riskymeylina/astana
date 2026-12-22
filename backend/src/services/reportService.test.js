const assert = require('node:assert/strict');
const test = require('node:test');

const reportService = require('./reportService');

test('shared transaction aggregation deduplicates online/history and excludes simulated money', () => {
  const onlineRows = [
    {
      id: 1,
      buyer_user_id: 7,
      buyer_record_id: 12,
      property_id: 30,
      status: 'confirmed',
      payment_amount: 250000000,
      midtrans_payment_status: 'settlement',
      midtrans_environment: 'production',
      processed_at: '2026-01-02T00:00:00Z',
    },
    {
      id: 2,
      buyer_user_id: 8,
      buyer_record_id: 13,
      property_id: 31,
      status: 'confirmed',
      payment_amount: 300000000,
      midtrans_payment_status: 'simulated',
      processed_at: '2026-01-03T00:00:00Z',
    },
    {
      id: 3,
      buyer_user_id: 9,
      property_id: 32,
      status: 'pending_payment',
      payment_amount: 100000000,
      created_at: '2026-01-04T00:00:00Z',
    },
  ];
  const historicalRows = [
    {
      id_historical_sale: 4,
      buyer_record_id: 12,
      property_id: 30,
      status: 'completed',
      transaction_value: 250000000,
      transaction_date: '2025-12-01',
    },
  ];

  const summary = reportService.aggregateTransactions(onlineRows, historicalRows);

  assert.equal(summary.totalTransactions, 3);
  assert.equal(summary.confirmedTransactions, 1);
  assert.equal(summary.completedHistoricalTransactions, 0);
  assert.equal(summary.soldUnits, 1);
  assert.equal(summary.totalRevenue, 250000000);
  assert.equal(summary.confirmedRevenue, 250000000);
});

test('distinct manual buyer records are not merged by their shared recording account', () => {
  const summary = reportService.aggregateTransactions(
    [
      {
        id: 1,
        buyer_user_id: 1,
        buyer_record_id: 12,
        buyer_name_snapshot: 'Company Buyer One',
        buyer_phone_snapshot: '081200000001',
        property_id: 30,
        status: 'confirmed',
        payment_amount: 495000000,
        processed_at: '2026-01-02T00:00:00Z',
      },
      {
        id: 2,
        buyer_user_id: 1,
        buyer_record_id: 13,
        buyer_name_snapshot: 'Company Buyer Two',
        buyer_phone_snapshot: '081200000002',
        property_id: 31,
        status: 'confirmed',
        payment_amount: 495000000,
        processed_at: '2026-01-03T00:00:00Z',
      },
    ],
    [
      {
        id_historical_sale: 3,
        buyer_record_id: 12,
        buyer_name_snapshot: 'Company Buyer One',
        buyer_phone: '081200000001',
        property_id: 30,
        status: 'completed',
        transaction_value: 495000000,
        transaction_date: '2025-12-01',
      },
      {
        id_historical_sale: 4,
        buyer_record_id: 13,
        buyer_name_snapshot: 'Company Buyer Two',
        buyer_phone: '081200000002',
        property_id: 31,
        status: 'completed',
        transaction_value: 495000000,
        transaction_date: '2025-12-02',
      },
    ],
  );

  assert.equal(summary.totalTransactions, 2);
  assert.equal(summary.uniqueTransactingBuyers, 2);
  assert.equal(summary.soldUnits, 2);
  assert.equal(summary.totalRevenue, 990000000);
});

test('a simulated online confirmation cannot replace a completed historical sale', () => {
  const summary = reportService.aggregateTransactions(
    [{
      id: 2,
      buyer_record_id: 13,
      property_id: 31,
      status: 'confirmed',
      payment_amount: 300000000,
      midtrans_payment_status: 'simulated',
      processed_at: '2026-01-03T00:00:00Z',
    }],
    [{
      id_historical_sale: 4,
      buyer_record_id: 13,
      property_id: 31,
      status: 'completed',
      transaction_value: 275000000,
      transaction_date: '2025-12-01',
    }],
  );

  assert.equal(summary.totalTransactions, 1);
  assert.equal(summary.confirmedTransactions, 0);
  assert.equal(summary.completedHistoricalTransactions, 1);
  assert.equal(summary.totalRevenue, 275000000);
});

test('a Sandbox settlement confirmed by staff is excluded from real revenue', () => {
  const summary = reportService.aggregateTransactions(
    [{
      id: 8,
      buyer_record_id: 17,
      property_id: 39,
      status: 'confirmed',
      payment_amount: 180000000,
      midtrans_payment_status: 'sandbox_settlement',
      processed_at: '2026-01-03T00:00:00Z',
    }],
    [],
  );

  assert.equal(summary.confirmedTransactions, 0);
  assert.equal(summary.soldUnits, 0);
  assert.equal(summary.totalRevenue, 0);
});

test('a real settlement in payment review counts as revenue but not as a sale', () => {
  const summary = reportService.aggregateTransactions(
    [
      {
        id: 21,
        buyer_record_id: 31,
        property_id: 41,
        status: 'confirmed',
        payment_amount: 100000000,
        midtrans_payment_status: 'settlement',
        midtrans_environment: 'production',
      },
      {
        id: 22,
        buyer_record_id: 32,
        property_id: 42,
        status: 'payment_review',
        payment_amount: 250000000,
        midtrans_payment_status: 'settlement',
        midtrans_environment: 'production',
      },
      {
        id: 23,
        buyer_record_id: 33,
        property_id: 43,
        status: 'payment_review',
        payment_amount: 300000000,
        midtrans_payment_status: 'sandbox_settlement',
      },
      {
        id: 24,
        buyer_record_id: 34,
        property_id: 44,
        status: 'payment_review',
        payment_amount: 400000000,
        midtrans_payment_status: 'pending',
      },
    ],
    [],
  );

  assert.equal(summary.confirmedTransactions, 1);
  assert.equal(summary.paymentReviewTransactions, 1);
  assert.equal(summary.paymentReviewRevenue, 250000000);
  assert.equal(summary.soldUnits, 1);
  assert.equal(summary.totalRevenue, 350000000);
});

test('payment-review receipts remain visible when the matching sale is historical', () => {
  const summary = reportService.aggregateTransactions(
    [{
      id: 25,
      buyer_record_id: 35,
      property_id: 45,
      status: 'payment_review',
      payment_amount: 180000000,
      midtrans_payment_status: 'settlement',
      midtrans_environment: 'production',
    }],
    [{
      id_historical_sale: 26,
      buyer_record_id: 35,
      property_id: 45,
      status: 'completed',
      transaction_value: 150000000,
    }],
  );

  assert.equal(summary.totalTransactions, 1);
  assert.equal(summary.soldUnits, 1);
  assert.equal(summary.paymentReviewTransactions, 1);
  assert.equal(summary.paymentReviewRevenue, 180000000);
  assert.equal(summary.totalRevenue, 330000000);
});

test('unknown legacy QRIS settlement needs staff confirmation before revenue or sold metrics', () => {
  const rows = [
    {
      id: 31,
      property_id: 51,
      payment_method: 'QRIS',
      status: 'confirmed',
      payment_amount: 120000000,
      midtrans_payment_status: 'settlement',
      midtrans_environment: null,
      processed_by_user_id: null,
    },
    {
      id: 32,
      property_id: 52,
      payment_method: 'QRIS',
      status: 'payment_review',
      payment_amount: 80000000,
      midtrans_payment_status: 'capture',
      midtrans_environment: null,
      processed_by_user_id: null,
    },
    {
      id: 33,
      property_id: 53,
      payment_method: 'QRIS',
      status: 'confirmed',
      payment_amount: 90000000,
      midtrans_payment_status: 'settlement',
      midtrans_environment: null,
      processed_by_user_id: 7,
    },
    {
      id: 34,
      property_id: 54,
      payment_method: 'QRIS',
      status: 'payment_review',
      payment_amount: 70000000,
      midtrans_payment_status: 'settlement',
      midtrans_environment: 'production',
      processed_by_user_id: null,
    },
    {
      id: 35,
      property_id: 55,
      payment_method: 'QRIS',
      status: 'confirmed',
      payment_amount: 50000000,
      midtrans_payment_status: 'settlement',
      midtrans_environment: 'sandbox',
      processed_by_user_id: 9,
    },
  ];

  const summary = reportService.aggregateTransactions(rows, []);

  assert.equal(summary.confirmedTransactions, 1);
  assert.equal(summary.paymentReviewTransactions, 3);
  assert.equal(summary.paymentReviewRevenue, 70000000);
  assert.equal(summary.soldUnits, 1);
  assert.equal(summary.totalRevenue, 160000000);
});
