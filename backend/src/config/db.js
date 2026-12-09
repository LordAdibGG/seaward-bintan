const mysql = require('mysql2/promise');
const env = require('./env');

const pool = mysql.createPool({
  host: env.DB_HOST,
  port: env.DB_PORT,
  user: env.DB_USER,
  password: env.DB_PASSWORD,
  database: env.DB_NAME,
  waitForConnections: true,
  connectionLimit: env.DB_POOL_LIMIT,
  queueLimit: 0,
  timezone: '+07:00',
  supportBigNumbers: true,
  bigNumberStrings: false,
  decimalNumbers: false,
  namedPlaceholders: false,
});

/**
 * Menjalankan callback di dalam transaksi MySQL yang aman (START TRANSACTION -> COMMIT / ROLLBACK).
 * Mendukung row-level locking (SELECT ... FOR UPDATE) untuk mencegah race condition & double-spend.
 */
async function withTransaction(work) {
  const connection = await pool.getConnection();
  try {
    await connection.beginTransaction();
    const result = await work(connection);
    await connection.commit();
    return result;
  } catch (error) {
    await connection.rollback();
    throw error;
  } finally {
    connection.release();
  }
}

async function testDbConnection() {
  const connection = await pool.getConnection();
  try {
    await connection.ping();
    return true;
  } finally {
    connection.release();
  }
}

module.exports = {
  pool,
  withTransaction,
  testDbConnection,
};
