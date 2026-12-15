const crypto = require('crypto');

function ensureToken(req) {
  if (!req.session.csrfToken) {
    req.session.csrfToken = crypto.randomBytes(24).toString('hex');
  }
  return req.session.csrfToken;
}

function csrf(req, res, next) {
  const token = ensureToken(req);
  res.locals.csrfToken = token;

  if (['GET', 'HEAD', 'OPTIONS'].includes(req.method)) return next();

  const provided = req.body?._csrf || req.headers['x-csrf-token'] || '';
  const expected = req.session.csrfToken || '';
  const ok = provided.length === expected.length &&
    crypto.timingSafeEqual(Buffer.from(String(provided)), Buffer.from(String(expected)));

  if (!ok) {
    res.status(403);
    return res.render('errors/403', {
      title: 'Solicitud no válida',
      message: 'La sesión del formulario expiró o la solicitud no es válida. Recarga la página e inténtalo de nuevo.'
    });
  }
  next();
}

module.exports = csrf;
