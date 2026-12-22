require('dotenv').config();
const pool = require('../config/db');
const reportService = require('../services/reportService');

const OPERATION_KEY = 'demo-confirmed-transactions-normalized-v1';
const BLOCKING_PURCHASE_STATUSES = [
  'pending_payment',
  'payment_uploaded',
  'payment_review',
  'confirmed',
];
const INVENTORY_STATUSES = new Set([
  'tersedia',
  'available',
  'sedang dibooking',
  'booking',
  'terjual',
  'sold',
]);

function rowId(row) {
  return row.source === 'online' ? row.id : row.id_historical_sale;
}

function rowTimestamp(row) {
  const value = row.source === 'online'
    ? row.processed_at || row.updated_at || row.created_at
    : row.transaction_date || row.updated_at || row.recorded_at;
  const timestamp = Date.parse(value || '');
  return Number.isFinite(timestamp) ? timestamp : 0;
}

async function normalizeDemoTransactions({
  databasePool = pool,
  environment = process.env,
  apply = false,
} = {}) {
  if (String(environment.MIDTRANS_IS_PRODUCTION || '').trim().toLowerCase() !== 'false') {
    throw new Error('Refusing to normalize transactions unless MIDTRANS_IS_PRODUCTION=false.');
  }
  if (apply && environment.ALLOW_DEMO_TRANSACTION_NORMALIZATION !== 'true') {
    throw new Error(
      'Set ALLOW_DEMO_TRANSACTION_NORMALIZATION=true to explicitly opt in.',
    );
  }
  if (apply && environment.DEMO_NORMALIZATION_SERVER_STOPPED !== 'true') {
    throw new Error(
      'Set DEMO_NORMALIZATION_SERVER_STOPPED=true only after stopping the backend.',
    );
  }

  const connection = await databasePool.getConnection();
  let transactionOpen = false;
  try {
    await connection.beginTransaction();
    transactionOpen = true;

    let completedOperations;
    try {
      [completedOperations] = await connection.execute(
        `SELECT operation_key
         FROM backend_maintenance_operations
         WHERE operation_key = ?
         FOR UPDATE`,
        [OPERATION_KEY],
      );
    } catch (error) {
      if (error.code === 'ER_NO_SUCH_TABLE') {
        throw new Error('Run npm run migrate before demo transaction normalization.');
      }
      throw error;
    }
    if (completedOperations.length > 0) {
      throw new Error('Demo transaction normalization has already been run for this database.');
    }

    const [activePurchases] = await connection.execute(
      `SELECT id_purchase AS id,
              buyer_user_id,
              buyer_record_id,
              property_id,
              buyer_name_snapshot,
              buyer_phone_snapshot,
              status,
              midtrans_payment_status,
              processed_at,
              updated_at,
              created_at
       FROM property_purchases
       WHERE status IN (?, ?, ?, ?)
       ORDER BY id_purchase DESC
       FOR UPDATE`,
      BLOCKING_PURCHASE_STATUSES,
    );
    const confirmedPurchases = activePurchases.filter(
      (row) => row.status === 'confirmed',
    );
    const [historicalSales] = await connection.execute(
      `SELECT hs.id_historical_sale,
              hs.buyer_record_id,
              hs.property_id,
              hs.property_name_snapshot,
              hs.transaction_date,
              hs.status,
              hs.updated_at,
              hs.recorded_at,
              br.full_name AS buyer_full_name,
              br.phone AS buyer_phone,
              br.linked_user_id AS buyer_linked_user_id
       FROM historical_sales hs
       INNER JOIN buyer_records br ON br.id_buyer_record = hs.buyer_record_id
       WHERE hs.status = 'completed'
       ORDER BY hs.id_historical_sale DESC
       FOR UPDATE`,
    );

    const canonicalRows = reportService
      .aggregateTransactions(confirmedPurchases, historicalSales)
      .canonicalRows
      .sort((left, right) => rowTimestamp(right) - rowTimestamp(left));
    const retainedRows = canonicalRows.slice(0, 2);
    const retainedOnlineIds = new Set(
      retainedRows
        .filter((row) => row.source === 'online')
        .map((row) => String(row.id)),
    );
    const retainedHistoricalIds = new Set(
      retainedRows
        .filter((row) => row.source === 'historical')
        .map((row) => String(row.id_historical_sale)),
    );
    const olderPurchases = confirmedPurchases.filter(
      (row) => !retainedOnlineIds.has(String(row.id)),
    );
    const olderHistoricalSales = historicalSales.filter(
      (row) => !retainedHistoricalIds.has(String(row.id_historical_sale)),
    );

    const [properties] = await connection.execute(
      `SELECT id_property, status
       FROM properties
       ORDER BY id_property ASC
       FOR UPDATE`,
    );
    const activeByProperty = new Map();
    for (const purchase of activePurchases) {
      if (
        purchase.status === 'confirmed' &&
        !retainedOnlineIds.has(String(purchase.id))
      ) {
        continue;
      }
      const propertyId = String(purchase.property_id);
      const rows = activeByProperty.get(propertyId) || [];
      rows.push(purchase.status);
      activeByProperty.set(propertyId, rows);
    }

    const historicalByProperty = new Set(
      historicalSales
        .filter((sale) =>
          retainedHistoricalIds.has(String(sale.id_historical_sale)),
        )
        .map((sale) => String(sale.property_id))
        .filter((id) => id !== 'null'),
    );
    const propertyUpdates = [];
    for (const property of properties) {
      if (!INVENTORY_STATUSES.has(String(property.status || '').toLowerCase())) {
        continue;
      }
      const propertyId = String(property.id_property);
      const purchaseStatuses = activeByProperty.get(propertyId) || [];
      const hasConfirmedPurchase = purchaseStatuses.includes('confirmed');
      const hasActivePurchase = purchaseStatuses.some((status) =>
        ['pending_payment', 'payment_uploaded', 'payment_review'].includes(status),
      );
      const hasHistoricalSale = historicalByProperty.has(propertyId);
      const targetStatus = hasConfirmedPurchase || hasHistoricalSale
        ? 'Terjual'
        : hasActivePurchase
          ? 'Sedang Dibooking'
          : 'Tersedia';
      if (property.status !== targetStatus) {
        propertyUpdates.push({
          id: property.id_property,
          previousStatus: property.status,
          status: targetStatus,
        });
      }
    }

    if (apply) {
      if (olderPurchases.length > 0) {
        const placeholders = olderPurchases.map(() => '?').join(', ');
        await connection.execute(
          `UPDATE property_purchases
           SET status = 'cancelled',
               cancelled_at = COALESCE(cancelled_at, NOW()),
               rejection_reason = 'Cancelled by explicit demo transaction normalization'
           WHERE status = 'confirmed'
             AND id_purchase IN (${placeholders})`,
          olderPurchases.map((row) => row.id),
        );
      }
      if (olderHistoricalSales.length > 0) {
        const placeholders = olderHistoricalSales.map(() => '?').join(', ');
        await connection.execute(
          `UPDATE historical_sales
           SET status = 'cancelled',
               notes = CONCAT_WS(
                 '\\n',
                 NULLIF(notes, ''),
                 'Cancelled by explicit demo transaction normalization'
               )
           WHERE status = 'completed'
             AND id_historical_sale IN (${placeholders})`,
          olderHistoricalSales.map((row) => row.id_historical_sale),
        );
      }
      for (const update of propertyUpdates) {
        await connection.execute(
          `UPDATE properties
           SET status = ?, updated_at = CURRENT_TIMESTAMP
           WHERE id_property = ?`,
          [update.status, update.id],
        );
      }

      await connection.execute(
        `INSERT INTO backend_maintenance_operations (operation_key, affected_count)
         VALUES (?, ?)`,
        [
          OPERATION_KEY,
          olderPurchases.length + olderHistoricalSales.length + propertyUpdates.length,
        ],
      );
      await connection.commit();
      transactionOpen = false;
    } else {
      await connection.rollback();
      transactionOpen = false;
    }

    return {
      mode: apply ? 'applied' : 'dry-run',
      confirmedPurchasesBefore: confirmedPurchases.length,
      completedHistoricalSalesBefore: historicalSales.length,
      canonicalTransactionsBefore: canonicalRows.length,
      retainedTransactions: retainedRows.map((row) => ({
        source: row.source,
        id: rowId(row),
        propertyId: row.property_id,
      })),
      cancelledPurchases: olderPurchases.length,
      cancelledHistoricalSales: olderHistoricalSales.length,
      propertiesToUpdate: propertyUpdates.length,
      propertiesToReopen: propertyUpdates.filter(
        (update) =>
          ['Terjual', 'sold'].includes(update.previousStatus) &&
          update.status === 'Tersedia',
      ).length,
    };
  } catch (error) {
    if (transactionOpen) {
      try {
        await connection.rollback();
      } catch (_) {}
    }
    throw error;
  } finally {
    connection.release();
  }
}

if (require.main === module) {
  const apply = process.argv.includes('--apply');
  normalizeDemoTransactions({ apply })
    .then((result) => {
      console.log('Demo transaction normalization:', JSON.stringify(result));
      if (!apply) {
        console.log('Dry run only. Add --apply and the required environment flags to commit.');
      }
    })
    .catch((error) => {
      console.error('Demo transaction normalization failed:', error.message);
      process.exitCode = 1;
    })
    .finally(() => pool.end());
}

module.exports = {
  normalizeDemoTransactions,
};
