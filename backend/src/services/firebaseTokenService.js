const {
  getFirebaseProjectId,
  getFirebaseAuth,
  hasAdminCredentials,
} = require('../config/firebase');

const NETWORK_ERROR_CODES = new Set([
  'ECONNRESET',
  'ECONNREFUSED',
  'EHOSTUNREACH',
  'ENETUNREACH',
  'ETIMEDOUT',
  'EAI_AGAIN',
]);

function createError(message, statusCode) {
  const error = new Error(message);
  error.statusCode = statusCode;
  return error;
}

function isServiceUnavailableError(error) {
  if (!error) return false;
  if (NETWORK_ERROR_CODES.has(error.code)) return true;
  if (error.code === 'auth/internal-error' || error.code === 'app/network-error') return true;
  if (Number(error.response?.status) >= 500) return true;
  return false;
}

function normalizeProvider(signInProvider) {
  if (signInProvider === 'google.com') return 'google';
  if (signInProvider === 'facebook.com') return 'facebook';
  return 'local';
}

function extractLegacyGoogleIds(decoded) {
  const googleIdentities = decoded?.firebase?.identities?.['google.com'];
  if (!Array.isArray(googleIdentities)) {
    return [];
  }
  return googleIdentities.map((id) => String(id || '').trim()).filter(Boolean);
}

function createFirebaseTokenService({
  getAuthClient = () => getFirebaseAuth(environment),
  canCheckRevoked = () => hasAdminCredentials(environment),
  environment = process.env,
} = {}) {
  async function verifyIdToken(idToken, { expectedProviders = null } = {}) {
    const token = String(idToken || '').trim();
    if (!token || token.length > 10000) {
      throw createError('Token Firebase tidak valid.', 400);
    }

    const projectId = getFirebaseProjectId(environment);
    if (!projectId) {
      throw createError('Firebase Auth belum dikonfigurasi di server.', 503);
    }

    let decoded;
    try {
      const authClient = getAuthClient();
      const checkRevoked = Boolean(canCheckRevoked());
      decoded = await authClient.verifyIdToken(token, checkRevoked);
    } catch (error) {
      if (error?.statusCode) {
        throw error;
      }
      if (isServiceUnavailableError(error)) {
        throw createError('Layanan verifikasi Firebase Auth sedang tidak tersedia.', 503);
      }
      if (error?.code === 'auth/id-token-revoked') {
        throw createError('Sesi Firebase telah dicabut. Silakan masuk kembali.', 401);
      }
      throw createError('Token Firebase tidak valid atau sudah kedaluwarsa.', 401);
    }

    const uid = String(decoded?.uid || decoded?.sub || '').trim();
    const email = String(decoded?.email || '').trim().toLowerCase();
    if (!uid || !email) {
      throw createError('Token Firebase tidak memuat identitas email yang valid.', 401);
    }

    const signInProvider = String(decoded?.firebase?.sign_in_provider || '').trim();
    if (Array.isArray(expectedProviders) && expectedProviders.length > 0) {
      if (!expectedProviders.includes(signInProvider)) {
        throw createError(
          'Metode autentikasi Firebase tidak didukung untuk endpoint ini.',
          400,
        );
      }
    }

    const emailVerified = decoded.email_verified === true;
    if (signInProvider === 'google.com' && !emailVerified) {
      throw createError('Akun Google belum memiliki email terverifikasi.', 401);
    }

    const provider = normalizeProvider(signInProvider);
    const name = String(decoded.name || email.split('@')[0] || 'Pengguna').trim();

    return {
      provider,
      signInProvider,
      firebaseUid: uid,
      providerId: uid,
      legacyProviderIds: signInProvider === 'google.com' ? extractLegacyGoogleIds(decoded) : [],
      email,
      emailVerified,
      name,
      photoUrl: decoded.picture ? String(decoded.picture).trim() : null,
    };
  }

  async function syncUserToFirebase({ email, password, displayName }) {
    if (!canCheckRevoked()) {
      return null;
    }

    const authClient = getAuthClient();
    try {
      return await authClient.createUser({
        email,
        password,
        displayName: displayName || undefined,
      });
    } catch (error) {
      if (error?.code === 'auth/email-already-exists') {
        return null;
      }
      throw error;
    }
  }

  return { verifyIdToken, syncUserToFirebase };
}

const firebaseTokenService = createFirebaseTokenService();

module.exports = {
  createFirebaseTokenService,
  verifyIdToken: firebaseTokenService.verifyIdToken,
  syncUserToFirebase: firebaseTokenService.syncUserToFirebase,
};
