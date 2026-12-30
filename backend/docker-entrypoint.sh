#!/bin/sh
# =====================================================
# Docker Entrypoint — Wait for MySQL, migrate, start API
# =====================================================
set -e

echo "[entrypoint] Menunggu MySQL siap..."
node src/scripts/waitForMysql.js

echo "[entrypoint] MySQL siap. Menjalankan migration..."
npm run migrate

if [ "${AUTO_SEED:-false}" = "true" ]; then
  echo "[entrypoint] AUTO_SEED=true, menjalankan seeder..."
  npm run seed
else
  echo "[entrypoint] AUTO_SEED=false, melewati seeder (base SQL sudah dimuat)."
fi

echo "[entrypoint] Memulai server Astana API..."
exec node src/server.js
