const assert = require('node:assert/strict');
const test = require('node:test');

const pool = require('../config/db');
const consultationService = require('./consultationService');

function captureQueries(t) {
  const original = pool.execute;
  const queries = [];
  pool.execute = async (sql, params) => {
    queries.push({ sql, params });
    return [[], []];
  };
  t.after(() => {
    pool.execute = original;
  });
  return queries;
}

test('message queries filter hidden rows and redact hidden reply previews', async (t) => {
  const queries = captureQueries(t);

  await consultationService.findConsultationMessages(21, 10);

  assert.equal(queries.length, 1);
  assert.deepEqual(queries[0].params, [10, 21, 10]);
  assert.match(queries[0].sql, /consultation_message_user_hides reply_hidden/);
  assert.match(queries[0].sql, /reply_hidden\.message_id IS NOT NULL THEN 'Pesan ini tidak tersedia'/);
  assert.match(queries[0].sql, /hidden\.user_id = \?/);
});

test('buyer and staff chat previews exclude hidden messages and unread counts', async (t) => {
  const queries = captureQueries(t);

  await consultationService.findConsultationsByBuyerId(10);
  await consultationService.findAllConsultations({
    status: 'pending',
    viewerUserId: 7,
  });

  assert.equal(queries.length, 2);
  assert.deepEqual(queries[0].params, [10, 10, 10]);
  assert.deepEqual(queries[1].params, [7, 7, 'pending']);
  for (const { sql } of queries) {
    assert.match(sql, /last_message\.id_consultation_message/);
    assert.match(sql, /consultation_message_user_hides/);
    assert.match(sql, /deleted_at IS NULL/);
    assert.match(sql, /unread_count/);
  }
});

test('staff and admins count and mark only buyer-authored unread messages', async (t) => {
  const queries = captureQueries(t);

  for (const viewerRole of ['staf', 'admin']) {
    await consultationService.findAllConsultations({
      viewerUserId: 7,
      viewerRole,
    });
    await consultationService.markConsultationMessagesRead({
      consultationId: 21,
      viewerUserId: 7,
      viewerRole,
    });
  }

  assert.equal(queries.length, 4);
  for (const { sql } of queries) {
    assert.match(sql, /sender_role = 'pembeli'/);
    assert.doesNotMatch(sql, /sender_user_id <>/);
  }
});

test('buyers count and mark only staff- or admin-authored unread messages', async (t) => {
  const queries = captureQueries(t);

  await consultationService.findConsultationsByBuyerId(10, 10, 'pembeli');
  await consultationService.markConsultationMessagesRead({
    consultationId: 21,
    viewerUserId: 10,
    viewerRole: 'pembeli',
  });

  assert.equal(queries.length, 2);
  for (const { sql } of queries) {
    assert.match(sql, /sender_role IN \('staf', 'admin'\)/);
    assert.doesNotMatch(sql, /sender_user_id <>/);
  }
});

test('global deletion repeats sender and room ownership in the database update', async (t) => {
  const original = pool.execute;
  let query;
  let params;
  pool.execute = async (sql, values) => {
    query = sql;
    params = values;
    return [{ affectedRows: 1 }, []];
  };
  t.after(() => {
    pool.execute = original;
  });

  const deleted = await consultationService.deleteConsultationMessageForEveryone({
    consultationId: 21,
    messageId: 5,
    senderUserId: 7,
  });

  assert.equal(deleted, true);
  assert.match(query, /consultation_id = \?/);
  assert.match(query, /sender_user_id = \?/);
  assert.match(query, /deleted_at IS NULL/);
  assert.deepEqual(params, [7, 5, 21, 7]);
});
