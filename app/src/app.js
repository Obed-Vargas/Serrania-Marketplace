const path = require('path');
const express = require('express');
const session = require('express-session');
const MySQLStore = require('express-mysql-session')(session);
const compression = require('compression');
const env = require('./config/env');
const { flash } = require('./middleware/flash');
const csrf = require('./middleware/csrf');
const { attachUser } = require('./middleware/auth');
const { securityHeaders, generalLimiter } = require('./middleware/security');
const format = require('./utils/format');

const app = express();

if (env.trustProxy) app.set('trust proxy', 1);
app.disable('x-powered-by');
app.set('query parser', 'simple');
app.set('view engine', 'ejs');
app.set('views', env.viewsDir);

app.use(securityHeaders);
app.use((req, res, next) => {
  if (env.isProd && !req.secure) return res.redirect(308, `https://${req.get('host')}${req.originalUrl}`);
  next();
});
app.use(compression());
app.use(generalLimiter);

app.use('/static', express.static(env.publicDir, {
  maxAge: env.isProd ? '7d' : 0,
  etag: true,
  fallthrough: true
}));
app.use(express.static(env.publicDir, { maxAge: env.isProd ? '7d' : 0, etag: true }));

app.use(express.urlencoded({ extended: false, limit: '200kb', parameterLimit: 60 }));
app.use(express.json({ limit: '100kb' }));

const sessionStore = new MySQLStore({
  host: env.db.host,
  port: env.db.port,
  user: env.db.user,
  password: env.db.password,
  database: env.db.database,
  allowPublicKeyRetrieval: env.db.allowPublicKeyRetrieval && ['localhost', '127.0.0.1', '::1'].includes(env.db.host),
  createDatabaseTable: false,
  schema: { tableName: 'sessions', columnNames: { session_id: 'session_id', expires: 'expires', data: 'data' } },
  clearExpired: true,
  checkExpirationInterval: 15 * 60 * 1000,
  expiration: env.sessionMaxHours * 60 * 60 * 1000
});

app.use(session({
  name: 'srn.sid',
  secret: env.sessionSecret,
  store: sessionStore,
  resave: false,
  saveUninitialized: false,
  rolling: true,
  proxy: env.trustProxy,
  cookie: {
    httpOnly: true,
    sameSite: 'lax',
    secure: env.isProd,
    maxAge: env.sessionMaxHours * 60 * 60 * 1000
  }
}));

app.use(flash);
app.use(csrf);
app.use(attachUser);

app.use((req, res, next) => {
  res.locals.appName = env.platformName;
  res.locals.currentPath = req.path;
  res.locals.query = req.query || {};
  res.locals.format = format;
  res.locals.baseUrl = env.baseUrl;
  res.locals.isProd = env.isProd;
  res.locals.pageTitle = '';
  res.locals.description = 'Marketplace de artesanías auténticas de la Sierra Norte de Puebla. Compra directo a los artesanos.';
  res.locals.pageUrl = (page) => {
    const params = new URLSearchParams();
    for (const [key, value] of Object.entries(req.query || {})) {
      if (value !== undefined && value !== null && value !== '') params.set(key, value);
    }
    params.set('page', String(page));
    return `${req.path}?${params.toString()}`;
  };
  next();
});

app.use('/', require('./routes/public'));
app.use('/', require('./routes/auth'));
app.use('/', require('./routes/authenticity'));
app.use('/', require('./routes/customer'));
app.use('/artesano', require('./routes/artisan'));
app.use('/admin', require('./routes/admin'));

app.use((req, res) => {
  res.status(404).render('errors/404', { title: 'Página no encontrada' });
});

app.use((err, req, res, next) => {
  console.error('[error]', err.stack || err);
  if (res.headersSent) return next(err);
  const status = err.status || 500;
  res.status(status).render('errors/500', {
    title: 'Algo salió mal',
    message: env.isProd ? 'Ocurrió un error inesperado. Intenta de nuevo.' : (err.message || 'Error interno')
  });
});

module.exports = app;
