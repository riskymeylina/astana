const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const path = require('node:path');
const test = require('node:test');

const pool = require('../config/db');
const purchaseService = require('./purchaseService');

function installPoolStubs(
  t,
  {
    propertyStatus = 'Tersedia',
    purchaseStatus = 'pending_payment',
    paymentMethod = 'QRIS',
    midtransEnvironment = 'sandbox',
    relatedStatuses = [],
  } = {},
) {
  const originalQuery = pool.query;
  const originalExecute = pool.execute;
  const originalGetConnection = pool.getConnection;
  const state = {
    propertyStatus,
    purchaseStatus,
    paymentMethod,
    midtransEnvironment,
    midtransPaymentStatus: 'pending',
    relatedStatuses: [...relatedStatuses],
    buyerRecordId: null,
    buyerRecordInsertCount: 0,
    calls: [],
    transactions: { began: 0, committed: 0, rolledBack: 0 },
  };

  pool.query = async (sql) => {
    if (sql.includes('SHOW COLUMNS')) {
      return [[
        { Field: 'midtrans_order_id' },
        { Field: 'midtrans_gross_amount' },
        { Field: 'midtrans_environment' },
      ], []];
    }
    return [[], []];
  };

  pool.execute = async (_sql, params = []) => [[{
    id: params[0],
    status: state.purchaseStatus,
  }], []];

  pool.getConnection = async () => ({
    async beginTransaction() {
      state.transactions.began += 1;
    },
    async commit() {
      state.transactions.committed += 1;
    },
    async rollback() {
      state.transactions.rolledBack += 1;
    },
    release() {},
    async execute(sql, params = []) {
      state.calls.push({ sql, params });
      if (sql.includes('FROM users u') && sql.includes('user_buyer_profiles')) {
        return [[{
          id_user: params[0],
          name: 'Account Buyer',
          email: 'buyer@example.test',
          phone: '',
          address_line: 'Account address',
        }], []];
      }
      if (sql.includes('INSERT INTO buyer_records')) {
        if (state.buyerRecordId === null) {
          state.buyerRecordId = 612;
          state.buyerRecordInsertCount += 1;
        }
        return [{ insertId: state.buyerRecordId }, []];
      }
      if (/SELECT id_purchase, property_id\s+FROM property_purchases/.test(sql)) {
        return [[{ id_purchase: 101, property_id: 501 }], []];
      }
      if (/SELECT id_purchase, property_id, status,[\s\S]*FROM property_purchases/.test(sql)) {
        return [[{
          id_purchase: 101,
          property_id: 501,
          status: state.purchaseStatus,
          payment_method: state.paymentMethod,
          midtrans_environment: state.midtransEnvironment,
          midtrans_payment_status: state.midtransPaymentStatus,
        }], []];
      }
      if (/SELECT id_purchase\s+FROM property_purchases/.test(sql)) {
        return [
          state.relatedStatuses.map((status, index) => ({
            id_purchase: 102 + index,
            status,
          })),
          [],
        ];
      }
      if (sql.includes('SELECT status FROM properties')) {
        return [[{ status: state.propertyStatus }], []];
      }
      if (/SELECT (?:id_purchase, )?status\s+FROM property_purchases/.test(sql)) {
        const statuses = [
          ...(state.purchaseStatus === 'confirmed' ||
          ['pending_payment', 'payment_uploaded', 'payment_review'].includes(state.purchaseStatus)
            ? [{ id_purchase: 101, status: state.purchaseStatus }]
            : []),
          ...state.relatedStatuses.map((status, index) => ({
            id_purchase: 102 + index,
            status,
          })),
        ];
        return [statuses, []];
      }
      if (sql.includes("SET status = 'cancelled'")) {
        if (state.purchaseStatus !== 'pending_payment') return [{ affectedRows: 0 }, []];
        state.purchaseStatus = 'cancelled';
        return [{ affectedRows: 1 }, []];
      }
      if (sql.includes("SET status = 'payment_review'")) {
        state.purchaseStatus = 'payment_review';
        state.midtransPaymentStatus = sql.includes("midtrans_environment = 'sandbox'")
          ? params[0]
          : 'settlement';
        return [{ affectedRows: 1 }, []];
      }
      if (sql.includes('UPDATE property_purchases') && sql.includes('SET status = ?,')) {
        if (!['pending_payment', 'payment_uploaded', 'payment_review'].includes(state.purchaseStatus)) {
          return [{ affectedRows: 0 }, []];
        }
        state.purchaseStatus = params[0];
        return [{ affectedRows: 1 }, []];
      }
      if (sql.includes('UPDATE properties SET status = ?')) {
        state.propertyStatus = params[0];
        return [{ affectedRows: 1 }, []];
      }
      if (sql.includes("SET status = 'Sedang Dibooking'")) {
        state.propertyStatus = 'Sedang Dibooking';
        return [{ affectedRows: 1 }, []];
      }
      if (sql.includes('INSERT INTO property_purchases')) {
        state.calls.push({ sql: 'inserted', params });
        return [{ insertId: 321 }, []];
      }
      throw new Error(`Unexpected SQL in test: ${sql}`);
    },
  });

  t.after(() => {
    pool.query = originalQuery;
    pool.execute = originalExecute;
    pool.getConnection = originalGetConnection;
  });
  return state;
}

test('creating a purchase reserves an available property within the insert transaction', async (t) => {
  const state = installPoolStubs(t);

  await purchaseService.createPurchase({
    buyerUserId: 7,
    propertyId: 501,
    paymentMethod: 'Cash Payment',
    buyerNameSnapshot: 'Pembeli',
  });

  const lockIndex = state.calls.findIndex((call) =>
    call.sql.includes('SELECT status FROM properties'),
  );
  const insertIndex = state.calls.findIndex((call) => call.sql === 'inserted');
  assert.ok(lockIndex >= 0);
  assert.ok(insertIndex > lockIndex);
  assert.equal(state.propertyStatus, 'Sedang Dibooking');
  assert.equal(state.transactions.committed, 1);
});

test('creating a QRIS purchase persists its Midtrans environment', async (t) => {
  const state = installPoolStubs(t);

  await purchaseService.createPurchase({
    buyerUserId: 7,
    propertyId: 501,
    paymentMethod: 'QRIS',
    buyerNameSnapshot: 'Pembeli',
    midtransEnvironment: 'production',
  });

  const insert = state.calls.find((call) => call.sql === 'inserted');
  assert.ok(insert.sql);
  assert.match(
    state.calls.find((call) => call.sql.includes('INSERT INTO property_purchases'))
      .sql,
    /midtrans_payment_status,\s*midtrans_environment,\s*midtrans_expiry_time/i,
  );
  assert.ok(insert.params.includes('production'));
});

test('future purchases create and reuse an account-linked buyer record', async (t) => {
  const state = installPoolStubs(t);

  await purchaseService.createPurchase({
    buyerUserId: 7,
    propertyId: 501,
    paymentMethod: 'Cash Payment',
    buyerNameSnapshot: 'Order Buyer',
    buyerPhoneSnapshot: '08 1234',
    buyerAddressSnapshot: 'Order address',
  });

  state.propertyStatus = 'Tersedia';
  await purchaseService.createPurchase({
    buyerUserId: 7,
    propertyId: 502,
    paymentMethod: 'Cash Payment',
    buyerNameSnapshot: 'Order Buyer',
  });

  const buyerRecordUpserts = state.calls.filter((call) =>
    call.sql.includes('INSERT INTO buyer_records'),
  );
  const purchaseInserts = state.calls.filter((call) => call.sql === 'inserted');
  assert.equal(state.buyerRecordInsertCount, 1);
  assert.equal(buyerRecordUpserts.length, 2);
  assert.match(buyerRecordUpserts[0].sql, /ON DUPLICATE KEY UPDATE/);
  assert.match(buyerRecordUpserts[0].sql, /LAST_INSERT_ID\(id_buyer_record\)/i);
  assert.deepEqual(buyerRecordUpserts[0].params, [
    7,
    'Account Buyer',
    '08 1234',
    'buyer@example.test',
    'Order address',
    7,
  ]);
  assert.deepEqual(
    purchaseInserts.map((call) => call.params.slice(0, 2)),
    [[7, 612], [7, 612]],
  );
  assert.equal(state.transactions.committed, 2);
});

test('creating a purchase rejects a property that is sold or already reserved', async (t) => {
  const state = installPoolStubs(t, {
    propertyStatus: 'Tersedia',
    relatedStatuses: ['pending_payment'],
  });

  await assert.rejects(
    purchaseService.createPurchase({
      buyerUserId: 7,
      propertyId: 501,
      paymentMethod: 'Cash Payment',
      buyerNameSnapshot: 'Pembeli',
    }),
    { statusCode: 409 },
  );

  assert.equal(state.calls.some((call) => call.sql === 'inserted'), false);
  assert.equal(state.transactions.committed, 0);
  assert.equal(state.transactions.rolledBack, 1);
});

test('buyer-record migration only backfills missing links without rewriting order data', async () => {
  const migration = await fs.readFile(
    path.join(__dirname, '..', '..', 'migrations', '0008_link_purchases_to_buyer_records.sql'),
    'utf8',
  );

  assert.match(migration, /information_schema\.COLUMNS/i);
  assert.match(migration, /INSERT INTO buyer_records/i);
  assert.match(migration, /purchase\.buyer_record_id IS NULL/i);
  assert.match(migration, /existing_record\.linked_user_id = u\.id_user/i);
  assert.match(migration, /UPDATE property_purchases purchase[\s\S]*?SET purchase\.buyer_record_id/i);
  assert.match(migration, /WHERE purchase\.buyer_record_id IS NULL/i);
  assert.doesNotMatch(migration, /\bDELETE\s+FROM\s+(buyer_records|property_purchases|historical_sales)\b/i);
  assert.doesNotMatch(migration, /SET\s+(?:purchase\.)?status\s*=/i);
  assert.doesNotMatch(migration, /SET\s+(?:purchase\.)?payment_amount\s*=/i);
});

test('late-settlement migration only recovers cancelled QRIS orders with a matching full charge', async () => {
  const migration = await fs.readFile(
    path.join(__dirname, '../../migrations/0009_review_late_midtrans_settlements.sql'),
    'utf8',
  );

  assert.match(migration, /status = 'cancelled'/i);
  assert.match(migration, /midtrans_payment_status[\s\S]*?settlement/i);
  assert.match(migration, /midtrans_gross_amount = payment_amount/i);
  assert.doesNotMatch(migration, /sandbox_/i);
  assert.doesNotMatch(migration, /UPDATE\s+properties/i);
});

test('unknown-environment migration reviews only unprocessed legacy settlements', async () => {
  const migration = await fs.readFile(
    path.join(__dirname, '../../migrations/0010_review_unknown_midtrans_environment.sql'),
    'utf8',
  );

  assert.match(migration, /COLUMN_NAME = 'midtrans_environment'/i);
  assert.match(migration, /payment_method[\s\S]*?'QRIS'/i);
  assert.match(migration, /midtrans_payment_status[\s\S]*?'settlement', 'capture'/i);
  assert.match(migration, /processed_by_user_id IS NULL/i);
  assert.match(migration, /status = 'payment_review'/i);
  assert.doesNotMatch(migration, /SET\s+midtrans_environment\s*=/i);
  assert.doesNotMatch(migration, /processed_by_user_id\s*=/i);
});

test('cancelling an order releases a property only when no active order remains', async (t) => {
  const state = installPoolStubs(t, {
    propertyStatus: 'Sedang Dibooking',
    relatedStatuses: ['payment_uploaded'],
  });

  const purchase = await purchaseService.cancelFailedQrisPurchase(101);

  assert.equal(purchase.status, 'cancelled');
  assert.equal(state.propertyStatus, 'Sedang Dibooking');
  assert.equal(state.transactions.began, 1);
  assert.equal(state.transactions.committed, 1);
  assert.equal(state.transactions.rolledBack, 0);
  assert.ok(state.calls.findIndex((call) => call.sql.includes('FOR UPDATE')) <
    state.calls.findIndex((call) => call.sql.includes("SET status = 'cancelled'")));
});

test('cancelling the last active order atomically reopens its property', async (t) => {
  const state = installPoolStubs(t, { propertyStatus: 'Sedang Dibooking' });

  const purchase = await purchaseService.cancelFailedQrisPurchase(101);

  assert.equal(purchase.status, 'cancelled');
  assert.equal(state.propertyStatus, 'Tersedia');
  assert.equal(state.transactions.committed, 1);
});

test('cancelling an order never reopens a property with a confirmed sale', async (t) => {
  const state = installPoolStubs(t, {
    propertyStatus: 'Terjual',
    relatedStatuses: ['confirmed'],
  });

  const purchase = await purchaseService.cancelFailedQrisPurchase(101);

  assert.equal(purchase.status, 'cancelled');
  assert.equal(state.propertyStatus, 'Terjual');
});

test('a late settlement moves a cancelled purchase to review without marking it sold', async (t) => {
  const state = installPoolStubs(t, {
    propertyStatus: 'Tersedia',
    purchaseStatus: 'cancelled',
  });

  const purchase = await purchaseService.markPurchasePaymentReceivedForReview({
    id: 101,
    transactionId: 'settled-after-cancellation',
  });

  assert.equal(purchase.status, 'payment_review');
  assert.equal(state.midtransPaymentStatus, 'settlement');
  assert.equal(state.propertyStatus, 'Sedang Dibooking');
  assert.equal(state.transactions.committed, 1);
});

test('a verified Sandbox settlement moves only a pending QRIS Sandbox order to review', async (t) => {
  const state = installPoolStubs(t, { propertyStatus: 'Sedang Dibooking' });

  const purchase = await purchaseService.markSandboxPaymentReceivedForReview({
    id: 101,
    transactionId: 'sandbox-transaction',
    paymentStatus: 'sandbox_settlement',
  });

  assert.equal(purchase.status, 'payment_review');
  assert.equal(state.midtransPaymentStatus, 'sandbox_settlement');
  assert.equal(state.propertyStatus, 'Sedang Dibooking');
  assert.equal(state.transactions.committed, 1);
  assert.ok(state.calls.some((call) =>
    call.sql.includes("midtrans_environment = 'sandbox'") &&
    call.sql.includes("payment_method = 'QRIS'"),
  ));
});

test('Sandbox review transition rejects non-Sandbox, non-QRIS, and cancelled orders', async (t) => {
  for (const options of [
    { midtransEnvironment: 'production' },
    { paymentMethod: 'Cash Payment' },
    { purchaseStatus: 'cancelled' },
  ]) {
    await t.test(JSON.stringify(options), async (subtest) => {
      const state = installPoolStubs(subtest, options);
      const purchase = await purchaseService.markSandboxPaymentReceivedForReview({
        id: 101,
        transactionId: 'sandbox-transaction',
        paymentStatus: 'sandbox_settlement',
      });

      assert.equal(purchase, null);
      assert.notEqual(state.purchaseStatus, 'payment_review');
      assert.equal(
        state.calls.some((call) => call.sql.includes("SET status = 'payment_review'")),
        false,
      );
    });
  }
});

test('a late settlement stays in review when the property is already sold or reserved', async (t) => {
  for (const { propertyStatus, relatedStatuses } of [
    { propertyStatus: 'Terjual', relatedStatuses: [] },
    { propertyStatus: 'Terjual', relatedStatuses: ['confirmed'] },
    { propertyStatus: 'Sedang Dibooking', relatedStatuses: ['pending_payment'] },
  ]) {
    await t.test(propertyStatus, async (subtest) => {
      const state = installPoolStubs(subtest, {
        propertyStatus,
        purchaseStatus: 'cancelled',
        relatedStatuses,
      });

      const purchase = await purchaseService.markPurchasePaymentReceivedForReview({
        id: 101,
        transactionId: 'settled-after-cancellation',
      });

      assert.equal(purchase.status, 'payment_review');
      assert.equal(state.propertyStatus, propertyStatus);
      assert.notEqual(purchase.status, 'confirmed');
    });
  }
});

test('a later cancellation cannot move a payment-review purchase back to cancelled', async (t) => {
  const state = installPoolStubs(t, {
    propertyStatus: 'Sedang Dibooking',
    purchaseStatus: 'payment_review',
  });

  const purchase = await purchaseService.updatePurchaseStatus({
    id: 101,
    status: 'cancelled',
    rejectionReason: 'Stale Midtrans expiry notification',
    processedByUserId: null,
    processedByName: 'Midtrans Gateway',
  });

  assert.equal(purchase, null);
  assert.equal(state.purchaseStatus, 'payment_review');
  assert.equal(
    state.calls.some((call) =>
      call.sql.includes('UPDATE property_purchases') &&
      call.sql.includes('SET status = ?,')),
    false,
  );
});

test('rejecting an order keeps the property booked while another order is active', async (t) => {
  const state = installPoolStubs(t, {
    propertyStatus: 'Sedang Dibooking',
    relatedStatuses: ['pending_payment'],
  });

  const purchase = await purchaseService.updatePurchaseStatus({
    id: 101,
    status: 'rejected',
    rejectionReason: 'Tidak valid',
    processedByUserId: 5,
    processedByName: 'Staf',
  });

  assert.equal(purchase.status, 'rejected');
  assert.equal(state.propertyStatus, 'Sedang Dibooking');
});

test('confirming an order atomically marks its property sold', async (t) => {
  const state = installPoolStubs(t, { propertyStatus: 'Sedang Dibooking' });

  const purchase = await purchaseService.updatePurchaseStatus({
    id: 101,
    status: 'confirmed',
    processedByUserId: 5,
    processedByName: 'Staf',
  });

  assert.equal(purchase.status, 'confirmed');
  assert.equal(state.propertyStatus, 'Terjual');
  assert.equal(state.transactions.committed, 1);
});
