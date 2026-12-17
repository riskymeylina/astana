const os = require('os');
const app = require('./app');
const pool = require('./config/db');
const { getDatabaseName } = require('./config/db');
const { getJwtSecret } = require('./config/security');

const PORT = Number(process.env.PORT || 3000);

function getLanAddresses() {
  const interfaces = os.networkInterfaces();
  const addresses = [];

  for (const [name, entries] of Object.entries(interfaces)) {
    if (!entries) continue;
    for (const entry of entries) {
      if (entry.family === 'IPv4' && !entry.internal) {
        addresses.push({ name, address: entry.address });
      }
    }
  }

  return addresses;
}

async function startServer() {
  try {
    getJwtSecret();
  } catch (err) {
    console.error(`[STARTUP ERROR] ${err.message}. Pastikan file backend/.env sudah diisi.`);
    process.exit(1);
  }

  try {
    await pool.query('SELECT 1');
    console.log(`[DB] Terhubung ke MySQL database: ${getDatabaseName()}`);
  } catch (err) {
    console.error(`[DB WARNING] Gagal terhubung ke MySQL (${getDatabaseName()}): ${err.message}`);
  }

  app.listen(PORT, '0.0.0.0', () => {
    console.log(`Server running on http://localhost:${PORT}`);
    console.log(`Emulator Android : http://10.0.2.2:${PORT}`);
    const lanList = getLanAddresses();
    for (const lan of lanList) {
      console.log(`Jaringan (${lan.name}) : http://${lan.address}:${PORT}`);
    }
  });
}

startServer();
