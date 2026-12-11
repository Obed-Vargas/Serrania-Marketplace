const { query, one, transaction } = require('../db');
const { hashPassword, verifyPassword, encryptField } = require('./cryptoService');
const audit = require('./auditService');

const userSelect = `
  SELECT u.ID, u.email, u.nick, u.password, u.role_ID, u.status + 0 AS active, u.last_login,
         r.name AS role, p.first_name, p.last_name, p.second_last_name, p.phone,
         p.prefers_large_text + 0 AS prefers_large_text, ap.ID AS artisan_ID,
         ap.workshop_name, ap.region_ID AS artisan_region_ID, ap.verified + 0 AS verified
  FROM tb_users u
  JOIN tbc_roles r ON r.ID = u.role_ID
  LEFT JOIN tb_people p ON p.user_ID = u.ID
  LEFT JOIN tb_artisan_profiles ap ON ap.user_ID = u.ID AND ap.status = 1
  WHERE u.ID = ?`;

async function findById(id) {
  return one(userSelect, [Number(id)]);
}

async function findByEmail(email) {
  return one(`${userSelect.replace('WHERE u.ID = ?', 'WHERE u.email = ?')}`, [String(email).toLowerCase()]);
}

function publicUser(user) {
  if (!user) return null;
  return {
    id: user.ID,
    email: user.email,
    nick: user.nick,
    role: user.role,
    roleId: user.role_ID,
    firstName: user.first_name,
    lastName: user.last_name,
    secondLastName: user.second_last_name,
    phone: user.phone,
    largeText: Boolean(user.prefers_large_text),
    artisanId: user.artisan_ID,
    workshopName: user.workshop_name,
    verified: Boolean(user.verified)
  };
}

async function login(email, password, req) {
  const normalized = String(email || '').trim().toLowerCase();
  const ip = audit.clientIp(req);
  const lock = await audit.loginLock(normalized, ip);
  if (lock.locked) {
    await audit.log(req, {
      action: 'login_bloqueado', entity: 'tb_users', result: 'Fallo',
      detail: `Bloqueo temporal por ${lock.failures} intentos fallidos`, email: normalized
    });
    return { ok: false, code: 'LOCKED', message: `Demasiados intentos. Intenta de nuevo después de las ${lock.unlockAt.toLocaleTimeString('es-MX', { hour: '2-digit', minute: '2-digit' })}.` };
  }

  const user = await findByEmail(normalized);
  const check = user ? verifyPassword(password, user.password) : { ok: false, needsRehash: false };
  await audit.recordLogin(normalized, ip, check.ok);

  if (!user || !check.ok) {
    await audit.log(req, {
      action: 'login_fallido', entity: 'tb_users', result: 'Fallo',
      detail: 'Credenciales inválidas', email: normalized
    });
    return { ok: false, code: 'INVALID', message: 'Correo o contraseña incorrectos.' };
  }
  if (!user.active) {
    await audit.log(req, {
      action: 'login_inactivo', entity: 'tb_users', entityId: user.ID, result: 'Fallo',
      detail: 'Cuenta deshabilitada', email: normalized
    });
    return { ok: false, code: 'DISABLED', message: 'Tu cuenta está deshabilitada. Contacta a la plataforma.' };
  }

  if (check.needsRehash) {
    await query('UPDATE tb_users SET password = ? WHERE ID = ?', [hashPassword(password), user.ID]);
  }
  await query('UPDATE tb_users SET last_login = NOW() WHERE ID = ?', [user.ID]);

  return { ok: true, user: publicUser(user) };
}

async function register(data) {
  const role = await one('SELECT ID FROM tbc_roles WHERE name = ? AND status = 1', [data.role]);
  if (!role) throw new Error('Rol no disponible');

  const exists = await one('SELECT ID FROM tb_users WHERE email = ? OR nick = ?', [data.email, data.nick]);
  if (exists) {
    const field = await one('SELECT email, nick FROM tb_users WHERE email = ? OR nick = ?', [data.email, data.nick]);
    return { ok: false, message: field?.email === data.email ? 'Ese correo ya está registrado.' : 'Ese apodo ya está en uso.' };
  }

  const result = await transaction(async (conn) => {
    const [userRes] = await conn.execute(
      'INSERT INTO tb_users (email, nick, password, role_ID) VALUES (?, ?, ?, ?)',
      [data.email, data.nick, hashPassword(data.password), role.ID]
    );
    const userId = userRes.insertId;

    await conn.execute(
      `INSERT INTO tb_people (user_ID, first_name, last_name, second_last_name, phone)
       VALUES (?, ?, ?, ?, ?)`,
      [userId, data.firstName, data.lastName, data.secondLastName || null, data.phone || null]
    );

    let artisanId = null;
    if (data.role === 'Artesano') {
      const [apRes] = await conn.execute(
        `INSERT INTO tb_artisan_profiles
           (user_ID, region_ID, workshop_name, biography, cultural_story, commission_percent, payout_method, payout_account)
         VALUES (?, ?, ?, ?, ?, 8.00, ?, ?)`,
        [userId, data.regionId, data.workshopName, data.biography, data.culturalStory || null,
          data.payoutMethod, data.payoutAccount ? encryptField(data.payoutAccount) : null]
      );
      artisanId = apRes.insertId;
      await conn.execute(
        `INSERT INTO tb_user_addresses (user_ID, region_ID, address_type, street, ext_number, neighborhood, postal_code)
         VALUES (?, ?, 'Taller/Recolección', 'Por definir', 'S/N', 'Centro', '00000')`,
        [userId, data.regionId]
      );
    } else {
      await conn.execute(
        'INSERT INTO tb_carts (user_ID, cart_status) VALUES (?, ?)',
        [userId, 'Activo']
      );
    }
    return { userId, artisanId };
  });

  return { ok: true, ...result };
}

async function updateProfile(userId, body, largeText) {
  await query(
    `UPDATE tb_people SET first_name = ?, last_name = ?, second_last_name = ?, phone = ?, prefers_large_text = ?
     WHERE user_ID = ?`,
    [body.firstName, body.lastName, body.secondLastName || null, body.phone || null, largeText ? 1 : 0, userId]
  );
}

async function changePassword(userId, currentPassword, newPassword) {
  const user = await one('SELECT password FROM tb_users WHERE ID = ?', [userId]);
  if (!user) return { ok: false, message: 'Usuario no encontrado.' };
  if (!verifyPassword(currentPassword, user.password).ok) {
    return { ok: false, message: 'La contraseña actual no es correcta.' };
  }
  await query('UPDATE tb_users SET password = ? WHERE ID = ?', [hashPassword(newPassword), userId]);
  return { ok: true };
}

module.exports = { findById, findByEmail, publicUser, login, register, updateProfile, changePassword };
