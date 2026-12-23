const pool = require('../config/db');

const PAYMENT_DEADLINE_DAYS = 3;

let schemaEnsured = false;
async function ensureMidtransSchema() {
  if (schemaEnsured) return;
  try {
    const [cols] = await pool.query('SHOW COLUMNS FROM property_purchases');
    const columnNames = new Set(cols.map((column) => column.Field));
    if (!columnNames.has('midtrans_order_id')) {
      await pool.query(`
        ALTER TABLE property_purchases
          ADD COLUMN midtrans_order_id varchar(100) DEFAULT NULL,
          ADD COLUMN midtrans_transaction_id varchar(100) DEFAULT NULL,
          ADD COLUMN midtrans_qr_url text DEFAULT NULL,
          ADD COLUMN midtrans_payment_status varchar(50) DEFAULT NULL,
          ADD COLUMN midtrans_expiry_time datetime DEFAULT NULL,
          ADD COLUMN midtrans_gross_amount bigint unsigned DEFAULT NULL,
          ADD KEY pp_midtrans_order_id_index (midtrans_order_id);
      `);
      console.log('[Migration] Midtrans columns added to property_purchases');
    } else if (!columnNames.has('midtrans_gross_amount')) {
      await pool.query(`
        ALTER TABLE property_purchases
          ADD COLUMN midtrans_gross_amount bigint unsigned DEFAULT NULL
      `);
      console.log('[Migration] Midtrans gross amount column added to property_purchases');
    }
    if (!columnNames.has('midtrans_original_gross_amount')) {
      await pool.query(`
        ALTER TABLE property_purchases
          ADD COLUMN midtrans_original_gross_amount bigint unsigned DEFAULT NULL
      `);
      console.log('[Migration] Midtrans original gross amount column added to property_purchases');
    }
    if (!columnNames.has('midtrans_environment')) {
      await pool.query(`
        ALTER TABLE property_purchases
          ADD COLUMN midtrans_environment varchar(16) DEFAULT NULL
      `);
      console.log('[Migration] Midtrans environment column added to property_purchases');
    }
    await pool.query(`
      UPDATE property_purchases
      SET midtrans_qr_url = NULL
      WHERE midtrans_qr_url IS NOT NULL
        AND (
          midtrans_qr_url LIKE '%qrserver.com%'
          OR midtrans_qr_url LIKE '%FALLBACK%'
          OR midtrans_qr_url LIKE '%SANDBOX-TX%'
          OR midtrans_qr_url LIKE '%MOCK%'
        )
    `);
    schemaEnsured = true;
  } catch (err) {
    console.warn('[Migration Warning] ensureMidtransSchema:', err.message);
  }
}

const SELECT_COLUMNS = `
  pp.id_purchase AS id,
  pp.buyer_user_id,
  pp.buyer_record_id,
  pp.property_id,
  pp.payment_method,
  pp.payment_account_number,
  pp.payment_account_name,
  pp.payment_amount,
  pp.payment_due_at,
  pp.cancelled_at,
  pp.buyer_name_snapshot,
  pp.buyer_phone_snapshot,
  pp.buyer_address_snapshot,
  pp.notes,
  pp.status,
  pp.payment_proof_path,
  pp.payment_proof_uploaded_at,
  pp.processed_by_user_id,
  pp.processed_by_name,
  pp.rejection_reason,
  pp.processed_at,
  pp.midtrans_order_id,
  pp.midtrans_transaction_id,
  pp.midtrans_qr_url,
  pp.midtrans_payment_status,
  pp.midtrans_environment,
  pp.midtrans_expiry_time,
  pp.midtrans_gross_amount,
  pp.midtrans_original_gross_amount,
  pp.created_at,
  pp.updated_at,
  p.title    AS property_title,
  p.location AS property_location,
  buyer.email AS buyer_email,
  buyer.phone AS buyer_phone,
  (SELECT image_url FROM property_gallery_images WHERE property_id = p.id_property ORDER BY sort_order ASC, id_property_gallery_image ASC LIMIT 1) AS property_thumbnail_url,
  p.price    AS property_price
`;

const BASE_JOIN = `
  FROM property_purchases pp
  INNER JOIN properties p ON p.id_property = pp.property_id
  LEFT JOIN users buyer ON buyer.id_user = pp.buyer_user_id
`;

const ACTIVE_PURCHASE_STATUSES = [
  'pending_payment',
  'payment_uploaded',
  'payment_review',
];
const PROPERTY_BLOCKING_PURCHASE_STATUSES = [
  ...ACTIVE_PURCHASE_STATUSES,
  'confirmed',
];

function createConflict(message) {
  const error = new Error(message);
  error.statusCode = 409;
  return error;
}

async function withTransaction(work) {
  const connection = await pool.getConnection();
  try {
    await connection.beginTransaction();
    const result = await work(connection);
    await connection.commit();
    return result;
  } catch (error) {
    try {
      await connection.rollback();
    } catch (_) {}
    throw error;
  } finally {
    connection.release();
  }
}

async function lockPurchaseAndProperty(connection, id) {
  const [purchaseRows] = await connection.execute(
    `SELECT id_purchase, property_id
     FROM property_purchases
     WHERE id_purchase = ?
     LIMIT 1`,
    [id],
  );
  const purchase = purchaseRows[0];
  if (!purchase) return null;

  const [propertyRows] = await connection.execute(
    `SELECT status FROM properties WHERE id_property = ? FOR UPDATE`,
    [purchase.property_id],
  );
  if (!propertyRows[0]) return null;

  const [lockedPurchaseRows] = await connection.execute(
    `SELECT id_purchase, property_id, status, payment_method,
            midtrans_environment, midtrans_payment_status
     FROM property_purchases
     WHERE id_purchase = ?
     FOR UPDATE`,
    [id],
  );
  const lockedPurchase = lockedPurchaseRows[0];
  if (!lockedPurchase) return null;

  const [lockedPurchases] = await connection.execute(
    `SELECT id_purchase, status
     FROM property_purchases
     WHERE property_id = ?
       AND status IN ('pending_payment', 'payment_uploaded', 'payment_review', 'confirmed')
     FOR UPDATE`,
    [purchase.property_id],
  );

  return {
    purchase: lockedPurchase,
    propertyStatus: propertyRows[0].status,
    relatedPurchases: lockedPurchases,
  };
}

async function syncPropertyAvailability(connection, propertyId, { reopenSold = false } = {}) {
  const [propertyRows] = await connection.execute(
    `SELECT status FROM properties WHERE id_property = ? FOR UPDATE`,
    [propertyId],
  );
  if (!propertyRows[0]) return;

  const [purchases] = await connection.execute(
    `SELECT status
     FROM property_purchases
     WHERE property_id = ?
       AND status IN ('pending_payment', 'payment_uploaded', 'payment_review', 'confirmed')
     FOR UPDATE`,
    [propertyId],
  );
  const hasConfirmedPurchase = purchases.some((row) => row.status === 'confirmed');
  const hasActivePurchase = purchases.some((row) =>
    ACTIVE_PURCHASE_STATUSES.includes(row.status),
  );
  let status = hasConfirmedPurchase
    ? 'Terjual'
    : hasActivePurchase
      ? 'Sedang Dibooking'
      : 'Tersedia';

  if (
    !reopenSold &&
    !hasConfirmedPurchase &&
    !hasActivePurchase &&
    ['Terjual', 'sold'].includes(propertyRows[0].status)
  ) {
    status = propertyRows[0].status;
  }

  await connection.execute(
    `UPDATE properties SET status = ?, updated_at = CURRENT_TIMESTAMP WHERE id_property = ?`,
    [status, propertyId],
  );
}

async function findPurchaseById(id) {
  const [rows] = await pool.execute(
    `SELECT ${SELECT_COLUMNS} ${BASE_JOIN} WHERE pp.id_purchase = ? LIMIT 1`,
    [id],
  );
  return rows[0] || null;
}

async function cancelPendingPurchase(id, reason, onlyExpired = false) {
  const cancelled = await withTransaction(async (connection) => {
    const context = await lockPurchaseAndProperty(connection, id);
    if (!context || context.purchase.status !== 'pending_payment') return false;

    const expiredCondition = onlyExpired
      ? ' AND payment_due_at IS NOT NULL AND payment_due_at < NOW()'
      : '';
    const [result] = await connection.execute(
      `UPDATE property_purchases
       SET status = 'cancelled',
           cancelled_at = COALESCE(cancelled_at, NOW()),
           rejection_reason = ?
       WHERE id_purchase = ? AND status = 'pending_payment'${expiredCondition}`,
      [reason, id],
    );
    if (result.affectedRows !== 1) return false;

    await syncPropertyAvailability(connection, context.purchase.property_id);
    return true;
  });

  return cancelled ? findPurchaseById(id) : null;
}

async function cancelOverduePendingPayments() {
  const [overdue] = await pool.execute(
    `SELECT id_purchase FROM property_purchases
     WHERE status = 'pending_payment'
       AND payment_due_at IS NOT NULL
       AND payment_due_at < NOW()
     ORDER BY id_purchase ASC`,
  );

  for (const { id_purchase: id } of overdue) {
    await cancelPendingPurchase(id, 'Pembayaran melewati batas waktu', true);
  }
}

async function findPurchasesByBuyerId(buyerUserId) {
  const [rows] = await pool.execute(
    `SELECT ${SELECT_COLUMNS} ${BASE_JOIN}
     WHERE pp.buyer_user_id = ?
     ORDER BY FIELD(pp.status,
       'pending_payment',
       'payment_uploaded',
       'payment_review',
       'confirmed',
       'rejected',
       'cancelled'
     ), pp.created_at DESC`,
    [buyerUserId],
  );
  return rows;
}

function addDateFilters({ conditions, params, from, to, month, year }) {
  const dateExpression = 'DATE(COALESCE(pp.processed_at, pp.updated_at, pp.created_at))';

  if (from) {
    conditions.push(`${dateExpression} >= ?`);
    params.push(from);
  }

  if (to) {
    conditions.push(`${dateExpression} <= ?`);
    params.push(to);
  }

  if (month) {
    conditions.push('MONTH(COALESCE(pp.processed_at, pp.updated_at, pp.created_at)) = ?');
    params.push(month);
  }

  if (year) {
    conditions.push('YEAR(COALESCE(pp.processed_at, pp.updated_at, pp.created_at)) = ?');
    params.push(year);
  }
}

async function findAllPurchases({ status, search, from, to, month, year } = {}) {
  const params = [];
  const conditions = [];

  if (status) {
    conditions.push('pp.status = ?');
    params.push(status);
  }

  if (search && search.trim()) {
    const s = `%${search.trim()}%`;
    conditions.push('(pp.buyer_name_snapshot LIKE ? OR p.title LIKE ? OR p.location LIKE ? OR pp.midtrans_order_id LIKE ?)');
    params.push(s, s, s, s);
  }

  addDateFilters({ conditions, params, from, to, month, year });

  const whereClause = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

  const [rows] = await pool.execute(
    `SELECT ${SELECT_COLUMNS} ${BASE_JOIN}
     ${whereClause}
     ORDER BY FIELD(pp.status,
       'pending_payment',
       'payment_uploaded',
       'payment_review',
       'confirmed',
       'rejected',
       'cancelled'
     ), pp.created_at DESC`,
    params,
  );
  return rows;
}

async function ensureBuyerRecordForPurchase(
  connection,
  {
    buyerUserId,
    buyerNameSnapshot,
    buyerPhoneSnapshot,
    buyerAddressSnapshot,
  },
) {
  const [users] = await connection.execute(
    `SELECT u.id_user, u.name, u.email, u.phone, p.address_line
     FROM users u
     LEFT JOIN user_buyer_profiles p ON p.user_id = u.id_user
     WHERE u.id_user = ? AND u.role = 'pembeli'
     FOR UPDATE`,
    [buyerUserId],
  );
  const user = users[0];
  if (!user) {
    throw createConflict('Akun pembeli tidak ditemukan');
  }

  const fullName =
    String(user.name || '').trim() || String(buyerNameSnapshot || '').trim();
  if (!fullName) {
    throw createConflict('Nama pembeli wajib tersedia untuk mencatat pemesanan');
  }

  const [result] = await connection.execute(
    `INSERT INTO buyer_records
       (linked_user_id, full_name, phone, email, address, data_source, recorded_by_user_id)
     VALUES (?, ?, ?, ?, ?, 'app_registration', ?)
     ON DUPLICATE KEY UPDATE id_buyer_record = LAST_INSERT_ID(id_buyer_record)`,
    [
      buyerUserId,
      fullName,
      String(user.phone || '').trim() ||
        String(buyerPhoneSnapshot || '').trim() ||
        null,
      String(user.email || '').trim().toLowerCase() || null,
      String(buyerAddressSnapshot || '').trim() ||
        String(user.address_line || '').trim() ||
        null,
      buyerUserId,
    ],
  );

  let buyerRecordId = Number(result.insertId) || 0;
  if (!buyerRecordId) {
    const [records] = await connection.execute(
      `SELECT id_buyer_record
       FROM buyer_records
       WHERE linked_user_id = ?
       LIMIT 1`,
      [buyerUserId],
    );
    buyerRecordId = Number(records[0]?.id_buyer_record) || 0;
  }
  if (!buyerRecordId) {
    throw new Error('Unable to resolve buyer record for purchase');
  }
  return buyerRecordId;
}

async function createPurchase({
  buyerUserId,
  propertyId,
  paymentMethod,
  buyerNameSnapshot,
  buyerPhoneSnapshot,
  buyerAddressSnapshot,
  notes,
  midtransOrderId,
  midtransTransactionId,
  midtransQrUrl,
  midtransPaymentStatus,
  midtransEnvironment,
  midtransExpiryTime,
}) {
  await ensureMidtransSchema();

  const isQris = String(paymentMethod).toUpperCase().includes('QRIS');
  const environment = String(midtransEnvironment || '').trim().toLowerCase();
  if (isQris && !['production', 'sandbox'].includes(environment)) {
    throw new Error('QRIS purchase must record its Midtrans environment');
  }
  const accountNumber = isQris ? '-' : '-';
  const accountName = isQris ? 'Midtrans Payment Gateway' : 'Kasir Astana Karya';
  const purchaseId = await withTransaction(async (connection) => {
    const [propertyRows] = await connection.execute(
      `SELECT status FROM properties WHERE id_property = ? FOR UPDATE`,
      [propertyId],
    );
    const property = propertyRows[0];
    if (!property) {
      throw createConflict('Properti tidak tersedia untuk dipesan');
    }

    const [existingPurchases] = await connection.execute(
      `SELECT id_purchase
       FROM property_purchases
       WHERE property_id = ?
         AND status IN ('pending_payment', 'payment_uploaded', 'payment_review', 'confirmed')
       LIMIT 1
       FOR UPDATE`,
      [propertyId],
    );
    if (
      !['Tersedia', 'available'].includes(property.status) ||
      existingPurchases.length > 0
    ) {
      throw createConflict('Properti tidak tersedia untuk dipesan (sudah dibooking atau terjual)');
    }

    const [propertyUpdate] = await connection.execute(
      `UPDATE properties
       SET status = 'Sedang Dibooking', updated_at = CURRENT_TIMESTAMP
       WHERE id_property = ? AND status IN ('Tersedia', 'available')`,
      [propertyId],
    );
    if (propertyUpdate.affectedRows !== 1) {
      throw createConflict('Properti tidak tersedia untuk dipesan (sudah dibooking atau terjual)');
    }

    const buyerRecordId = await ensureBuyerRecordForPurchase(connection, {
      buyerUserId,
      buyerNameSnapshot,
      buyerPhoneSnapshot,
      buyerAddressSnapshot,
    });

    const [result] = await connection.execute(
      `INSERT INTO property_purchases (
         buyer_user_id, buyer_record_id, property_id, payment_method,
         payment_account_number, payment_account_name, payment_amount, payment_due_at,
         buyer_name_snapshot, buyer_phone_snapshot, buyer_address_snapshot,
         notes, status,
         midtrans_order_id, midtrans_transaction_id, midtrans_qr_url,
         midtrans_payment_status, midtrans_environment, midtrans_expiry_time
       )
       SELECT ?, ?, ?, ?, ?, ?, p.price, DATE_ADD(NOW(), INTERVAL ? DAY), ?, ?, ?, ?, 'pending_payment',
              ?, ?, ?, ?, ?, ?
       FROM properties p
       WHERE p.id_property = ?`,
      [
        buyerUserId,
        buyerRecordId,
        propertyId,
        paymentMethod,
        accountNumber,
        accountName,
        PAYMENT_DEADLINE_DAYS,
        buyerNameSnapshot,
        buyerPhoneSnapshot || null,
        buyerAddressSnapshot || null,
        notes || null,
        midtransOrderId || null,
        midtransTransactionId || null,
        midtransQrUrl || null,
        midtransPaymentStatus || (isQris ? 'pending' : null),
        isQris ? environment : null,
        midtransExpiryTime || null,
        propertyId,
      ],
    );
    return result.insertId;
  });

  return findPurchaseById(purchaseId);
}

async function updateMidtransPayment({
  id,
  orderId,
  transactionId,
  qrUrl,
  paymentStatus,
  expiryTime,
  grossAmount,
  originalGrossAmount,
}) {
  await ensureMidtransSchema();
  await pool.execute(
    `UPDATE property_purchases
     SET midtrans_order_id = COALESCE(?, midtrans_order_id),
         midtrans_transaction_id = COALESCE(?, midtrans_transaction_id),
         midtrans_qr_url = COALESCE(?, midtrans_qr_url),
         midtrans_payment_status = COALESCE(?, midtrans_payment_status),
         midtrans_expiry_time = COALESCE(?, midtrans_expiry_time),
         midtrans_gross_amount = COALESCE(?, midtrans_gross_amount),
         midtrans_original_gross_amount = COALESCE(?, midtrans_original_gross_amount)
     WHERE id_purchase = ?`,
    [
      orderId || null,
      transactionId || null,
      qrUrl || null,
      paymentStatus || null,
      expiryTime || null,
      grossAmount || null,
      originalGrossAmount || null,
      id,
    ],
  );
  return findPurchaseById(id);
}

async function cancelFailedQrisPurchase(id) {
  return cancelPendingPurchase(
    id,
    'QRIS Midtrans gagal dibuat; silakan buat pesanan baru',
  );
}

async function updateMidtransStatus({ id, paymentStatus, transactionId }) {
  await ensureMidtransSchema();
  await pool.execute(
    `UPDATE property_purchases
     SET midtrans_payment_status = CASE
           WHEN LOWER(COALESCE(midtrans_payment_status, '')) = 'settlement'
             THEN midtrans_payment_status
           ELSE ?
         END,
         midtrans_transaction_id = COALESCE(?, midtrans_transaction_id)
     WHERE id_purchase = ?`,
    [paymentStatus, transactionId || null, id],
  );
  return findPurchaseById(id);
}

async function findPurchaseByMidtransOrderId(orderId) {
  await ensureMidtransSchema();
  const [rows] = await pool.execute(
    `SELECT ${SELECT_COLUMNS} ${BASE_JOIN} WHERE pp.midtrans_order_id = ? LIMIT 1`,
    [orderId],
  );
  return rows[0] || null;
}

async function confirmPurchaseByMidtrans({ id, transactionId }) {
  const confirmed = await withTransaction(async (connection) => {
    const context = await lockPurchaseAndProperty(connection, id);
    if (!context) return false;
    if (context.purchase.status !== 'pending_payment') return false;
    if (['Terjual', 'sold'].includes(context.propertyStatus)) return false;

    const otherReservations = context.relatedPurchases.filter(
      (row) =>
        String(row.id_purchase) !== String(id) &&
        PROPERTY_BLOCKING_PURCHASE_STATUSES.includes(row.status),
    );
    if (otherReservations.length > 0) return false;

    const [result] = await connection.execute(
      `UPDATE property_purchases
       SET status = 'confirmed',
           midtrans_payment_status = 'settlement',
           midtrans_transaction_id = COALESCE(?, midtrans_transaction_id),
           processed_by_name = 'Midtrans Gateway',
           processed_at = NOW()
       WHERE id_purchase = ? AND status = 'pending_payment'`,
      [transactionId || null, id],
    );
    if (result.affectedRows !== 1) return false;

    await syncPropertyAvailability(connection, context.purchase.property_id);
    return true;
  });

  return confirmed ? findPurchaseById(id) : null;
}

async function markPurchasePaymentReceivedForReview({ id, transactionId }) {
  const updated = await withTransaction(async (connection) => {
    const context = await lockPurchaseAndProperty(connection, id);
    if (!context || context.purchase.status === 'confirmed') return false;
    const hasOtherReservation = context.relatedPurchases.some(
      (row) =>
        String(row.id_purchase) !== String(id) &&
        PROPERTY_BLOCKING_PURCHASE_STATUSES.includes(row.status),
    );

    const [result] = await connection.execute(
      `UPDATE property_purchases
       SET status = 'payment_review',
           midtrans_payment_status = 'settlement',
           midtrans_transaction_id = COALESCE(?, midtrans_transaction_id),
           processed_by_user_id = NULL,
           processed_by_name = 'Midtrans Gateway',
           processed_at = NOW()
       WHERE id_purchase = ?
         AND status IN (
           'pending_payment',
           'payment_uploaded',
           'payment_review',
           'rejected',
           'cancelled'
         )`,
      [transactionId || null, id],
    );
    if (result.affectedRows !== 1) return false;

    if (
      !hasOtherReservation &&
      !['Terjual', 'sold'].includes(context.propertyStatus)
    ) {
      await syncPropertyAvailability(connection, context.purchase.property_id);
    }
    return true;
  });

  return updated ? findPurchaseById(id) : null;
}

async function markSandboxPaymentReceivedForReview({
  id,
  transactionId,
  paymentStatus,
}) {
  const sandboxPaymentStatus = String(paymentStatus || '').toLowerCase();
  if (!['sandbox_settlement', 'sandbox_capture'].includes(sandboxPaymentStatus)) {
    return null;
  }

  const updated = await withTransaction(async (connection) => {
    const context = await lockPurchaseAndProperty(connection, id);
    if (!context) return false;

    const purchase = context.purchase;
    if (
      purchase.status === 'payment_review' &&
      purchase.midtrans_payment_status === sandboxPaymentStatus
    ) {
      return true;
    }
    if (
      purchase.status !== 'pending_payment' ||
      String(purchase.payment_method || '').toUpperCase() !== 'QRIS' ||
      String(purchase.midtrans_environment || '').toLowerCase() !== 'sandbox'
    ) {
      return false;
    }

    const [result] = await connection.execute(
      `UPDATE property_purchases
       SET status = 'payment_review',
           midtrans_payment_status = ?,
           midtrans_transaction_id = COALESCE(?, midtrans_transaction_id),
           processed_by_user_id = NULL,
           processed_by_name = 'Midtrans Gateway',
           processed_at = NOW()
       WHERE id_purchase = ?
         AND status = 'pending_payment'
         AND payment_method = 'QRIS'
         AND midtrans_environment = 'sandbox'`,
      [sandboxPaymentStatus, transactionId || null, id],
    );
    if (result.affectedRows !== 1) return false;

    await syncPropertyAvailability(connection, purchase.property_id);
    return true;
  });

  return updated ? findPurchaseById(id) : null;
}

async function confirmPurchaseBySimulation({ id }) {
  const confirmed = await withTransaction(async (connection) => {
    const context = await lockPurchaseAndProperty(connection, id);
    if (
      !context ||
      context.purchase.status !== 'pending_payment' ||
      ['Terjual', 'sold'].includes(context.propertyStatus)
    ) {
      return false;
    }

    const otherReservations = context.relatedPurchases.filter(
      (row) =>
        String(row.id_purchase) !== String(id) &&
        PROPERTY_BLOCKING_PURCHASE_STATUSES.includes(row.status),
    );
    if (otherReservations.length > 0) return false;

    const [result] = await connection.execute(
      `UPDATE property_purchases
       SET status = 'confirmed',
           midtrans_payment_status = 'simulated',
           processed_by_user_id = NULL,
           processed_by_name = 'Sandbox Simulation',
           processed_at = NOW()
       WHERE id_purchase = ? AND status = 'pending_payment'`,
      [id],
    );
    if (result.affectedRows !== 1) return false;

    await syncPropertyAvailability(connection, context.purchase.property_id);
    return true;
  });

  return confirmed ? findPurchaseById(id) : null;
}

async function setPaymentProof({ id, paymentProofPath }) {
  const updated = await withTransaction(async (connection) => {
    const context = await lockPurchaseAndProperty(connection, id);
    if (
      !context ||
      !['pending_payment', 'rejected'].includes(context.purchase.status) ||
      ['Terjual', 'sold'].includes(context.propertyStatus)
    ) {
      return false;
    }

    const [result] = await connection.execute(
      `UPDATE property_purchases
       SET status = 'payment_uploaded',
           payment_proof_path = ?,
           payment_proof_uploaded_at = NOW(),
           rejection_reason = NULL,
           processed_at = NULL
       WHERE id_purchase = ? AND status IN ('pending_payment', 'rejected')`,
      [paymentProofPath, id],
    );
    if (result.affectedRows !== 1) return false;

    await syncPropertyAvailability(connection, context.purchase.property_id);
    return true;
  });

  return updated ? findPurchaseById(id) : null;
}

async function updatePurchaseStatus({
  id,
  status,
  rejectionReason,
  processedByUserId,
  processedByName,
}) {
  const updated = await withTransaction(async (connection) => {
    const context = await lockPurchaseAndProperty(connection, id);
    if (!context || !ACTIVE_PURCHASE_STATUSES.includes(context.purchase.status)) {
      return false;
    }
    if (status === 'cancelled' && context.purchase.status === 'payment_review') {
      return false;
    }

    if (status === 'confirmed') {
      if (['Terjual', 'sold'].includes(context.propertyStatus)) return false;
      const otherReservations = context.relatedPurchases.filter(
        (row) =>
          String(row.id_purchase) !== String(id) &&
          PROPERTY_BLOCKING_PURCHASE_STATUSES.includes(row.status),
      );
      if (otherReservations.length > 0) return false;
    }

    const [result] = await connection.execute(
      `UPDATE property_purchases
       SET status = ?,
           rejection_reason = ?,
           processed_by_user_id = ?,
           processed_by_name = ?,
           processed_at = NOW()
       WHERE id_purchase = ?
         AND status IN ('pending_payment', 'payment_uploaded', 'payment_review')`,
      [status, rejectionReason || null, processedByUserId, processedByName, id],
    );
    if (result.affectedRows !== 1) return false;

    await syncPropertyAvailability(connection, context.purchase.property_id);
    return true;
  });

  return updated ? findPurchaseById(id) : null;
}

async function findPropertyForPurchase(propertyId) {
  const [rows] = await pool.execute(
    `SELECT id_property AS id, title, location, price, status FROM properties WHERE id_property = ? LIMIT 1`,
    [propertyId],
  );
  return rows[0] || null;
}

async function findBuyerProfile(userId) {
  const [rows] = await pool.execute(
    `SELECT u.name,
            ubp.whatsapp,
            ubp.recipient_name,
            ubp.address_line,
            ubp.district,
            ubp.city,
            ubp.province,
            ubp.postal_code
     FROM users u
     LEFT JOIN user_buyer_profiles ubp ON ubp.user_id = u.id_user
     WHERE u.id_user = ?
     LIMIT 1`,
    [userId],
  );
  return rows[0] || null;
}

module.exports = {
  findPurchaseById,
  cancelOverduePendingPayments,
  findPurchasesByBuyerId,
  findAllPurchases,
  createPurchase,
  updateMidtransPayment,
  cancelFailedQrisPurchase,
  updateMidtransStatus,
  findPurchaseByMidtransOrderId,
  confirmPurchaseByMidtrans,
  markPurchasePaymentReceivedForReview,
  markSandboxPaymentReceivedForReview,
  confirmPurchaseBySimulation,
  setPaymentProof,
  updatePurchaseStatus,
  findPropertyForPurchase,
  findBuyerProfile,
};
