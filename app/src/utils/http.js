function asyncHandler(fn) {
  return function wrapped(req, res, next) {
    Promise.resolve(fn(req, res, next)).catch(next);
  };
}

function intParam(value, fallback = 1, min = 1, max = 100000) {
  const n = Number.parseInt(value, 10);
  if (Number.isNaN(n)) return fallback;
  return Math.min(max, Math.max(min, n));
}

function pageParams(query, perPage = 12) {
  const page = intParam(query.page, 1, 1, 10000);
  const size = intParam(query.per, perPage, 1, 48);
  return { page, size, offset: (page - 1) * size };
}

function safeNext(value, fallback = '/') {
  if (!value || typeof value !== 'string') return fallback;
  if (!value.startsWith('/') || value.startsWith('//') || value.includes('\\')) return fallback;
  return value;
}

function wantsJson(req) {
  return req.accepts(['html', 'json']) === 'json';
}

module.exports = { asyncHandler, intParam, pageParams, safeNext, wantsJson };
