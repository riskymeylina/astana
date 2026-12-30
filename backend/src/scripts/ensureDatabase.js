require('dotenv').config();
const { getDatabaseName } = require('../config/db');
const { createMigrationConnection } = require('../utils/migration');

async function ensureDatabase() {
  const databaseName = getDatabaseName();

  // First try connecting directly to the target database so least-privilege
  // app users (without global CREATE privilege) succeed when the DB exists.
  try {
    const existingConn = await createMigrationConnection({ includeDatabase: true });
    try {
      await existingConn.query('SELECT 1');
      console.log(`Database ready: ${databaseName}`);
      return;
    } finally {
      await existingConn.end();
    }
  } catch (checkError) {
    if (checkError && checkError.code !== 'ER_BAD_DB_ERROR') {
      throw checkError;
    }
  }

  const connection = await createMigrationConnection({ includeDatabase: false });

  try {
    await connection.query(`CREATE DATABASE IF NOT EXISTS \`${databaseName}\``);
    console.log(`Database ready: ${databaseName}`);
  } finally {
    await connection.end();
  }
}

ensureDatabase().catch((error) => {
  console.error('Failed to ensure database:', error.message);
  process.exit(1);
});
