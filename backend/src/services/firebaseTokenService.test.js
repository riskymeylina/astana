const assert = require('node:assert/strict');
const test = require('node:test');

const { createFirebaseTokenService } = require('./firebaseTokenService');

const validToken = 'header.payload.signature';

const googleDecodedToken = {
  uid: 'firebase-uid-123',
  sub: 'firebase-uid-123',
  email: 'Buyer@Example.com',
  email_verified: true,
  name: 'Google Buyer',
  picture: 'https://lh3.googleusercontent.com/avatar.png',
  firebase: {
    sign_in_provider: 'google.com',
    identities: {
      'google.com': ['108877665544332211'],
      email: ['Buyer@Example.com'],
    },
  },
};

test('Firebase Google ID tokens are verified and normalized with legacy Google IDs', async () => {
  let receivedArgs;
  const service = createFirebaseTokenService({
    getAuthClient: () => ({
      async verifyIdToken(token, checkRevoked) {
        receivedArgs = { token, checkRevoked };
        return googleDecodedToken;
      },
    }),
    canCheckRevoked: () => false,
    environment: { FIREBASE_PROJECT_ID: 'astana-95032' },
  });

  const identity = await service.verifyIdToken(validToken, {
    expectedProviders: ['google.com'],
  });

  assert.deepEqual(receivedArgs, { token: validToken, checkRevoked: false });
  assert.deepEqual(identity, {
    provider: 'google',
    signInProvider: 'google.com',
    firebaseUid: 'firebase-uid-123',
    providerId: 'firebase-uid-123',
    legacyProviderIds: ['108877665544332211'],
    email: 'buyer@example.com',
    emailVerified: true,
    name: 'Google Buyer',
    photoUrl: 'https://lh3.googleusercontent.com/avatar.png',
  });
});

test('Firebase verification enables revocation check when admin credentials exist', async () => {
  let checkRevokedUsed;
  const service = createFirebaseTokenService({
    getAuthClient: () => ({
      async verifyIdToken(_token, checkRevoked) {
        checkRevokedUsed = checkRevoked;
        return googleDecodedToken;
      },
    }),
    canCheckRevoked: () => true,
    environment: { FIREBASE_PROJECT_ID: 'astana-95032' },
  });

  await service.verifyIdToken(validToken);
  assert.equal(checkRevokedUsed, true);
});

test('Firebase password provider tokens normalize to local provider', async () => {
  const service = createFirebaseTokenService({
    getAuthClient: () => ({
      async verifyIdToken() {
        return {
          uid: 'firebase-pw-uid',
          email: 'user@example.com',
          email_verified: false,
          name: 'Local User',
          firebase: { sign_in_provider: 'password' },
        };
      },
    }),
    canCheckRevoked: () => false,
    environment: { FIREBASE_PROJECT_ID: 'astana-95032' },
  });

  const identity = await service.verifyIdToken(validToken, {
    expectedProviders: ['google.com', 'password'],
  });

  assert.equal(identity.provider, 'local');
  assert.equal(identity.signInProvider, 'password');
  assert.equal(identity.firebaseUid, 'firebase-pw-uid');
  assert.equal(identity.emailVerified, false);
  assert.deepEqual(identity.legacyProviderIds, []);
});

test('rejects unconfigured Firebase project ID with 503', async () => {
  let called = false;
  const service = createFirebaseTokenService({
    getAuthClient: () => ({
      async verifyIdToken() {
        called = true;
      },
    }),
    canCheckRevoked: () => false,
    environment: {},
  });

  await assert.rejects(service.verifyIdToken(validToken), {
    statusCode: 503,
    message: 'Firebase Auth belum dikonfigurasi di server.',
  });
  assert.equal(called, false);
});

test('rejects unverified Google emails and disallowed providers', async () => {
  const unverifiedService = createFirebaseTokenService({
    getAuthClient: () => ({
      async verifyIdToken() {
        return { ...googleDecodedToken, email_verified: false };
      },
    }),
    canCheckRevoked: () => false,
    environment: { FIREBASE_PROJECT_ID: 'astana-95032' },
  });

  await assert.rejects(unverifiedService.verifyIdToken(validToken), {
    statusCode: 401,
    message: 'Akun Google belum memiliki email terverifikasi.',
  });

  const wrongProviderService = createFirebaseTokenService({
    getAuthClient: () => ({
      async verifyIdToken() {
        return {
          ...googleDecodedToken,
          firebase: { sign_in_provider: 'password' },
        };
      },
    }),
    canCheckRevoked: () => false,
    environment: { FIREBASE_PROJECT_ID: 'astana-95032' },
  });

  await assert.rejects(
    wrongProviderService.verifyIdToken(validToken, {
      expectedProviders: ['google.com'],
    }),
    {
      statusCode: 400,
      message: 'Metode autentikasi Firebase tidak didukung untuk endpoint ini.',
    },
  );
});

test('maps revoked, invalid, and network errors cleanly', async () => {
  const revokedService = createFirebaseTokenService({
    getAuthClient: () => ({
      async verifyIdToken() {
        const err = new Error('revoked');
        err.code = 'auth/id-token-revoked';
        throw err;
      },
    }),
    canCheckRevoked: () => true,
    environment: { FIREBASE_PROJECT_ID: 'astana-95032' },
  });

  await assert.rejects(revokedService.verifyIdToken(validToken), {
    statusCode: 401,
    message: 'Sesi Firebase telah dicabut. Silakan masuk kembali.',
  });

  const invalidService = createFirebaseTokenService({
    getAuthClient: () => ({
      async verifyIdToken() {
        const err = new Error('expired');
        err.code = 'auth/id-token-expired';
        throw err;
      },
    }),
    canCheckRevoked: () => false,
    environment: { FIREBASE_PROJECT_ID: 'astana-95032' },
  });

  await assert.rejects(invalidService.verifyIdToken(validToken), {
    statusCode: 401,
    message: 'Token Firebase tidak valid atau sudah kedaluwarsa.',
  });

  const outageService = createFirebaseTokenService({
    getAuthClient: () => ({
      async verifyIdToken() {
        const err = new Error('network down');
        err.code = 'ETIMEDOUT';
        throw err;
      },
    }),
    canCheckRevoked: () => false,
    environment: { FIREBASE_PROJECT_ID: 'astana-95032' },
  });

  await assert.rejects(outageService.verifyIdToken(validToken), {
    statusCode: 503,
    message: 'Layanan verifikasi Firebase Auth sedang tidak tersedia.',
  });
});

test('syncUserToFirebase skips when admin credentials are absent and handles existing email', async () => {
  let called = false;
  const noCredService = createFirebaseTokenService({
    getAuthClient: () => ({
      async createUser() {
        called = true;
      },
    }),
    canCheckRevoked: () => false,
    environment: { FIREBASE_PROJECT_ID: 'astana-95032' },
  });

  assert.equal(
    await noCredService.syncUserToFirebase({
      email: 'a@b.com',
      password: 'password123',
      displayName: 'A',
    }),
    null,
  );
  assert.equal(called, false);

  const existingService = createFirebaseTokenService({
    getAuthClient: () => ({
      async createUser() {
        const err = new Error('already exists');
        err.code = 'auth/email-already-exists';
        throw err;
      },
    }),
    canCheckRevoked: () => true,
    environment: { FIREBASE_PROJECT_ID: 'astana-95032' },
  });

  assert.equal(
    await existingService.syncUserToFirebase({
      email: 'a@b.com',
      password: 'password123',
      displayName: 'A',
    }),
    null,
  );
});
