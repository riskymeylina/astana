const assert = require('node:assert/strict');
const test = require('node:test');

process.env.MIDTRANS_SERVER_KEY = 'SB-Mid-server-test';
process.env.MIDTRANS_IS_PRODUCTION = 'false';
process.env.MIDTRANS_SIGNATURE_KEY = 'unused-signature-key-override';

const midtransService = require('./midtransService');

const qrUrl = 'https://api.sandbox.midtrans.com/v2/qris/transaction-test/qr-code';

test('verifies notification signatures using the Midtrans Server Key', () => {
  const body = {
    order_id: 'ASTANA-42-123',
    status_code: '200',
    gross_amount: '10000.00',
  };
  body.signature_key = require('node:crypto')
    .createHash('sha512')
    .update(`${body.order_id}${body.status_code}${body.gross_amount}SB-Mid-server-test`)
    .digest('hex');

  assert.equal(midtransService.verifyWebhookSignature(body), true);
  assert.equal(
    midtransService.verifyWebhookSignature({
      ...body,
      signature_key: 'invalid',
    }),
    false,
  );
});

test('creates QRIS using the official QR action returned by Midtrans', async (t) => {
  const originalFetch = global.fetch;
  let requestBody;
  let requestHeaders;
  t.after(() => {
    global.fetch = originalFetch;
  });

  global.fetch = async (_url, options) => {
    requestBody = JSON.parse(options.body);
    requestHeaders = options.headers;
    return {
      ok: true,
      status: 201,
      json: async () => ({
        status_code: '201',
        order_id: 'ASTANA-42-123',
        transaction_id: 'transaction-test',
        transaction_status: 'pending',
        actions: [{ name: 'generate-qr-code', url: qrUrl }],
      }),
    };
  };

  const transaction = await midtransService.createQrisTransaction({
    purchaseId: 42,
    grossAmount: 10000,
    buyerName: 'Pembeli',
    propertyTitle: 'Properti Uji',
  });

  assert.equal(transaction.qrUrl, qrUrl);
  assert.equal(transaction.grossAmount, 10000);
  assert.equal(requestBody.transaction_details.gross_amount, 10000);
  assert.equal(requestHeaders.Accept, 'application/json, */*');
  assert.equal(transaction.isMock, false);
});

test('caps large Sandbox QRIS charges at the configured maximum and reports the original amount', async (t) => {
  const originalFetch = global.fetch;
  let requestBody;
  t.after(() => {
    global.fetch = originalFetch;
  });

  global.fetch = async (_url, options) => {
    requestBody = JSON.parse(options.body);
    return {
      ok: true,
      status: 201,
      json: async () => ({
        status_code: '201',
        order_id: 'ASTANA-43-123',
        transaction_id: 'transaction-test',
        transaction_status: 'pending',
        gross_amount: '1000000.00',
        actions: [{ name: 'generate-qr-code', url: qrUrl }],
      }),
    };
  };

  const transaction = await midtransService.createQrisTransaction({
    purchaseId: 43,
    grossAmount: 250000000,
    buyerName: 'Pembeli',
    propertyTitle: 'Properti Uji',
  });

  assert.equal(requestBody.transaction_details.gross_amount, 1000000);
  assert.equal(requestBody.item_details[0].price, 1000000);
  assert.equal(transaction.grossAmount, 1000000);
  assert.equal(transaction.originalGrossAmount, 250000000);
  assert.equal(transaction.isSandboxSimulation, true);
});

test('raises small Sandbox QRIS charges to the configured minimum', async (t) => {
  const originalFetch = global.fetch;
  let requestBody;
  t.after(() => {
    global.fetch = originalFetch;
  });

  global.fetch = async (_url, options) => {
    requestBody = JSON.parse(options.body);
    return {
      ok: true,
      status: 201,
      json: async () => ({
        status_code: '201',
        order_id: 'ASTANA-50-123',
        transaction_id: 'transaction-test',
        transaction_status: 'pending',
        gross_amount: '10000.00',
        actions: [{ name: 'generate-qr-code', url: qrUrl }],
      }),
    };
  };

  const transaction = await midtransService.createQrisTransaction({
    purchaseId: 50,
    grossAmount: 1000,
    buyerName: 'Pembeli',
    propertyTitle: 'Properti Uji',
  });

  assert.equal(requestBody.transaction_details.gross_amount, 10000);
  assert.equal(transaction.grossAmount, 10000);
  assert.equal(transaction.originalGrossAmount, 1000);
  assert.equal(transaction.isSandboxSimulation, true);
});

test('matches Midtrans amounts exactly while accepting decimal strings', () => {
  assert.equal(midtransService.amountsMatch('1000000.00', 1000000), true);
  assert.equal(midtransService.amountsMatch('1000000.00', 250000000), false);
  assert.equal(midtransService.amountsMatch('not-an-amount', 1000000), false);
});

test('downloads the QR image from Midtrans with server-key authentication', async (t) => {
  const originalFetch = global.fetch;
  t.after(() => {
    global.fetch = originalFetch;
  });

  const imageBytes = Uint8Array.from([137, 80, 78, 71]);
  let requestUrl;
  let requestOptions;
  global.fetch = async (url, options) => {
    requestUrl = url;
    requestOptions = options;
    return {
      ok: true,
      status: 200,
      headers: { get: () => 'image/png' },
      arrayBuffer: async () => imageBytes.buffer,
    };
  };

  const image = await midtransService.fetchQrisImage(qrUrl);

  assert.equal(requestUrl, qrUrl);
  assert.equal(requestOptions.headers.Authorization, `Basic ${Buffer.from('SB-Mid-server-test:').toString('base64')}`);
  assert.deepEqual(image, Buffer.from(imageBytes));
});

test('rejects QR image URLs outside the configured Midtrans environment', async () => {
  await assert.rejects(
    midtransService.fetchQrisImage('https://example.com/qr.png'),
    /URL gambar QRIS Midtrans tidak valid/,
  );
});

test('uses explicit Sandbox mode with non-prefixed Server Keys', async (t) => {
  const modulePath = require.resolve('./midtransService');
  const previousServerKey = process.env.MIDTRANS_SERVER_KEY;
  const previousProductionMode = process.env.MIDTRANS_IS_PRODUCTION;
  const originalFetch = global.fetch;

  t.after(() => {
    global.fetch = originalFetch;
    if (previousServerKey === undefined) {
      delete process.env.MIDTRANS_SERVER_KEY;
    } else {
      process.env.MIDTRANS_SERVER_KEY = previousServerKey;
    }
    if (previousProductionMode === undefined) {
      delete process.env.MIDTRANS_IS_PRODUCTION;
    } else {
      process.env.MIDTRANS_IS_PRODUCTION = previousProductionMode;
    }
    delete require.cache[modulePath];
    require(modulePath);
  });

  process.env.MIDTRANS_SERVER_KEY = 'legacy-server-key';
  process.env.MIDTRANS_IS_PRODUCTION = 'false';
  delete require.cache[modulePath];

  const sandboxService = require(modulePath);
  assert.equal(sandboxService.isConfigured(), true);

  let requestUrl;
  let authorization;
  global.fetch = async (url, options) => {
    requestUrl = url;
    authorization = options.headers.Authorization;
    return {
      ok: false,
      status: 401,
      json: async () => ({
        status_code: '401',
        status_message: 'Unauthorized',
      }),
    };
  };
  await assert.rejects(
    sandboxService.createQrisTransaction({
      purchaseId: 44,
      grossAmount: 10000,
      buyerName: 'Pembeli',
      propertyTitle: 'Properti Uji',
    }),
    (error) => {
      assert.equal(
        error.publicMessage,
        'Midtrans menolak transaksi (401): Unauthorized',
      );
      return true;
    },
  );
  assert.match(requestUrl, /^https:\/\/api\.sandbox\.midtrans\.com\//);
  assert.equal(
    authorization,
    `Basic ${Buffer.from('legacy-server-key:').toString('base64')}`,
  );
});

test('exposes a sanitized Midtrans rejection reason for QRIS failures', async (t) => {
  const originalFetch = global.fetch;
  t.after(() => {
    global.fetch = originalFetch;
  });

  global.fetch = async () => ({
    ok: false,
    status: 401,
    json: async () => ({
      status_code: '401',
      status_message: 'Access denied due to unauthorized request',
    }),
  });

  await assert.rejects(
    midtransService.createQrisTransaction({
      purchaseId: 99,
      grossAmount: 10000,
      buyerName: 'Pembeli',
      propertyTitle: 'Properti Uji',
    }),
    {
      message: 'Midtrans menolak transaksi (401)',
      publicMessage:
        'Midtrans menolak transaksi (401): Access denied due to unauthorized request',
    },
  );
});

test('reports Midtrans 403 response details and a useful fallback', async (t) => {
  const originalFetch = global.fetch;
  let responseBody = {
    status_code: '403',
    message: 'Unsupported response format',
  };
  t.after(() => {
    global.fetch = originalFetch;
  });

  global.fetch = async () => ({
    ok: false,
    status: 403,
    json: async () => responseBody,
  });

  const createTransaction = () => midtransService.createQrisTransaction({
    purchaseId: 100,
    grossAmount: 10000,
    buyerName: 'Pembeli',
    propertyTitle: 'Properti Uji',
  });

  await assert.rejects(createTransaction(),
    (error) => {
      assert.equal(
        error.publicMessage,
        'Midtrans menolak transaksi (403): Unsupported response format',
      );
      return true;
    },
  );

  responseBody = { status_code: '403' };
  await assert.rejects(createTransaction(), (error) => {
    assert.equal(
      error.publicMessage,
      'Midtrans menolak transaksi (403): Midtrans menolak format respons. Periksa endpoint dan header Accept: application/json.',
    );
    return true;
  });
});

test('exposes Midtrans authentication failures instead of returning a fake pending status', async (t) => {
  const originalFetch = global.fetch;
  t.after(() => {
    global.fetch = originalFetch;
  });

  global.fetch = async () => ({
    ok: false,
    status: 401,
    json: async () => ({
      status_code: '401',
      status_message: 'Access denied due to unauthorized request',
    }),
  });

  await assert.rejects(
    midtransService.checkTransactionStatus('ASTANA-101'),
    (error) => {
      assert.equal(error.statusCode, 502);
      assert.match(error.message, /401.*Access denied due to unauthorized request/);
      return true;
    },
  );
});

test('keeps the full charge amount in Production mode', (t) => {
  const modulePath = require.resolve('./midtransService');
  const previousServerKey = process.env.MIDTRANS_SERVER_KEY;
  const previousProductionMode = process.env.MIDTRANS_IS_PRODUCTION;

  t.after(() => {
    if (previousServerKey === undefined) {
      delete process.env.MIDTRANS_SERVER_KEY;
    } else {
      process.env.MIDTRANS_SERVER_KEY = previousServerKey;
    }
    if (previousProductionMode === undefined) {
      delete process.env.MIDTRANS_IS_PRODUCTION;
    } else {
      process.env.MIDTRANS_IS_PRODUCTION = previousProductionMode;
    }
    delete require.cache[modulePath];
    require(modulePath);
  });

  process.env.MIDTRANS_SERVER_KEY = 'production-server-key-without-prefix';
  process.env.MIDTRANS_IS_PRODUCTION = 'true';
  delete require.cache[modulePath];

  const productionService = require(modulePath);
  assert.equal(productionService.isConfigured(), true);
  assert.equal(productionService.getQrisChargeAmount(250000000), 250000000);
});
