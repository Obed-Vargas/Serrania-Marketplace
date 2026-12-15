const authService = require('../services/authService');
const cartService = require('../services/cartService');

async function attachUser(req, res, next) {
  try {
    if (req.session?.user?.id) {
      const user = await authService.findById(req.session.user.id);
      if (!user || !user.active) {
        req.session.destroy(() => {});
        req.user = null;
        res.locals.user = null;
        return next();
      }
      req.user = authService.publicUser(user);
      req.session.user = req.user;
      res.locals.user = req.session.user;
    } else {
      req.user = null;
      res.locals.user = null;
    }
    if (req.session?.user?.role === 'Cliente') {
      res.locals.cartCount = await cartService.countItems(req.session.user.id);
    } else {
      res.locals.cartCount = 0;
    }
    next();
  } catch (error) {
    next(error);
  }
}

function requireAuth(req, res, next) {
  if (!req.user) {
    req.session.flash = { type: 'warning', message: 'Inicia sesión para continuar.' };
    return res.redirect(`/login?next=${encodeURIComponent(req.originalUrl)}`);
  }
  next();
}

function requireGuest(req, res, next) {
  if (req.user) return res.redirect('/mi-cuenta');
  next();
}

function requireRole(...roles) {
  return function roleGuard(req, res, next) {
    if (!req.user) {
      req.session.flash = { type: 'warning', message: 'Inicia sesión para continuar.' };
      return res.redirect(`/login?next=${encodeURIComponent(req.originalUrl)}`);
    }
    if (!roles.includes(req.user.role)) {
      res.status(403);
      return res.render('errors/403', { title: 'Acceso restringido' });
    }
    next();
  };
}

const requireAdmin = requireRole('Administrador');
const requireArtisan = requireRole('Artesano');
const requireCustomer = requireRole('Cliente');

function requireArtisanProfile(req, res, next) {
  if (!req.user?.artisanId) {
    req.session.flash = { type: 'warning', message: 'Tu perfil de artesano aún no está completo.' };
    return res.redirect('/mi-cuenta');
  }
  next();
}

module.exports = {
  attachUser, requireAuth, requireGuest, requireRole, requireAdmin, requireArtisan,
  requireCustomer, requireArtisanProfile
};
