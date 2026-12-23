const assert = require('node:assert/strict');
const test = require('node:test');

process.env.MIDTRANS_SERVER_KEY = 'SB-Mid-server-test';
process.env.MIDTRANS_IS_PRODUCTION = 'false';

const purchaseService = require('../services/purchaseService');
const invoiceService = require('../services/invoiceService');
const notificationService = require('../services/notificationService');
const midtransService = require('../services/midtransService');
const purchaseController = require('./purchaseController');

function makePurchase(overrides = {}) {
  return {
    id: 101,
    buyer_user_id: 7,
    payment_method: 'QRIS',
    status: 'pending_payment',
    payment_amount: 250000000,
    property_price: 250000000,
    buyer_email: 'buyer@example.test',
    buyer_phone_snapshot: '081234567890',
    buyer_phone: '089876543210',
    midtrans_order_id: 'ASTANA-101',
    midtrans_transaction_id: 'transaction-101',
    midtrans_qr_url:
      'https://api.sandbox.midtrans.com/v2/qris/transaction-101/qr-code',
    midtrans_environment: 'sandbox',
    midtrans_payment_status: 'pending',
    midtrans_gross_amount: 1000000,
    ...overrides,
  };
}

function makeRequest(user = { sub: 7, role: 'pembeli' }) {
  return {
    params: { id: '101' },
    user,
    protocol: 'http',
    baseUrl: '/api/purchases',
    get: () => 'localhost:3000',
  };
}

function makeResponse() {
  return {
    statusCode: null,
    body: null,
    status(code) {
      this.statusCode = code;
      return this;
    },
    json(body) {
      this.body = body;
      return this;
    },
  };
}

function replaceMethod(target, name, implementation, t) {
  const original = target[name];
  target[name] = implementation;
  t.after(() => {
    target[name] = original;
  });
}

test('simulation is rejected in Production before looking up a purchase', async (t) => {
  const originalProduction = midtransService.IS_PRODUCTION;
  midtransService.IS_PRODUCTION = true;
  t.after(() => {
    midtransService.IS_PRODUCTION = originalProduction;
  });

  replaceMethod(
    purchaseService,
    'findPurchaseById',
    async () => {
      assert.fail('Production simulation must stop before purchase lookup');
    },
    t,
  );

  const response = makeResponse();
  let nextError;
  await purchaseController.simulateMidtransPayment(
    makeRequest(),
    response,
    (error) => {
      nextError = error;
    },
  );

  assert.equal(nextError.statusCode, 403);
  assert.match(nextError.message, /hanya tersedia dengan konfigurasi Midtrans Sandbox/);
});

test('buyers cannot simulate purchases they do not own', async (t) => {
  replaceMethod(
    purchaseService,
    'findPurchaseById',
    async () => makePurchase({ buyer_user_id: 8 }),
    t,
  );
  replaceMethod(
    purchaseService,
    'confirmPurchaseBySimulation',
    async () => assert.fail('Unauthorized simulation must not confirm a purchase'),
    t,
  );

  const response = makeResponse();
  let nextError;
  await purchaseController.simulateMidtransPayment(
    makeRequest(),
    response,
    (error) => {
      nextError = error;
    },
  );

  assert.equal(nextError.statusCode, 403);
});

test('Sandbox simulation confirms the app order without creating a payment invoice', async (t) => {
  replaceMethod(purchaseService, 'findPurchaseById', async () => makePurchase(), t);
  replaceMethod(
    purchaseService,
    'confirmPurchaseBySimulation',
    async () =>
      makePurchase({
        status: 'confirmed',
        midtrans_payment_status: 'simulated',
      }),
    t,
  );
  replaceMethod(
    invoiceService,
    'createInvoice',
    async () => assert.fail('Simulated payment must not create a payment invoice'),
    t,
  );
  replaceMethod(notificationService, 'createNotification', async () => ({}), t);

  const response = makeResponse();
  let nextError;
  await purchaseController.simulateMidtransPayment(
    makeRequest(),
    response,
    (error) => {
      nextError = error;
    },
  );

  assert.equal(nextError, undefined);
  assert.equal(response.statusCode, 200);
  assert.equal(response.body.midtransStatus, 'simulated');
  assert.equal(response.body.purchase.isSandboxSimulated, true);
});

test('Midtrans settlement for a capped Sandbox amount moves the order to review', async (t) => {
  replaceMethod(purchaseService, 'findPurchaseById', async () => makePurchase(), t);
  replaceMethod(
    midtransService,
    'checkTransactionStatus',
    async () => ({
      transactionStatus: 'settlement',
      transactionId: 'transaction-101',
      grossAmount: '1000000.00',
    }),
    t,
  );
  let reviewInput;
  replaceMethod(purchaseService, 'markSandboxPaymentReceivedForReview', async (input) => {
    reviewInput = input;
    return makePurchase({
      status: 'payment_review',
      midtrans_payment_status: input.paymentStatus,
    });
  }, t);
  replaceMethod(
    purchaseService,
    'confirmPurchaseByMidtrans',
    async () => assert.fail('Sandbox settlement must not confirm via production flow'),
    t,
  );
  replaceMethod(
    invoiceService,
    'createInvoice',
    async () => assert.fail('Sandbox settlement must not create an invoice'),
    t,
  );

  const response = makeResponse();
  let nextError;
  await purchaseController.checkMidtransStatus(
    makeRequest(),
    response,
    (error) => {
      nextError = error;
    },
  );

  assert.equal(nextError, undefined);
  assert.equal(response.statusCode, 200);
  assert.equal(response.body.status, 'payment_review');
  assert.equal(response.body.midtransStatus, 'sandbox_settlement');
  assert.deepEqual(reviewInput, {
    id: 101,
    transactionId: 'transaction-101',
    paymentStatus: 'sandbox_settlement',
  });
});

test('Sandbox settlement enters staff review without confirming or invoicing', async (t) => {
  const purchase = makePurchase({
    payment_amount: 1000000,
    property_price: 1000000,
    midtrans_gross_amount: 1000000,
  });
  replaceMethod(purchaseService, 'findPurchaseById', async () => purchase, t);
  replaceMethod(
    midtransService,
    'checkTransactionStatus',
    async () => ({
      transactionStatus: 'settlement',
      transactionId: 'transaction-101',
      grossAmount: '1000000.00',
    }),
    t,
  );
  replaceMethod(
    purchaseService,
    'markSandboxPaymentReceivedForReview',
    async ({ paymentStatus }) => makePurchase({
      ...purchase,
      status: 'payment_review',
      midtrans_payment_status: paymentStatus,
    }),
    t,
  );
  replaceMethod(
    purchaseService,
    'confirmPurchaseByMidtrans',
    async () => assert.fail('Sandbox settlement must not confirm an order'),
    t,
  );
  replaceMethod(
    invoiceService,
    'createInvoice',
    async () => assert.fail('Sandbox settlement must not create an invoice'),
    t,
  );

  const response = makeResponse();
  await purchaseController.checkMidtransStatus(
    makeRequest(),
    response,
    (error) => {
      throw error;
    },
  );

  assert.equal(response.body.status, 'payment_review');
  assert.equal(response.body.midtransStatus, 'sandbox_settlement');
});

test('webhook Sandbox settlement moves a capped QRIS order to review without invoicing', async (t) => {
  const purchase = makePurchase();
  replaceMethod(
    purchaseService,
    'findPurchaseByMidtransOrderId',
    async () => purchase,
    t,
  );
  let reviewInput;
  replaceMethod(
    purchaseService,
    'markSandboxPaymentReceivedForReview',
    async (input) => {
      reviewInput = input;
      return makePurchase({
        status: 'payment_review',
        midtrans_payment_status: input.paymentStatus,
      });
    },
    t,
  );
  replaceMethod(
    purchaseService,
    'confirmPurchaseByMidtrans',
    async () => assert.fail('Underpaid webhook must not confirm the purchase'),
    t,
  );
  replaceMethod(
    invoiceService,
    'createInvoice',
    async () => assert.fail('Underpaid webhook must not create an invoice'),
    t,
  );

  const body = {
    order_id: 'ASTANA-101',
    status_code: '200',
    gross_amount: '1000000.00',
    transaction_status: 'settlement',
    transaction_id: 'transaction-101',
  };
  const crypto = require('node:crypto');
  body.signature_key = crypto
    .createHash('sha512')
    .update(`${body.order_id}${body.status_code}${body.gross_amount}${process.env.MIDTRANS_SERVER_KEY}`)
    .digest('hex');

  const response = makeResponse();
  await purchaseController.handleMidtransWebhook({ body }, response);

  assert.equal(response.statusCode, 200);
  assert.deepEqual(reviewInput, {
    id: purchase.id,
    transactionId: body.transaction_id,
    paymentStatus: 'sandbox_settlement',
  });
});

test('polling rejects a purchase whose stored environment differs from the backend', async (t) => {
  replaceMethod(
    purchaseService,
    'findPurchaseById',
    async () => makePurchase({ midtrans_environment: 'production' }),
    t,
  );
  replaceMethod(
    midtransService,
    'checkTransactionStatus',
    async () => assert.fail('Environment mismatch must stop before contacting Midtrans'),
    t,
  );

  const response = makeResponse();
  let nextError;
  await purchaseController.checkMidtransStatus(
    makeRequest(),
    response,
    (error) => { nextError = error; },
  );

  assert.equal(nextError.statusCode, 409);
  assert.match(nextError.message, /lingkungan Midtrans pesanan tidak cocok/i);
});

test('webhook rejects a purchase whose stored environment differs from the backend', async (t) => {
  const purchase = makePurchase({ midtrans_environment: 'production' });
  replaceMethod(
    purchaseService,
    'findPurchaseByMidtransOrderId',
    async () => purchase,
    t,
  );
  replaceMethod(
    purchaseService,
    'markSandboxPaymentReceivedForReview',
    async () => assert.fail('Mismatched environment must not update a purchase'),
    t,
  );

  const body = {
    order_id: purchase.midtrans_order_id,
    status_code: '200',
    gross_amount: '1000000.00',
    transaction_status: 'settlement',
    transaction_id: 'transaction-101',
  };
  const crypto = require('node:crypto');
  body.signature_key = crypto
    .createHash('sha512')
    .update(`${body.order_id}${body.status_code}${body.gross_amount}${process.env.MIDTRANS_SERVER_KEY}`)
    .digest('hex');

  const response = makeResponse();
  await purchaseController.handleMidtransWebhook({ body }, response);

  assert.equal(response.statusCode, 409);
});

test('polling a cancelled order with a full production settlement moves it to review', async (t) => {
  const originalProduction = midtransService.IS_PRODUCTION;
  midtransService.IS_PRODUCTION = true;
  t.after(() => {
    midtransService.IS_PRODUCTION = originalProduction;
  });

  const purchase = makePurchase({
    status: 'cancelled',
    midtrans_environment: 'production',
    midtrans_payment_status: 'expire',
  });
  let reviewInput;
  replaceMethod(purchaseService, 'cancelOverduePendingPayments', async () => {}, t);
  replaceMethod(purchaseService, 'findPurchaseById', async () => purchase, t);
  replaceMethod(
    midtransService,
    'checkTransactionStatus',
    async () => ({
      transactionStatus: 'settlement',
      transactionId: 'late-transaction',
      grossAmount: '250000000.00',
    }),
    t,
  );
  replaceMethod(purchaseService, 'confirmPurchaseByMidtrans', async () => null, t);
  replaceMethod(
    purchaseService,
    'markPurchasePaymentReceivedForReview',
    async (input) => {
      reviewInput = input;
      return makePurchase({
        ...purchase,
        status: 'payment_review',
        midtrans_payment_status: 'settlement',
      });
    },
    t,
  );
  replaceMethod(
    invoiceService,
    'createInvoice',
    async () => assert.fail('A payment under review must not create an invoice'),
    t,
  );

  const response = makeResponse();
  await purchaseController.checkMidtransStatus(
    makeRequest(),
    response,
    (error) => {
      throw error;
    },
  );

  assert.equal(response.statusCode, 200);
  assert.equal(response.body.status, 'payment_review');
  assert.equal(response.body.midtransStatus, 'settlement');
  assert.deepEqual(reviewInput, {
    id: purchase.id,
    transactionId: 'late-transaction',
  });
});

test('production settlement webhook moves a cancelled order to review without confirming it', async (t) => {
  const originalProduction = midtransService.IS_PRODUCTION;
  midtransService.IS_PRODUCTION = true;
  t.after(() => {
    midtransService.IS_PRODUCTION = originalProduction;
  });

  const purchase = makePurchase({
    status: 'cancelled',
    midtrans_environment: 'production',
    midtrans_payment_status: 'expire',
  });
  let reviewInput;
  replaceMethod(
    purchaseService,
    'findPurchaseByMidtransOrderId',
    async () => purchase,
    t,
  );
  replaceMethod(
    purchaseService,
    'markPurchasePaymentReceivedForReview',
    async (input) => {
      reviewInput = input;
      return makePurchase({
        ...purchase,
        status: 'payment_review',
        midtrans_payment_status: 'settlement',
      });
    },
    t,
  );
  replaceMethod(
    purchaseService,
    'confirmPurchaseByMidtrans',
    async () => assert.fail('A cancelled order must not be auto-confirmed'),
    t,
  );
  replaceMethod(
    invoiceService,
    'createInvoice',
    async () => assert.fail('A payment under review must not create an invoice'),
    t,
  );

  const body = {
    order_id: purchase.midtrans_order_id,
    status_code: '200',
    gross_amount: '250000000.00',
    transaction_status: 'settlement',
    transaction_id: 'late-transaction',
  };
  const crypto = require('node:crypto');
  body.signature_key = crypto
    .createHash('sha512')
    .update(`${body.order_id}${body.status_code}${body.gross_amount}${process.env.MIDTRANS_SERVER_KEY}`)
    .digest('hex');

  const response = makeResponse();
  await purchaseController.handleMidtransWebhook({ body }, response);

  assert.equal(response.statusCode, 200);
  assert.deepEqual(reviewInput, {
    id: purchase.id,
    transactionId: 'late-transaction',
  });
});

test('buyers cannot check Midtrans status for purchases they do not own', async (t) => {
  replaceMethod(
    purchaseService,
    'findPurchaseById',
    async () => makePurchase({ buyer_user_id: 8 }),
    t,
  );
  replaceMethod(
    midtransService,
    'checkTransactionStatus',
    async () => assert.fail('Unauthorized status checks must stop before Midtrans'),
    t,
  );

  const response = makeResponse();
  let nextError;
  await purchaseController.checkMidtransStatus(
    makeRequest(),
    response,
    (error) => {
      nextError = error;
    },
  );

  assert.equal(nextError.statusCode, 403);
});

test('purchase detail accepts numeric/string owner ids and serves staff/admin reads', async (t) => {
  replaceMethod(purchaseService, 'cancelOverduePendingPayments', async () => {}, t);
  replaceMethod(
    purchaseService,
    'findPurchaseById',
    async () => makePurchase(),
    t,
  );

  for (const user of [
    { sub: '7', role: 'pembeli' },
    { sub: 22, role: 'staf' },
    { sub: 23, role: 'admin' },
  ]) {
    const response = makeResponse();
    let nextError;
    await purchaseController.getPurchaseDetail(
      makeRequest(user),
      response,
      (error) => {
        nextError = error;
      },
    );

    assert.equal(nextError, undefined);
    assert.equal(response.statusCode, 200);
    assert.equal(response.body.purchase.buyerEmail, 'buyer@example.test');
    assert.equal(response.body.purchase.buyerPhoneSnapshot, '081234567890');
  }
});

test('purchase detail falls back to the linked account phone when no snapshot exists', async (t) => {
  replaceMethod(purchaseService, 'cancelOverduePendingPayments', async () => {}, t);

  for (const { overrides, expectedPhone } of [
    {
      overrides: { buyer_phone_snapshot: null },
      expectedPhone: '089876543210',
    },
    {
      overrides: { buyer_phone_snapshot: null, buyer_phone: null },
      expectedPhone: null,
    },
  ]) {
    replaceMethod(
      purchaseService,
      'findPurchaseById',
      async () => makePurchase(overrides),
      t,
    );

    const response = makeResponse();
    let nextError;
    await purchaseController.getPurchaseDetail(
      makeRequest({ sub: 22, role: 'staf' }),
      response,
      (error) => {
        nextError = error;
      },
    );

    assert.equal(nextError, undefined);
    assert.equal(response.body.purchase.buyerPhoneSnapshot, expectedPhone);
  }
});

test('staff and admins can fetch Midtrans status for an order', async (t) => {
  replaceMethod(purchaseService, 'findPurchaseById', async () => makePurchase(), t);
  replaceMethod(
    midtransService,
    'checkTransactionStatus',
    async () => ({ transactionStatus: 'pending', grossAmount: '1000000.00' }),
    t,
  );
  replaceMethod(
    purchaseService,
    'updateMidtransStatus',
    async ({ paymentStatus }) =>
      makePurchase({ midtrans_payment_status: paymentStatus }),
    t,
  );

  for (const role of ['staf', 'admin']) {
    const response = makeResponse();
    let nextError;
    await purchaseController.checkMidtransStatus(
      makeRequest({ sub: 22, role }),
      response,
      (error) => {
        nextError = error;
      },
    );

    assert.equal(nextError, undefined);
    assert.equal(response.statusCode, 200);
    assert.equal(response.body.status, 'pending_payment');
  }
});

test('cancelled orders without a Midtrans order id return their stored status', async (t) => {
  replaceMethod(
    purchaseService,
    'findPurchaseById',
    async () => makePurchase({
      status: 'cancelled',
      midtrans_order_id: null,
      midtrans_payment_status: 'expire',
    }),
    t,
  );
  replaceMethod(
    midtransService,
    'checkTransactionStatus',
    async () => assert.fail('Cancelled orders must not be queried or settled again'),
    t,
  );

  const response = makeResponse();
  await purchaseController.checkMidtransStatus(
    makeRequest(),
    response,
    (error) => {
      throw error;
    },
  );

  assert.equal(response.statusCode, 200);
  assert.equal(response.body.status, 'cancelled');
  assert.equal(response.body.midtransStatus, 'expire');
});

test('buyers cannot fetch another buyer’s order detail', async (t) => {
  replaceMethod(purchaseService, 'cancelOverduePendingPayments', async () => {}, t);
  replaceMethod(
    purchaseService,
    'findPurchaseById',
    async () => makePurchase({ buyer_user_id: 8 }),
    t,
  );

  let nextError;
  await purchaseController.getPurchaseDetail(
    makeRequest({ sub: '7', role: 'pembeli' }),
    makeResponse(),
    (error) => {
      nextError = error;
    },
  );

  assert.equal(nextError.statusCode, 403);
});

test('successful QRIS creation returns the official Midtrans resource and charged amount', async (t) => {
  const officialUrl =
    'https://api.sandbox.midtrans.com/v2/qris/transaction-created/qr-code';
  let purchaseInput;
  replaceMethod(purchaseService, 'cancelOverduePendingPayments', async () => {}, t);
  replaceMethod(
    purchaseService,
    'findPropertyForPurchase',
    async () => ({ id: 501, title: 'Properti Uji', price: 250000000, status: 'Tersedia' }),
    t,
  );
  replaceMethod(
    purchaseService,
    'createPurchase',
    async (input) => {
      purchaseInput = input;
      return makePurchase({ id: 102, midtrans_qr_url: null });
    },
    t,
  );
  replaceMethod(
    midtransService,
    'createQrisTransaction',
    async () => ({
      orderId: 'ASTANA-102',
      transactionId: 'transaction-created',
      qrUrl: officialUrl,
      paymentStatus: 'pending',
      expiryTime: '2026-12-17 11:00:00',
      grossAmount: 1000000,
    }),
    t,
  );
  replaceMethod(
    purchaseService,
    'updateMidtransPayment',
    async () =>
      makePurchase({
        id: 102,
        midtrans_order_id: 'ASTANA-102',
        midtrans_transaction_id: 'transaction-created',
        midtrans_qr_url: officialUrl,
        midtrans_gross_amount: 1000000,
      }),
    t,
  );
  replaceMethod(notificationService, 'notifyStaffAndAdmins', async () => {}, t);

  const request = makeRequest();
  request.body = {
    propertyId: 501,
    paymentMethod: 'QRIS',
    buyerName: 'Pembeli',
  };
  const response = makeResponse();
  let nextError;
  await purchaseController.createPurchase(request, response, (error) => {
    nextError = error;
  });

  assert.equal(nextError, undefined);
  assert.equal(response.statusCode, 201);
  assert.equal(response.body.purchase.midtransQrResourceUrl, officialUrl);
  assert.equal(response.body.purchase.midtransGrossAmount, 1000000);
  assert.match(response.body.purchase.midtransQrUrl, /\/102\/midtrans-qr$/);
  assert.equal(purchaseInput.midtransEnvironment, 'sandbox');
});
