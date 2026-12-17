require('dotenv').config();
const fs = require('fs');
const path = require('path');
const express = require('express');
const cors = require('cors');
const authRoutes = require('./routes/authRoutes');
const propertyRoutes = require('./routes/propertyRoutes');
const surveyRoutes = require('./routes/surveyRoutes');
const purchaseRoutes = require('./routes/purchaseRoutes');
const consultationRoutes = require('./routes/consultationRoutes');
const notificationRoutes = require('./routes/notificationRoutes');
const adminPropertyRoutes = require('./routes/adminPropertyRoutes');
const adminUserRoutes = require('./routes/adminUserRoutes');
const reportRoutes = require('./routes/reportRoutes');
const invoiceRoutes = require('./routes/invoiceRoutes');
const errorHandler = require('./middleware/errorHandler');
const { getAllowedCorsOrigins } = require('./config/security');

const app = express();
app.set('trust proxy', 1);
const allowedOrigins = getAllowedCorsOrigins();
const allowAllOrigins = allowedOrigins.includes('*');
const localHosts = new Set(['localhost', '127.0.0.1', '::1']);

function isPrivateLanHostname(hostname) {
  if (!hostname) return false;
  if (hostname.startsWith('192.168.') || hostname.startsWith('10.')) {
    return true;
  }
  const match172 = /^172\.(\d{1,3})\./.exec(hostname);
  if (match172) {
    const secondOctet = Number(match172[1]);
    return secondOctet >= 16 && secondOctet <= 31;
  }
  return false;
}

function isLocalOrLanOrigin(origin) {
  try {
    const parsed = new URL(origin);
    if (!['http:', 'https:'].includes(parsed.protocol)) {
      return false;
    }
    return localHosts.has(parsed.hostname) || isPrivateLanHostname(parsed.hostname);
  } catch (_) {
    return false;
  }
}

function isSameRequestHost(origin, req) {
  try {
    const parsed = new URL(origin);
    const forwardedHost = String(req.headers['x-forwarded-host'] || '')
      .split(',')[0]
      .trim()
      .toLowerCase();
    const rawHost = String(req.headers.host || '').trim().toLowerCase();
    const originHost = parsed.host.toLowerCase();
    const originHostname = parsed.hostname.toLowerCase();

    return (
      (forwardedHost && (originHost === forwardedHost || originHostname === forwardedHost)) ||
      (rawHost && (originHost === rawHost || originHostname === rawHost))
    );
  } catch (_) {
    return false;
  }
}

function isAllowedOrigin(origin, req) {
  if (allowAllOrigins) {
    return true;
  }

  if (allowedOrigins.includes(origin)) {
    return true;
  }

  if (isLocalOrLanOrigin(origin)) {
    return true;
  }

  if (req && isSameRequestHost(origin, req)) {
    return true;
  }

  try {
    const parsed = new URL(origin);
    const alternateHost = parsed.hostname === 'localhost' ? '127.0.0.1' : parsed.hostname === '127.0.0.1' ? 'localhost' : null;

    if (!alternateHost) {
      return false;
    }

    parsed.hostname = alternateHost;
    return allowedOrigins.includes(parsed.toString().replace(/\/$/, ''));
  } catch (_) {
    return false;
  }
}

app.use(
  cors((req, callback) => {
    const origin = req.header('Origin');
    if (!origin || isAllowedOrigin(origin, req)) {
      callback(null, { origin: true });
      return;
    }

    callback(new Error('Origin tidak diizinkan oleh konfigurasi CORS'));
  }),
);
app.use(express.json());
app.use(
  '/uploads/profile-photos',
  express.static(path.join(__dirname, '..', 'uploads', 'profile-photos'), {
    index: false,
    redirect: false,
    setHeaders(res) {
      res.setHeader('X-Content-Type-Options', 'nosniff');
    },
  }),
);
const propertyUploadStaticOptions = {
  index: false,
  redirect: false,
  setHeaders(res) {
    res.setHeader('X-Content-Type-Options', 'nosniff');
  },
};
app.use(
  '/uploads/properties',
  express.static(path.join(__dirname, '..', 'uploads', 'properties'), propertyUploadStaticOptions),
);
const bundledPropertyAssetsPath = path.join(__dirname, '..', '..', 'assets', 'images');
if (fs.existsSync(bundledPropertyAssetsPath)) {
  app.use(
    '/uploads/properties',
    express.static(bundledPropertyAssetsPath, propertyUploadStaticOptions),
  );
}
app.use(
  '/uploads/payment-proofs',
  express.static(path.join(__dirname, '..', 'uploads', 'payment-proofs'), {
    index: false,
    redirect: false,
    setHeaders(res) {
      res.setHeader('X-Content-Type-Options', 'nosniff');
    },
  }),
);
app.use(
  '/uploads/consultations',
  express.static(path.join(__dirname, '..', 'uploads', 'consultations'), {
    index: false,
    redirect: false,
    setHeaders(res) {
      res.setHeader('X-Content-Type-Options', 'nosniff');
    },
  }),
);

app.get('/api/health', (req, res) => {
  res.json({ message: 'Backend berjalan' });
});

app.use('/api/auth', authRoutes);
app.use('/api/properties', propertyRoutes);
app.use('/api/surveys', surveyRoutes);
app.use('/api/purchases', purchaseRoutes);
app.use('/api/consultations', consultationRoutes);
app.use('/api/notifications', notificationRoutes);
app.use('/api/admin/properties', adminPropertyRoutes);
app.use('/api/admin/users', adminUserRoutes);
app.use('/api/admin/reports', reportRoutes);
app.use('/api/admin/invoices', invoiceRoutes);

const todoRoutes = require('./routes/todoRoutes');
app.use('/api/todos', todoRoutes);

const buyerRecordRoutes = require('./routes/buyerRecordRoutes');
app.use('/api/admin/buyer-records', buyerRecordRoutes);


app.use(errorHandler);

// ─── Serve Flutter Web build ───────────────────────────────────────────────
const webBuildPath = path.join(__dirname, '..', '..', 'build', 'web');
if (fs.existsSync(webBuildPath)) {
  app.use(express.static(webBuildPath));
  // SPA fallback — semua route non-API diarahkan ke index.html
  app.get('*', (req, res) => {
    if (!req.path.startsWith('/api') && !req.path.startsWith('/uploads')) {
      res.sendFile(path.join(webBuildPath, 'index.html'));
    }
  });
}

module.exports = app;
