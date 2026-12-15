const moneyFormatter = new Intl.NumberFormat('es-MX', {
  style: 'currency',
  currency: 'MXN',
  minimumFractionDigits: 2
});

const numberFormatter = new Intl.NumberFormat('es-MX');

function money(value) {
  const n = Number(value || 0);
  return moneyFormatter.format(Number.isFinite(n) ? n : 0);
}

function number(value) {
  return numberFormatter.format(Number(value || 0));
}

function date(value, fallback = '—') {
  if (!value) return fallback;
  const d = value instanceof Date ? value : new Date(String(value).replace(' ', 'T'));
  if (Number.isNaN(d.getTime())) return fallback;
  return new Intl.DateTimeFormat('es-MX', { day: '2-digit', month: 'short', year: 'numeric' }).format(d);
}

function datetime(value, fallback = '—') {
  if (!value) return fallback;
  const d = value instanceof Date ? value : new Date(String(value).replace(' ', 'T'));
  if (Number.isNaN(d.getTime())) return fallback;
  return new Intl.DateTimeFormat('es-MX', {
    day: '2-digit', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit'
  }).format(d);
}

function timeAgo(value) {
  if (!value) return '';
  const d = value instanceof Date ? value : new Date(String(value).replace(' ', 'T'));
  if (Number.isNaN(d.getTime())) return '';
  const seconds = Math.floor((Date.now() - d.getTime()) / 1000);
  if (seconds < 60) return 'hace un momento';
  if (seconds < 3600) return `hace ${Math.floor(seconds / 60)} min`;
  if (seconds < 86400) return `hace ${Math.floor(seconds / 3600)} h`;
  if (seconds < 2592000) return `hace ${Math.floor(seconds / 86400)} días`;
  return date(value);
}

function truncate(value, length = 120) {
  const text = String(value || '');
  return text.length > length ? `${text.slice(0, length - 1).trim()}…` : text;
}

function statusClass(status) {
  const map = {
    'Publicado': 'ok', 'Pagado': 'ok', 'Entregado': 'ok', 'Entregada': 'ok', 'Completada': 'ok',
    'Aceptado': 'ok', 'Procesado': 'info', 'Autorizado': 'info', 'En preparación': 'info',
    'Preparando': 'info', 'Enviado': 'info', 'En tránsito': 'info', 'Recolectada': 'info',
    'Pendiente': 'warn', 'Pendiente de pago': 'warn', 'Propuesta': 'warn', 'Borrador': 'warn',
    'Pausado': 'warn', 'Generada': 'warn', 'Abandonado': 'warn',
    'Cancelado': 'bad', 'Cancelada': 'bad', 'Fallido': 'bad', 'Fallida': 'bad', 'Rechazado': 'bad',
    'Devuelto': 'bad', 'Incidencia': 'bad', 'Reembolsado': 'muted', 'Agotado': 'bad'
  };
  return map[status] || 'muted';
}

function initials(first, last) {
  return `${String(first || '').charAt(0)}${String(last || '').charAt(0)}`.toUpperCase() || 'SR';
}

module.exports = { money, number, date, datetime, timeAgo, truncate, statusClass, initials };
