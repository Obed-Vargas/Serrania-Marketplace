const path = require('path');
const fs = require('fs');
const crypto = require('crypto');
const dotenv = require('dotenv');

const appRoot = path.resolve(__dirname, '..', '..');
const envFile = path.join(appRoot, '.env');
if (fs.existsSync(envFile)) dotenv.config({ path: envFile });
dotenv.config({ path: path.resolve(appRoot, '..', '.env') });

function required(name, fallback) {
  const value = process.env[name] || fallback;
  if (!value) {
    console.error(`[config] Falta la variable ${name}. Revisa app/.env.example`);
    if (process.env.NODE_ENV === 'production') throw new Error(`Falta la variable obligatoria ${name}`);
  }
  return value;
}

const env = {
  appRoot,
  publicDir: path.join(appRoot, 'public'),
  uploadsDir: path.join(appRoot, 'public', 'uploads'),
  viewsDir: path.join(appRoot, 'views'),
  nodeEnv: process.env.NODE_ENV || 'development',
  isProd: process.env.NODE_ENV === 'production',
  port: Number(process.env.PORT || 3000),
  baseUrl: process.env.BASE_URL || 'http://localhost:3000',
  trustProxy: process.env.TRUST_PROXY === '1',
  db: {
    host: process.env.DB_HOST || '127.0.0.1',
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_NAME || 'db_serrania_marketplace',
    allowPublicKeyRetrieval: process.env.DB_ALLOW_PUBLIC_KEY_RETRIEVAL === '1',
    connectionLimit: Number(process.env.DB_POOL || 10)
  },
  sessionSecret: required('SESSION_SECRET', process.env.NODE_ENV === 'production' ? '' : crypto.randomBytes(48).toString('hex')),
  fieldKey: process.env.FIELD_ENCRYPTION_KEY || '',
  sessionMaxHours: Number(process.env.SESSION_MAX_HOURS || 8),
  platformName: 'Serranía Marketplace'
};

if (env.isProd && (!env.fieldKey || !env.baseUrl.startsWith('https://') || !env.trustProxy)) {
  throw new Error('Producción requiere FIELD_ENCRYPTION_KEY, BASE_URL HTTPS y TRUST_PROXY=1 detrás del proxy TLS.');
}

if (!fs.existsSync(env.uploadsDir)) {
  fs.mkdirSync(env.uploadsDir, { recursive: true });
}

module.exports = env;
