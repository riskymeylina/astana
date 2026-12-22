const assert = require('node:assert/strict');
const test = require('node:test');

const { createGoogleTokenService } = require('./googleTokenService');

const idToken = 'verified-id-token';
const validPayload = {
  sub: 'google-user-123',
  email: 'Buyer@Example.com',
  email_verified: true,
  name: 'Google Buyer',
  picture: 'https://example.com/avatar.png',
};

test('Google ID tokens are verified against configured audiences and normalized', async () => {
  let verifyOptions;
  const service = createGoogleTokenService({
    client: {
      async verifyIdToken(options) {
        verifyOptions = options;
        return { getPayload: () => validPayload };
      },
    },
    environment: {
      GOOGLE_OAUTH_CLIENT_IDS: 'web-client-id, mobile-client-id ',
    },
  });

  const identity = await service.verifyIdToken(idToken);

  assert.deepEqual(verifyOptions, {
    idToken,
    audience: ['web-client-id', 'mobile-client-id'],
  });
  assert.deepEqual(identity, {
    provider: 'google',
    providerId: 'google-user-123',
    email: 'buyer@example.com',
    name: 'Google Buyer',
    photoUrl: 'https://example.com/avatar.png',
  });
});

test('Google ID tokens are rejected when audience configuration is missing', async () => {
  let verificationAttempted = false;
  const service = createGoogleTokenService({
    client: {
      async verifyIdToken() {
        verificationAttempted = true;
      },
    },
    environment: {},
  });

  await assert.rejects(service.verifyIdToken(idToken), {
    statusCode: 503,
    message: 'Login Google belum dikonfigurasi di server.',
  });
  assert.equal(verificationAttempted, false);
});

test('Google ID tokens with unverified emails are rejected', async () => {
  const service = createGoogleTokenService({
    client: {
      async verifyIdToken() {
        return {
          getPayload: () => ({ ...validPayload, email_verified: false }),
        };
      },
    },
    environment: { GOOGLE_OAUTH_CLIENT_IDS: 'web-client-id' },
  });

  await assert.rejects(service.verifyIdToken(idToken), {
    statusCode: 401,
    message: 'Akun Google belum memiliki email terverifikasi.',
  });
});

test('invalid Google tokens cannot authenticate and verifier outages are explicit', async (t) => {
  await t.test('rejects invalid tokens', async () => {
    const service = createGoogleTokenService({
      client: {
        async verifyIdToken() {
          throw new Error('invalid audience');
        },
      },
      environment: { GOOGLE_OAUTH_CLIENT_IDS: 'web-client-id' },
    });

    await assert.rejects(service.verifyIdToken(idToken), {
      statusCode: 401,
      message: 'Token Google tidak valid atau sudah kedaluwarsa.',
    });
  });

  await t.test('reports Google verification outages as unavailable', async () => {
    const service = createGoogleTokenService({
      client: {
        async verifyIdToken() {
          const error = new Error('Google certificate endpoint unavailable');
          error.code = 'ETIMEDOUT';
          throw error;
        },
      },
      environment: { GOOGLE_OAUTH_CLIENT_IDS: 'web-client-id' },
    });

    await assert.rejects(service.verifyIdToken(idToken), {
      statusCode: 503,
      message: 'Layanan verifikasi Google sedang tidak tersedia.',
    });
  });
});
