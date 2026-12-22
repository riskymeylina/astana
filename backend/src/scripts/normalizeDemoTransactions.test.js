const assert = require('node:assert/strict');
const test = require('node:test');

const { normalizeDemoTransactions } = require('./normalizeDemoTransactions');

const applyEnvironment = {
  MIDTRANS_IS_PRODUCTION: 'false',
  ALLOW_DEMO_TRANSACTION_NORMALIZATION: 'true',
  DEMO_NORMALIZATION_SERVER_STOPPED: 'true',
};

function emptyDatabasePool(state) {
  return {
    async getConnection() {
      return {
        async beginTransaction() {},
        async commit() {
          state.committed = true;
        },
        async rollback() {
          state.rolledBack = true;
        },
        release() {},
        async execute(sql) {
          if (sql.includes('SELECT operation_key')) {
            return [state.completed ? [{ operation_key: 'done' }] : [], []];
          }
          if (sql.includes('SELECT id_purchase AS id')) return [[], []];
          if (sql.includes('SELECT hs.id_historical_sale')) return [[], []];
          if (sql.includes('SELECT id_property, status')) return [[], []];
          throw new Error(`Unexpected SQL in test: ${sql}`);
        },
      };
    },
  };
}

test('normalization defaults to a dry run and rolls back', async () => {
  const state = { committed: false, rolledBack: false, completed: false };

  const result = await normalizeDemoTransactions({
    databasePool: emptyDatabasePool(state),
    environment: { MIDTRANS_IS_PRODUCTION: 'false' },
  });

  assert.equal(result.mode, 'dry-run');
  assert.equal(result.canonicalTransactionsBefore, 0);
  assert.equal(state.committed, false);
  assert.equal(state.rolledBack, true);
});

test('demo normalization refuses Production mode before connecting', async () => {
  let connectionRequested = false;
  const databasePool = {
    async getConnection() {
      connectionRequested = true;
      throw new Error('Must not connect');
    },
  };

  await assert.rejects(
    normalizeDemoTransactions({
      databasePool,
      environment: { MIDTRANS_IS_PRODUCTION: 'true' },
    }),
    /MIDTRANS_IS_PRODUCTION=false/,
  );
  assert.equal(connectionRequested, false);
});

test('applying normalization requires explicit opt-in and a stopped backend', async () => {
  let connectionRequested = false;
  const databasePool = {
    async getConnection() {
      connectionRequested = true;
      throw new Error('Must not connect');
    },
  };

  await assert.rejects(
    normalizeDemoTransactions({
      databasePool,
      environment: { MIDTRANS_IS_PRODUCTION: 'false' },
      apply: true,
    }),
    /ALLOW_DEMO_TRANSACTION_NORMALIZATION=true/,
  );
  assert.equal(connectionRequested, false);

  await assert.rejects(
    normalizeDemoTransactions({
      databasePool,
      environment: {
        MIDTRANS_IS_PRODUCTION: 'false',
        ALLOW_DEMO_TRANSACTION_NORMALIZATION: 'true',
      },
      apply: true,
    }),
    /DEMO_NORMALIZATION_SERVER_STOPPED=true/,
  );
  assert.equal(connectionRequested, false);
});

test('normalization keeps the two newest canonical sales across both sources', async () => {
  const onlineRows = [
    {
      id: 104,
      buyer_record_id: 1,
      property_id: 50,
      status: 'confirmed',
      midtrans_payment_status: 'settlement',
      processed_at: '2026-01-05T00:00:00Z',
    },
    {
      id: 103,
      buyer_record_id: 2,
      property_id: 51,
      status: 'confirmed',
      midtrans_payment_status: 'simulated',
      processed_at: '2026-01-04T00:00:00Z',
    },
    {
      id: 102,
      buyer_record_id: 3,
      property_id: 52,
      status: 'confirmed',
      midtrans_payment_status: 'settlement',
      processed_at: '2026-01-01T00:00:00Z',
    },
  ];
  const historicalRows = [
    {
      id_historical_sale: 200,
      buyer_record_id: 4,
      property_id: 53,
      status: 'completed',
      transaction_date: '2026-01-02',
    },
    {
      id_historical_sale: 199,
      buyer_record_id: 1,
      property_id: 50,
      status: 'completed',
      transaction_date: '2026-01-03',
    },
  ];
  const state = {
    committed: false,
    rolledBack: false,
    completed: false,
    cancelledPurchases: [],
    cancelledHistoricalSales: [],
    propertyStatuses: new Map([
      ['50', 'Terjual'],
      ['51', 'Terjual'],
      ['52', 'Terjual'],
      ['53', 'Terjual'],
    ]),
  };
  const databasePool = {
    async getConnection() {
      return {
        async beginTransaction() {},
        async commit() {
          state.committed = true;
        },
        async rollback() {
          state.rolledBack = true;
        },
        release() {},
        async execute(sql, params = []) {
          if (sql.includes('SELECT operation_key')) return [[], []];
          if (sql.includes('SELECT id_purchase AS id')) return [onlineRows, []];
          if (sql.includes('SELECT hs.id_historical_sale')) {
            return [historicalRows, []];
          }
          if (sql.includes('SELECT id_property, status')) {
            return [[
              { id_property: 50, status: 'Terjual' },
              { id_property: 51, status: 'Terjual' },
              { id_property: 52, status: 'Terjual' },
              { id_property: 53, status: 'Terjual' },
            ], []];
          }
          if (sql.includes("UPDATE property_purchases")) {
            state.cancelledPurchases = params;
            return [{ affectedRows: params.length }, []];
          }
          if (sql.includes("UPDATE historical_sales")) {
            state.cancelledHistoricalSales = params;
            return [{ affectedRows: params.length }, []];
          }
          if (sql.includes('UPDATE properties')) {
            state.propertyStatuses.set(String(params[1]), params[0]);
            return [{ affectedRows: 1 }, []];
          }
          if (sql.includes('INSERT INTO backend_maintenance_operations')) {
            assert.deepEqual(params, [
              'demo-confirmed-transactions-normalized-v1',
              5,
            ]);
            return [{ affectedRows: 1 }, []];
          }
          throw new Error(`Unexpected SQL in test: ${sql}`);
        },
      };
    },
  };

  const result = await normalizeDemoTransactions({
    databasePool,
    environment: applyEnvironment,
    apply: true,
  });

  assert.equal(result.canonicalTransactionsBefore, 4);
  assert.deepEqual(result.retainedTransactions, [
    { source: 'online', id: 104, propertyId: 50 },
    { source: 'online', id: 103, propertyId: 51 },
  ]);
  assert.equal(result.cancelledPurchases, 1);
  assert.equal(result.cancelledHistoricalSales, 2);
  assert.equal(result.propertiesToReopen, 2);
  assert.deepEqual(state.cancelledPurchases, [102]);
  assert.deepEqual(state.cancelledHistoricalSales, [200, 199]);
  assert.equal(state.propertyStatuses.get('52'), 'Tersedia');
  assert.equal(state.propertyStatuses.get('53'), 'Tersedia');
  assert.equal(state.committed, true);
  assert.equal(state.rolledBack, false);
});

test('normalization refuses to run again for the same database', async () => {
  const state = {
    committed: false,
    rolledBack: false,
    completed: true,
  };

  await assert.rejects(
    normalizeDemoTransactions({
      databasePool: emptyDatabasePool(state),
      environment: applyEnvironment,
      apply: true,
    }),
    /already been run/,
  );
  assert.equal(state.committed, false);
  assert.equal(state.rolledBack, true);
});
