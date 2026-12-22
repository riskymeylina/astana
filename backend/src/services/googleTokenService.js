const { OAuth2Client } = require('google-auth-library');

function createError(message, statusCode) {
  const error = new Error(message);
  error.statusCode = statusCode;
  return error;
}

function createGoogleTokenService({
  client = new OAuth2Client(),
  environment = process.env,
} = {}) {
  async function verifyIdToken(idToken) {
    const audiences = String(environment.GOOGLE_OAUTH_CLIENT_IDS || '')
      .split(',')
      .map((clientId) => clientId.trim())
      .filter(Boolean);

    if (audiences.length === 0) {
      throw createError('Login Google belum dikonfigurasi di server.', 503);
    }

    let ticket;
    try {
      ticket = await client.verifyIdToken({
        idToken,
        audience: audiences,
      });
    } catch (error) {
      if (
        ['ECONNRESET', 'ECONNREFUSED', 'EHOSTUNREACH', 'ENETUNREACH', 'ETIMEDOUT', 'EAI_AGAIN']
          .includes(error.code) ||
        Number(error.response?.status) >= 500
      ) {
        throw createError('Layanan verifikasi Google sedang tidak tersedia.', 503);
      }
      throw createError('Token Google tidak valid atau sudah kedaluwarsa.', 401);
    }

    const payload = ticket.getPayload();
    if (
      !payload?.sub ||
      !payload.email ||
      payload.email_verified !== true
    ) {
      throw createError('Akun Google belum memiliki email terverifikasi.', 401);
    }

    return {
      provider: 'google',
      providerId: payload.sub,
      email: payload.email.trim().toLowerCase(),
      name: String(payload.name || payload.email.split('@')[0]).trim(),
      photoUrl: payload.picture || null,
    };
  }

  return { verifyIdToken };
}

const googleTokenService = createGoogleTokenService();

module.exports = {
  createGoogleTokenService,
  verifyIdToken: googleTokenService.verifyIdToken,
};
