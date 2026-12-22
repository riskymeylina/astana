const crypto = require('crypto');

const MIDTRANS_SERVER_KEY = String(process.env.MIDTRANS_SERVER_KEY || '').trim();
const MIDTRANS_CLIENT_KEY = String(process.env.MIDTRANS_CLIENT_KEY || '').trim();
const IS_PRODUCTION = String(process.env.MIDTRANS_IS_PRODUCTION || 'false').toLowerCase() === 'true';
const SANDBOX_QRIS_MIN_AMOUNT = Math.max(
  1,
  Math.round(Number(process.env.MIDTRANS_SANDBOX_QRIS_MIN_AMOUNT || 10_000) || 10_000),
);
const SANDBOX_QRIS_MAX_AMOUNT = Math.max(
  SANDBOX_QRIS_MIN_AMOUNT,
  Math.round(Number(process.env.MIDTRANS_SANDBOX_QRIS_MAX_AMOUNT || 1_000_000) || 1_000_000),
);

const BASE_URL = IS_PRODUCTION
  ? 'https://api.midtrans.com'
  : 'https://api.sandbox.midtrans.com';

function isConfigured() {
  return (
    MIDTRANS_SERVER_KEY.length > 0 &&
    !MIDTRANS_SERVER_KEY.includes('YOUR_SANDBOX_SERVER_KEY') &&
    !MIDTRANS_SERVER_KEY.includes('YOUR_SERVER_KEY')
  );
}

function getAuthHeader() {
  const token = Buffer.from(`${MIDTRANS_SERVER_KEY}:`).toString('base64');
  return `Basic ${token}`;
}

function getQrisChargeAmount(grossAmount) {
  const amount = Math.max(1, Math.round(Number(grossAmount) || 0));
  if (IS_PRODUCTION) return amount;
  return Math.min(
    SANDBOX_QRIS_MAX_AMOUNT,
    Math.max(SANDBOX_QRIS_MIN_AMOUNT, amount),
  );
}

function amountsMatch(actual, expected) {
  const actualAmount = Number(actual);
  const expectedAmount = Number(expected);
  return Number.isFinite(actualAmount) &&
    Number.isFinite(expectedAmount) &&
    actualAmount === expectedAmount;
}

function isOfficialQrUrl(value) {
  try {
    const url = new URL(String(value || ''));
    const allowedHost = IS_PRODUCTION
      ? 'api.midtrans.com'
      : 'api.sandbox.midtrans.com';
    return (
      url.protocol === 'https:' &&
      url.hostname === allowedHost &&
      /^\/v[24]\/qris\/[^/]+\/qr-code$/.test(url.pathname)
    );
  } catch (_) {
    return false;
  }
}

/**
 * Buat transaksi QRIS melalui Midtrans Core API
 */
async function createQrisTransaction({
  purchaseId,
  grossAmount,
  buyerName,
  buyerPhone,
  propertyTitle,
}) {
  const orderId = `ASTANA-${purchaseId}-${Date.now()}`;
  const originalGrossAmount = Math.max(1, Math.round(Number(grossAmount) || 0));
  const amount = getQrisChargeAmount(originalGrossAmount);
  const isSandboxSimulation = !IS_PRODUCTION && amount !== originalGrossAmount;

  if (!isConfigured()) {
    throw new Error(
      'Midtrans Server Key belum dikonfigurasi di backend/.env.',
    );
  }

  try {
    const payload = {
      payment_type: 'qris',
      transaction_details: {
        order_id: orderId,
        gross_amount: amount,
      },
      customer_details: {
        first_name: String(buyerName || 'Pembeli').substring(0, 50),
        phone: buyerPhone ? String(buyerPhone).substring(0, 20) : undefined,
      },
      item_details: [
        {
          id: `PROP-${purchaseId}`,
          price: amount,
          quantity: 1,
          name: String(propertyTitle || 'Pemesanan Properti').substring(0, 50),
        },
      ],
      qris: {
        acquirer: 'gopay',
      },
    };

    const response = await fetch(`${BASE_URL}/v2/charge`, {
      method: 'POST',
      headers: {
        Authorization: getAuthHeader(),
        'Content-Type': 'application/json',
        Accept: 'application/json, */*',
      },
      body: JSON.stringify(payload),
    });

    const data = await response.json().catch(() => ({}));

    if (!response.ok || (data.status_code && !data.status_code.startsWith('2'))) {
      const statusCode = String(data.status_code || response.status);
      const responseMessage = [
        data.status_message,
        data.message,
        Array.isArray(data.error_messages) ? data.error_messages.join('; ') : data.error_messages,
      ].find((message) => typeof message === 'string' && message.trim());
      const fallbackMessage = statusCode === '403'
        ? 'Midtrans menolak format respons. Periksa endpoint dan header Accept: application/json.'
        : 'Permintaan ditolak oleh Midtrans';
      const statusMessage = String(responseMessage || fallbackMessage)
        .replace(/[\r\n]+/g, ' ')
        .substring(0, 200);
      const error = new Error(`Midtrans menolak transaksi (${statusCode})`);
      error.publicMessage = `${error.message}: ${statusMessage}`;
      console.error('[Midtrans Error]', error.publicMessage);
      throw error;
    }

    const acceptedAmount = data.gross_amount == null
      ? amount
      : Number(data.gross_amount);
    if (!amountsMatch(acceptedAmount, amount)) {
      const error = new Error('Nominal charge QRIS Midtrans tidak sesuai dengan request');
      error.publicMessage = error.message;
      throw error;
    }

    // Ambil QR URL dari array actions
    let qrUrl = null;
    if (Array.isArray(data.actions)) {
      const qrAction = data.actions.find(
        (a) =>
          (a.name === 'generate-qr-code-v2' ||
            a.name === 'generate-qr-code' ||
            a.name === 'qr-code') &&
          isOfficialQrUrl(a.url),
      );
      if (qrAction) {
        qrUrl = qrAction.url;
      }
    }

    const expiryTime = data.expiry_time || new Date(Date.now() + 15 * 60 * 1000).toISOString().slice(0, 19).replace('T', ' ');

    if (!qrUrl) {
      const error = new Error('Midtrans tidak mengembalikan URL QRIS pada respons charge');
      error.publicMessage = error.message;
      throw error;
    }

    return {
      orderId: data.order_id || orderId,
      transactionId: data.transaction_id || null,
      qrUrl,
      paymentStatus: data.transaction_status || 'pending',
      expiryTime,
      grossAmount: acceptedAmount,
      originalGrossAmount,
      isSandboxSimulation,
      isMock: false,
    };
  } catch (error) {
    console.error('[Midtrans API Exception]', error.publicMessage || error.message);
    throw error;
  }
}

async function fetchQrisImage(qrUrl) {
  if (!isOfficialQrUrl(qrUrl)) {
    throw new Error('URL gambar QRIS Midtrans tidak valid');
  }

  const response = await fetch(qrUrl, {
    method: 'GET',
    headers: {
      Authorization: getAuthHeader(),
      Accept: 'image/png',
    },
  });

  if (!response.ok) {
    throw new Error(`Gagal mengambil gambar QRIS dari Midtrans (${response.status})`);
  }

  const contentType = response.headers.get('content-type')?.split(';')[0].trim();
  if (contentType !== 'image/png') {
    throw new Error('Midtrans tidak mengembalikan gambar QRIS PNG');
  }

  const image = Buffer.from(await response.arrayBuffer());
  if (image.length === 0) {
    throw new Error('Midtrans mengembalikan gambar QRIS kosong');
  }

  return image;
}

/**
 * Cek status transaksi ke Midtrans Core API
 */
async function checkTransactionStatus(orderId) {
  if (!orderId) {
    return { status: 'unknown' };
  }

  if (!isConfigured()) {
    throw new Error(
      'Midtrans Server Key belum dikonfigurasi di backend/.env.',
    );
  }

  try {
    const response = await fetch(`${BASE_URL}/v2/${encodeURIComponent(orderId)}/status`, {
      method: 'GET',
      headers: {
        Authorization: getAuthHeader(),
        Accept: 'application/json',
      },
    });

    const data = await response.json().catch(() => ({}));
    if (!response.ok || (data.status_code && !data.status_code.startsWith('2'))) {
      const statusCode = String(data.status_code || response.status);
      const statusMessage = String(
        data.status_message || 'Permintaan ditolak oleh Midtrans',
      ).substring(0, 200);
      const error = new Error(
        `Midtrans menolak pemeriksaan status (${statusCode}): ${statusMessage}`,
      );
      error.statusCode = 502;
      throw error;
    }

    return {
      orderId: data.order_id,
      transactionId: data.transaction_id,
      transactionStatus: data.transaction_status,
      statusCode: data.status_code,
      grossAmount: data.gross_amount,
      settlementTime: data.settlement_time,
      signatureKey: data.signature_key,
      raw: data,
    };
  } catch (error) {
    console.error('[Midtrans Status Check Error]', error.message);
    if (!error.statusCode) error.statusCode = 502;
    throw error;
  }
}

/**
 * Verifikasi signature webhook dari Midtrans
 */
function verifyWebhookSignature(body) {
  if (!isConfigured()) return false;
  if (!body || !body.signature_key) return false;

  const orderId = body.order_id || '';
  const statusCode = body.status_code || '';
  const grossAmount = body.gross_amount || '';

  const input = `${orderId}${statusCode}${grossAmount}${MIDTRANS_SERVER_KEY}`;
  const hash = crypto.createHash('sha512').update(input).digest('hex');

  const received = Buffer.from(String(body.signature_key), 'utf8');
  const expected = Buffer.from(hash, 'utf8');
  return received.length === expected.length &&
    crypto.timingSafeEqual(expected, received);
}

module.exports = {
  isConfigured,
  getQrisChargeAmount,
  amountsMatch,
  createQrisTransaction,
  fetchQrisImage,
  checkTransactionStatus,
  verifyWebhookSignature,
  isOfficialQrUrl,
  MIDTRANS_CLIENT_KEY,
  IS_PRODUCTION,
  SANDBOX_QRIS_MIN_AMOUNT,
  SANDBOX_QRIS_MAX_AMOUNT,
};
