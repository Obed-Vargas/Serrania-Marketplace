const express = require('express');
const router = express.Router();
const { asyncHandler, safeNext } = require('./../utils/http');
const { text, normalizeEmail, strongPassword, passwordIssues, validateRegistration } = require('./../utils/validators');
const { requireAuth, requireGuest } = require('./../middleware/auth');
const { setFlash } = require('./../middleware/flash');
const { authLimiter } = require('./../middleware/security');
const { noStore } = require('./../middleware/security');
const authService = require('./../services/authService');
const catalog = require('./../services/catalogService');
const cartService = require('./../services/cartService');
const audit = require('./../services/auditService');

function regenerate(req) {
  return new Promise((resolve, reject) => {
    const token = req.session.csrfToken;
    req.session.regenerate((error) => {
      if (error) return reject(error);
      req.session.csrfToken = token;
      resolve();
    });
  });
}

function homeFor(role) {
  if (role === 'Administrador') return '/admin';
  if (role === 'Artesano') return '/artesano/panel';
  return '/mi-cuenta';
}

router.get('/login', requireGuest, noStore, asyncHandler(async (req, res) => {
  res.render('auth/login', {
    title: 'Iniciar sesión',
    next: safeNext(req.query.next, ''),
    email: ''
  });
}));

router.post('/login', requireGuest, authLimiter, noStore, asyncHandler(async (req, res) => {
  const email = normalizeEmail(req.body.email);
  const password = String(req.body.password || '');
  const next = safeNext(req.body.next, '');

  if (!email || !password) {
    setFlash(req, 'error', 'Escribe tu correo y contraseña.');
    return res.status(400).render('auth/login', { title: 'Iniciar sesión', next, email });
  }

  const result = await authService.login(email, password, req);
  if (!result.ok) {
    setFlash(req, 'error', result.message);
    return res.status(401).render('auth/login', { title: 'Iniciar sesión', next, email });
  }

  await regenerate(req);
  req.session.user = result.user;
  req.session.loginAt = Date.now();
  if (result.user.role === 'Cliente') await cartService.getOrCreateCart(result.user.id);

  await audit.log(req, {
    action: 'login_exitoso', entity: 'tb_users', entityId: result.user.id,
    detail: `Rol ${result.user.role}`, email: result.user.email, userId: result.user.id
  });
  setFlash(req, 'success', `Bienvenido de nuevo, ${result.user.firstName || result.user.nick}.`);
  res.redirect(next || homeFor(result.user.role));
}));

router.get('/registro', requireGuest, noStore, asyncHandler(async (req, res) => {
  const regions = await catalog.listRegions();
  res.render('auth/register', {
    title: 'Crear cuenta',
    regions: regions.filter((r) => r.region_type !== 'Ciudad destino'),
    form: {},
    errors: []
  });
}));

router.post('/registro', requireGuest, authLimiter, noStore, asyncHandler(async (req, res) => {
  const role = req.body.role === 'Artesano' ? 'Artesano' : 'Cliente';
  const { data, errors } = validateRegistration(req.body, role);
  if (req.body.acceptTerms !== 'on') errors.push('Debes aceptar el aviso de privacidad y los términos.');
  const regions = await catalog.listRegions();

  if (errors.length) {
    return res.status(400).render('auth/register', {
      title: 'Crear cuenta',
      regions: regions.filter((r) => r.region_type !== 'Ciudad destino'),
      form: req.body,
      errors
    });
  }

  const result = await authService.register(data);
  if (!result.ok) {
    return res.status(409).render('auth/register', {
      title: 'Crear cuenta',
      regions: regions.filter((r) => r.region_type !== 'Ciudad destino'),
      form: req.body,
      errors: [result.message]
    });
  }

  const user = await authService.findById(result.userId);
  await regenerate(req);
  req.session.user = authService.publicUser(user);
  if (role === 'Cliente') await cartService.getOrCreateCart(result.userId);

  await audit.log(req, {
    action: 'registro', entity: 'tb_users', entityId: result.userId,
    detail: `Alta de ${role}`, email: data.email, userId: result.userId
  });
  setFlash(req, 'success', role === 'Artesano'
    ? 'Tu taller ya forma parte de Serranía. Publica tu primera pieza.'
    : 'Tu cuenta está lista. Explora el catálogo y compra directo a los artesanos.');
  res.redirect(role === 'Artesano' ? '/artesano/panel' : '/catalogo');
}));

router.post('/logout', requireAuth, asyncHandler(async (req, res) => {
  const user = req.session.user;
  await audit.log(req, { action: 'logout', entity: 'tb_users', entityId: user?.id, detail: 'Cierre de sesión', userId: user?.id, email: user?.email });
  req.session.destroy(() => {
    res.clearCookie('srn.sid');
    res.redirect('/');
  });
}));

router.get('/mi-cuenta', requireAuth, (req, res) => {
  if (req.user.role === 'Administrador') return res.redirect('/admin');
  if (req.user.role === 'Artesano') return res.redirect('/artesano/panel');
  res.redirect('/mi-cuenta/pedidos');
});

router.get('/mi-cuenta/perfil', requireAuth, noStore, asyncHandler(async (req, res) => {
  const user = await authService.findById(req.user.id);
  res.render('customer/profile', {
    title: 'Mi perfil',
    profile: user,
    errors: []
  });
}));

router.post('/mi-cuenta/perfil', requireAuth, noStore, asyncHandler(async (req, res) => {
  const firstName = text(req.body.firstName, 80);
  const lastName = text(req.body.lastName, 80);
  const errors = [];
  if (firstName.length < 2) errors.push('Escribe tu nombre.');
  if (lastName.length < 2) errors.push('Escribe tu apellido.');
  if (errors.length) {
    const user = await authService.findById(req.user.id);
    return res.status(400).render('customer/profile', { title: 'Mi perfil', profile: user, errors });
  }
  await authService.updateProfile(req.user.id, {
    firstName, lastName,
    secondLastName: text(req.body.secondLastName, 80),
    phone: text(req.body.phone, 20)
  }, req.body.prefersLargeText === 'on');
  await audit.log(req, { action: 'perfil_actualizar', entity: 'tb_people', entityId: req.user.id, detail: 'Datos personales actualizados' });
  setFlash(req, 'success', 'Tus datos se actualizaron.');
  res.redirect('/mi-cuenta/perfil');
}));

router.post('/mi-cuenta/password', requireAuth, noStore, asyncHandler(async (req, res) => {
  const current = String(req.body.currentPassword || '');
  const next = String(req.body.newPassword || '');
  const confirm = String(req.body.confirmPassword || '');
  if (!strongPassword(next)) {
    setFlash(req, 'error', `La nueva contraseña debe incluir ${passwordIssues(next).join(', ')}.`);
    return res.redirect('/mi-cuenta/perfil');
  }
  if (next !== confirm) {
    setFlash(req, 'error', 'Las contraseñas nuevas no coinciden.');
    return res.redirect('/mi-cuenta/perfil');
  }
  const result = await authService.changePassword(req.user.id, current, next);
  if (!result.ok) {
    setFlash(req, 'error', result.message);
    return res.redirect('/mi-cuenta/perfil');
  }
  await audit.log(req, { action: 'password_cambiar', entity: 'tb_users', entityId: req.user.id, detail: 'Contraseña actualizada con PBKDF2-SHA256' });
  setFlash(req, 'success', 'Tu contraseña se actualizó correctamente.');
  res.redirect('/mi-cuenta/perfil');
}));

module.exports = router;
