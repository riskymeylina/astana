const fs = require('fs');
const path = require('path');
const {
  initializeApp,
  getApps,
  cert,
  applicationDefault,
} = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');

const APP_NAME = 'astana-firebase-admin';

let _hasAdminCredentials = false;
let _cachedApp = null;

function getFirebaseProjectId(environment = process.env) {
  return String(environment.FIREBASE_PROJECT_ID || '').trim();
}

function loadServiceAccountFromJson(rawValue) {
  const trimmed = String(rawValue || '').trim();
  if (!trimmed) {
    return null;
  }

  let jsonText = trimmed;
  if (!trimmed.startsWith('{')) {
    jsonText = Buffer.from(trimmed, 'base64').toString('utf8');
  }

  const parsed = JSON.parse(jsonText);
  if (!parsed || typeof parsed !== 'object' || !parsed.private_key || !parsed.client_email) {
    throw new Error('FIREBASE_SERVICE_ACCOUNT_JSON tidak valid (client_email/private_key tidak ditemukan).');
  }
  return parsed;
}

function loadServiceAccountFromPath(filePath) {
  const trimmed = String(filePath || '').trim();
  if (!trimmed) {
    return null;
  }

  const resolvedPath = path.isAbsolute(trimmed)
    ? trimmed
    : path.resolve(process.cwd(), trimmed);

  if (!fs.existsSync(resolvedPath)) {
    throw new Error(`File service account Firebase tidak ditemukan: ${resolvedPath}`);
  }

  const raw = fs.readFileSync(resolvedPath, 'utf8');
  const parsed = JSON.parse(raw);
  if (!parsed || typeof parsed !== 'object' || !parsed.private_key || !parsed.client_email) {
    throw new Error('Isi file service account Firebase tidak valid.');
  }
  return parsed;
}

function getFirebaseAdminApp(environment = process.env) {
  if (_cachedApp) {
    return _cachedApp;
  }

  const existing = getApps().find((app) => app.name === APP_NAME);
  if (existing) {
    _cachedApp = existing;
    return _cachedApp;
  }

  const projectId = getFirebaseProjectId(environment);
  if (!projectId) {
    const error = new Error('Firebase Auth belum dikonfigurasi di server.');
    error.statusCode = 503;
    throw error;
  }

  const serviceAccountJson = loadServiceAccountFromJson(
    environment.FIREBASE_SERVICE_ACCOUNT_JSON,
  );
  if (serviceAccountJson) {
    _hasAdminCredentials = true;
    _cachedApp = initializeApp(
      {
        credential: cert(serviceAccountJson),
        projectId: serviceAccountJson.project_id || projectId,
      },
      APP_NAME,
    );
    return _cachedApp;
  }

  const serviceAccountPath = loadServiceAccountFromPath(
    environment.FIREBASE_SERVICE_ACCOUNT_PATH,
  );
  if (serviceAccountPath) {
    _hasAdminCredentials = true;
    _cachedApp = initializeApp(
      {
        credential: cert(serviceAccountPath),
        projectId: serviceAccountPath.project_id || projectId,
      },
      APP_NAME,
    );
    return _cachedApp;
  }

  if (String(environment.GOOGLE_APPLICATION_CREDENTIALS || '').trim()) {
    _hasAdminCredentials = true;
    _cachedApp = initializeApp(
      {
        credential: applicationDefault(),
        projectId,
      },
      APP_NAME,
    );
    return _cachedApp;
  }

  // Verification of Firebase ID tokens (signature, aud, iss, exp, sub) works
  // using Google's public x509 certificates with only projectId configured.
  _hasAdminCredentials = false;
  _cachedApp = initializeApp({ projectId }, APP_NAME);
  return _cachedApp;
}

function hasAdminCredentials(environment = process.env) {
  return Boolean(
    _hasAdminCredentials ||
      String(environment.FIREBASE_SERVICE_ACCOUNT_JSON || '').trim() ||
      String(environment.FIREBASE_SERVICE_ACCOUNT_PATH || '').trim() ||
      String(environment.GOOGLE_APPLICATION_CREDENTIALS || '').trim(),
  );
}

function getFirebaseAuth(environment = process.env) {
  return getAuth(getFirebaseAdminApp(environment));
}

module.exports = {
  getFirebaseProjectId,
  getFirebaseAdminApp,
  getFirebaseAuth,
  hasAdminCredentials,
};
