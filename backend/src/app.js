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
const { apiRateLimiter } = require('./middleware/rateLimitMiddleware');
const { getAllowedCorsOrigins } = require('./config/security');

const app = express();
app.disable('x-powered-by');
app.set('trust proxy', 1);

const isProduction = String(process.env.NODE_ENV || 'development').trim().toLowerCase() === 'production';
const allowLocalCors = !isProduction || String(process.env.ALLOW_LOCAL_CORS || '').trim().toLowerCase() === 'true';
const allowedOrigins = getAllowedCorsOrigins();
const allowAllOrigins = !isProduction && allowedOrigins.includes('*');
const localHosts = new Set(['localhost', '127.0.0.1', '::1']);

app.use((req, res, next) => {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('X-Frame-Options', 'DENY');
  res.setHeader('Referrer-Policy', 'strict-origin-when-cross-origin');
  res.setHeader('X-XSS-Protection', '0');
  res.setHeader('Permissions-Policy', 'geolocation=(), microphone=(), camera=()');
  if (isProduction || req.secure || req.headers['x-forwarded-proto'] === 'https') {
    res.setHeader('Strict-Transport-Security', 'max-age=31536000; includeSubDomains');
  }
  next();
});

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
  const normalizedOrigin = String(origin || '').trim().replace(/\/+$/, '');
  if (!normalizedOrigin) {
    return false;
  }

  if (allowAllOrigins) {
    return true;
  }

  if (allowedOrigins.includes(normalizedOrigin)) {
    return true;
  }

  if (allowLocalCors && isLocalOrLanOrigin(normalizedOrigin)) {
    return true;
  }

  if (req && isSameRequestHost(normalizedOrigin, req)) {
    return true;
  }

  if (allowLocalCors) {
    try {
      const parsed = new URL(normalizedOrigin);
      const alternateHost = parsed.hostname === 'localhost' ? '127.0.0.1' : parsed.hostname === '127.0.0.1' ? 'localhost' : null;

      if (!alternateHost) {
        return false;
      }

      parsed.hostname = alternateHost;
      return allowedOrigins.includes(parsed.toString().replace(/\/+$/, ''));
    } catch (_) {
      return false;
    }
  }

  return false;
}

app.use(
  cors((req, callback) => {
    const origin = req.header('Origin');
    if (!origin || isAllowedOrigin(origin, req)) {
      callback(null, {
        origin: origin || true,
        methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
        allowedHeaders: ['Content-Type', 'Authorization', 'bypass-tunnel-reminder'],
        credentials: false,
        maxAge: 86400,
      });
      return;
    }

    const corsError = new Error('Origin tidak diizinkan oleh konfigurasi CORS');
    corsError.statusCode = 403;
    callback(corsError);
  }),
);
app.use(express.json({ limit: '2mb' }));
app.use(express.urlencoded({ extended: false, limit: '2mb' }));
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
const bundledPropertyAssetsCandidates = [
  path.join(__dirname, '..', 'assets', 'images'),
  path.join(__dirname, '..', '..', 'assets', 'images'),
];
for (const candidatePath of bundledPropertyAssetsCandidates) {
  if (fs.existsSync(candidatePath)) {
    app.use(
      '/uploads/properties',
      express.static(candidatePath, propertyUploadStaticOptions),
    );
  }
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
app.use('/api', apiRateLimiter);

app.get('/api/health', (req, res) => {
  res.json({ message: 'Backend berjalan', status: 'ok' });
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


app.use('/api', (req, res) => {
  res.status(404).json({ message: 'Endpoint API tidak ditemukan' });
});

app.use('/uploads', (req, res) => {
  res.status(404).json({ message: 'File tidak ditemukan' });
});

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
