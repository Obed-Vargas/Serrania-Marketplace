const mysql = require('mysql2/promise');
const env = require('./config/env');

const pool = mysql.createPool({
  host: env.db.host,
  port: env.db.port,
  user: env.db.user,
  password: env.db.password,
  database: env.db.database,
  allowPublicKeyRetrieval: env.db.allowPublicKeyRetrieval && ['localhost', '127.0.0.1', '::1'].includes(env.db.host),
  waitForConnections: true,
  connectionLimit: env.db.connectionLimit,
  queueLimit: 0,
  charset: 'utf8mb4',
  decimalNumbers: true,
  dateStrings: true,
  timezone: '-06:00',
  namedPlaceholders: false,
  multipleStatements: false
});

async function query(sql, params = []) {
  const [rows] = await pool.execute(sql, params);
  return rows;
}

async function one(sql, params = []) {
  const rows = await query(sql, params);
  return rows[0] || null;
}

async function transaction(work) {
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const result = await work(conn);
    await conn.commit();
    return result;
  } catch (error) {
    try { await conn.rollback(); } catch (_) { /* noop */ }
    throw error;
  } finally {
    conn.release();
  }
}

async function health() {
  const row = await one('SELECT 1 AS ok');
  return Boolean(row && row.ok);
}

module.exports = { pool, query, one, transaction, health };
