const assert = require('node:assert/strict');
const test = require('node:test');

const consultationService = require('../services/consultationService');
const consultationController = require('./consultationController');

function replaceMethod(target, name, implementation, t) {
  const original = target[name];
  target[name] = implementation;
  t.after(() => {
    target[name] = original;
  });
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

function makeConsultation() {
  return {
    id: 21,
    buyer_user_id: 10,
    status: 'contacted',
  };
}

test('message edits are restricted to the sender', async (t) => {
  let updateCalled = false;
  replaceMethod(
    consultationService,
    'findConsultationById',
    async () => makeConsultation(),
    t,
  );
  replaceMethod(
    consultationService,
    'findConsultationMessageById',
    async () => ({
      id: 5,
      consultation_id: 21,
      sender_user_id: 10,
      message_type: 'text',
    }),
    t,
  );
  replaceMethod(
    consultationService,
    'updateConsultationMessage',
    async () => {
      updateCalled = true;
    },
    t,
  );

  let forwardedError;
  await consultationController.updateConsultationMessage(
    {
      params: { id: '21', messageId: '5' },
      user: { sub: 7, role: 'staf' },
      body: { message: 'Pesan yang diubah' },
    },
    makeResponse(),
    (error) => {
      forwardedError = error;
    },
  );

  assert.equal(forwardedError.statusCode, 403);
  assert.equal(updateCalled, false);
});

test('a sender can edit their own text message', async (t) => {
  replaceMethod(
    consultationService,
    'findConsultationById',
    async () => makeConsultation(),
    t,
  );
  replaceMethod(
    consultationService,
    'findConsultationMessageById',
    async () => ({
      id: 5,
      consultation_id: 21,
      sender_user_id: 7,
      sender_role: 'staf',
      message_type: 'text',
      message: 'Versi baru',
      created_at: '2026-12-18T10:00:00.000Z',
      edited_at: '2026-12-18T10:05:00.000Z',
    }),
    t,
  );
  replaceMethod(
    consultationService,
    'updateConsultationMessage',
    async () => ({
      id: 5,
      consultation_id: 21,
      sender_user_id: 7,
      sender_name: 'Staf',
      sender_role: 'staf',
      message_type: 'text',
      message: 'Versi baru',
      created_at: '2026-12-18T10:00:00.000Z',
      edited_at: '2026-12-18T10:05:00.000Z',
    }),
    t,
  );

  const response = makeResponse();
  await consultationController.updateConsultationMessage(
    {
      params: { id: '21', messageId: '5' },
      user: { sub: 7, role: 'staf' },
      body: { message: 'Versi baru' },
    },
    response,
    (error) => {
      throw error;
    },
  );

  assert.equal(response.statusCode, 200);
  assert.equal(response.body.chatMessage.message, 'Versi baru');
  assert.equal(response.body.chatMessage.editedAt, '2026-12-18T10:05:00.000Z');
});

test('a participant cannot delete another sender message for everyone', async (t) => {
  let deleteCalled = false;
  replaceMethod(
    consultationService,
    'findConsultationById',
    async () => makeConsultation(),
    t,
  );
  replaceMethod(
    consultationService,
    'findConsultationMessageById',
    async () => ({
      id: 5,
      sender_user_id: 10,
      message_type: 'text',
      media_path: null,
    }),
    t,
  );
  replaceMethod(
    consultationService,
    'deleteConsultationMessageForEveryone',
    async () => {
      deleteCalled = true;
      return true;
    },
    t,
  );

  let forwardedError;
  await consultationController.deleteConsultationMessage(
    {
      params: { id: '21', messageId: '5' },
      user: { sub: 7, role: 'staf' },
      body: { scope: 'everyone' },
    },
    makeResponse(),
    (error) => {
      forwardedError = error;
    },
  );

  assert.equal(forwardedError.statusCode, 403);
  assert.equal(deleteCalled, false);
});

test('a participant can hide another sender message for themselves', async (t) => {
  let hiddenMessage;
  replaceMethod(
    consultationService,
    'findConsultationById',
    async () => makeConsultation(),
    t,
  );
  replaceMethod(
    consultationService,
    'findConsultationMessageById',
    async () => ({
      id: 5,
      sender_user_id: 7,
      message_type: 'text',
      media_path: null,
    }),
    t,
  );
  replaceMethod(
    consultationService,
    'hideConsultationMessageForUser',
    async (payload) => {
      hiddenMessage = payload;
    },
    t,
  );

  const response = makeResponse();
  await consultationController.deleteConsultationMessage(
    {
      params: { id: '21', messageId: '5' },
      user: { sub: 10, role: 'pembeli' },
      body: { scope: 'me' },
    },
    response,
    (error) => {
      throw error;
    },
  );

  assert.equal(response.statusCode, 200);
  assert.deepEqual(hiddenMessage, {
    consultationId: 21,
    messageId: 5,
    userId: 10,
  });
});

test('a sender can soft-delete their own message for everyone', async (t) => {
  let deleteRequest;
  replaceMethod(
    consultationService,
    'findConsultationById',
    async () => makeConsultation(),
    t,
  );
  replaceMethod(
    consultationService,
    'findConsultationMessageById',
    async () => ({
      id: 5,
      sender_user_id: 7,
      message_type: 'text',
      media_path: null,
    }),
    t,
  );
  replaceMethod(
    consultationService,
    'deleteConsultationMessageForEveryone',
    async (payload) => {
      deleteRequest = payload;
      return true;
    },
    t,
  );

  const response = makeResponse();
  await consultationController.deleteConsultationMessage(
    {
      params: { id: '21', messageId: '5' },
      user: { sub: 7, role: 'staf' },
      body: { scope: 'everyone' },
    },
    response,
    (error) => {
      throw error;
    },
  );

  assert.equal(response.statusCode, 200);
  assert.deepEqual(deleteRequest, {
    consultationId: 21,
    messageId: 5,
    senderUserId: 7,
  });
});

test('hidden consultation media is not served to the viewer', async (t) => {
  replaceMethod(
    consultationService,
    'findConsultationById',
    async () => makeConsultation(),
    t,
  );
  replaceMethod(
    consultationService,
    'findConsultationMessageById',
    async (_consultationId, _messageId, viewerUserId) => {
      assert.equal(viewerUserId, 10);
      return null;
    },
    t,
  );

  let forwardedError;
  await consultationController.getConsultationMessageMedia(
    {
      params: { id: '21', messageId: '5' },
      user: { sub: 10, role: 'pembeli' },
    },
    {
      sendFile() {
        assert.fail('must not serve hidden media');
      },
    },
    (error) => {
      forwardedError = error;
    },
  );

  assert.equal(forwardedError.statusCode, 404);
});
