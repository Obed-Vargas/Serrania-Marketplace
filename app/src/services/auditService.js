const { query, one } = require('../db');

function clientIp(req) {
  const forwarded = req.headers['x-forwarded-for'];
  const raw = forwarded ? String(forwarded).split(',')[0].trim() : (req.ip || req.socket?.remoteAddress || '');
  return raw.replace('::ffff:', '').slice(0, 45);
}

function userAgent(req) {
  return String(req.headers['user-agent'] || '').slice(0, 255);
}

async function log(req, { action, entity = null, entityId = null, result = 'Exito', detail = null, email = null, userId = null }) {
  try {
    const id = userId || req.session?.user?.id || null;
    await query(
      `INSERT INTO tb_access_logs (user_ID, email, action, entity, entity_ID, result, ip_address, user_agent, detail)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [id, email ? String(email).slice(0, 100) : (req.session?.user?.email || null), String(action).slice(0, 60),
        entity ? String(entity).slice(0, 60) : null, entityId ? String(entityId).slice(0, 40) : null,
        result, clientIp(req), userAgent(req), detail ? String(detail).slice(0, 500) : null]
    );
  } catch (error) {
    console.error('[audit] No fue posible registrar el evento:', error.message);
  }
}

async function recordLogin(email, ip, success) {
  try {
    await query(
      'INSERT INTO tb_login_attempts (email, ip_address, success) VALUES (?, ?, ?)',
      [String(email).toLowerCase().slice(0, 100), String(ip).slice(0, 45), success ? 1 : 0]
    );
  } catch (error) {
    console.error('[audit] login attempt:', error.message);
  }
}

async function loginLock(email, ip, minutes = 15, maxAttempts = 5) {
  const normalized = String(email).toLowerCase().slice(0, 100);
  const windowStart = new Date(Date.now() - minutes * 60 * 1000);
  const row = await one(
    `SELECT COUNT(*) AS failures, MAX(attempted_at) AS last_failure
     FROM tb_login_attempts
     WHERE success = 0 AND attempted_at >= ? AND (email = ? OR ip_address = ?)`,
    [windowStart, normalized, String(ip).slice(0, 45)]
  );
  if (!row || Number(row.failures) < maxAttempts) {
    return { locked: false, failures: Number(row?.failures || 0) };
  }
  const success = await one(
    `SELECT COUNT(*) AS total FROM tb_login_attempts
     WHERE success = 1 AND attempted_at >= ? AND email = ? AND attempted_at > ?`,
    [windowStart, normalized, row.last_failure]
  );
  if (Number(success?.total || 0) > 0) {
    return { locked: false, failures: Number(row.failures) };
  }
  const last = new Date(String(row.last_failure).replace(' ', 'T'));
  const unlock = new Date(last.getTime() + minutes * 60 * 1000);
  return { locked: true, failures: Number(row.failures), unlockAt: unlock };
}

async function recentEvents(limit = 100) {
  return query(
    `SELECT l.*, CONCAT(COALESCE(p.first_name, ''), ' ', COALESCE(p.last_name, '')) AS persona
     FROM tb_access_logs l
     LEFT JOIN tb_people p ON p.user_ID = l.user_ID
     ORDER BY l.ID DESC LIMIT ?`,
    [Number(limit)]
  );
}

module.exports = { log, recordLogin, loginLock, recentEvents, clientIp };
