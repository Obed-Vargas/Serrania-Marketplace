const crypto = require('crypto');
const env = require('../config/env');

const ITERATIONS = 210000;
const KEY_LEN = 32;
const DIGEST = 'sha256';

function toHex(buffer) {
  return Buffer.from(buffer).toString('hex');
}

function hashPassword(password) {
  const salt = crypto.randomBytes(16);
  const derived = crypto.pbkdf2Sync(String(password), salt, ITERATIONS, KEY_LEN, DIGEST);
  return `pbkdf2$${ITERATIONS}$${toHex(salt)}$${toHex(derived)}`;
}

function safeEqual(a, b) {
  const bufA = Buffer.from(String(a));
  const bufB = Buffer.from(String(b));
  if (bufA.length !== bufB.length) return false;
  return crypto.timingSafeEqual(bufA, bufB);
}

function verifyPassword(password, stored) {
  if (!stored) return { ok: false, needsRehash: false };
  const value = String(stored);

  if (value.startsWith('pbkdf2$')) {
    const [, iterations, saltHex, hashHex] = value.split('$');
    const derived = crypto.pbkdf2Sync(String(password), Buffer.from(saltHex, 'hex'), Number(iterations), KEY_LEN, DIGEST);
    return {
      ok: safeEqual(toHex(derived), hashHex),
      needsRehash: Number(iterations) < ITERATIONS
    };
  }

  // Compatibilidad con los hashes SHA-256 heredados del script SQL.
  if (/^[a-f0-9]{64}$/i.test(value)) {
    const digest = crypto.createHash('sha256').update(String(password)).digest('hex');
    return { ok: safeEqual(digest, value), needsRehash: true };
  }

  return { ok: false, needsRehash: false };
}

function fieldKey() {
  const raw = env.fieldKey;
  if (!raw) {
    return crypto.createHash('sha256').update(env.sessionSecret).digest();
  }
  if (/^[a-f0-9]{64}$/i.test(raw)) return Buffer.from(raw, 'hex');
  const decoded = Buffer.from(raw, 'base64');
  if (decoded.length === 32) return decoded;
  return crypto.createHash('sha256').update(raw).digest();
}

function encryptField(plain) {
  if (plain === null || plain === undefined || plain === '') return null;
  const iv = crypto.randomBytes(12);
  const cipher = crypto.createCipheriv('aes-256-gcm', fieldKey(), iv);
  const encrypted = Buffer.concat([cipher.update(String(plain), 'utf8'), cipher.final()]);
  const tag = cipher.getAuthTag();
  return `enc:v1:${iv.toString('base64url')}:${tag.toString('base64url')}:${encrypted.toString('base64url')}`;
}

function decryptField(value) {
  if (!value) return null;
  if (!String(value).startsWith('enc:v1:')) return String(value);
  const parts = String(value).split(':');
  if (parts.length !== 5) return null;
  try {
    const iv = Buffer.from(parts[2], 'base64url');
    const tag = Buffer.from(parts[3], 'base64url');
    const data = Buffer.from(parts[4], 'base64url');
    const decipher = crypto.createDecipheriv('aes-256-gcm', fieldKey(), iv);
    decipher.setAuthTag(tag);
    return Buffer.concat([decipher.update(data), decipher.final()]).toString('utf8');
  } catch (_) {
    return null;
  }
}

function maskEmail(email) {
  if (!email || !email.includes('@')) return '***';
  const [user, domain] = email.split('@');
  const visible = user.slice(0, 2);
  return `${visible}${'*'.repeat(Math.max(2, user.length - 2))}@${domain}`;
}

function maskTail(value) {
  if (!value) return 'No registrada';
  const text = String(value);
  return text.length <= 4 ? '••••' : `•••• ${text.slice(-4)}`;
}

module.exports = {
  hashPassword,
  verifyPassword,
  encryptField,
  decryptField,
  maskEmail,
  maskTail,
  fieldKey
};
