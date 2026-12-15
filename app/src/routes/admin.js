const express = require('express');
const router = express.Router();
const { asyncHandler, pageParams } = require('./../utils/http');
const { requireAdmin } = require('./../middleware/auth');
const { setFlash } = require('./../middleware/flash');
const { noStore } = require('./../middleware/security');
const { toInt, text, multiline } = require('./../utils/validators');
const report = require('./../services/reportService');
const logistics = require('./../services/logisticsService');
const orderService = require('./../services/orderService');
const audit = require('./../services/auditService');
const db = require('./../db');
const { query, one } = require('./../db');

router.use(requireAdmin, noStore);

router.get('/', asyncHandler(async (req, res) => {
  const [kpis, monthly, categories, artisans, orders, stock] = await Promise.all([
    report.adminKpis(),
    report.salesByMonth(),
    report.topCategories(),
    report.topArtisans(),
    report.recentOrders(),
    report.lowStock()
  ]);
  const maxRevenue = Math.max(1, ...monthly.map((m) => Number(m.revenue)));
  res.render('admin/dashboard', {
    title: 'Panel de administración',
    kpis, monthly, categories, artisans, orders, stock, maxRevenue
  });
}));

router.get('/usuarios', asyncHandler(async (req, res) => {
  const { page, size, offset } = pageParams(req.query, 20);
  const data = await report.listUsers({
    q: text(req.query.q, 80),
    role: req.query.rol || '',
    status: req.query.estado === '0' || req.query.estado === '1' ? req.query.estado : '',
    limit: size,
    offset
  });
  res.render('admin/users', {
    title: 'Usuarios',
    users: data.rows,
    total: data.total,
    filters: { q: req.query.q || '', role: req.query.rol || '', status: req.query.estado || '' },
    pagination: { page, pages: Math.max(1, Math.ceil(data.total / size)) }
  });
}));

router.post('/usuarios/:id/estado', asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  if (!id || id === req.user.id) {
    setFlash(req, 'error', 'No puedes deshabilitar tu propia cuenta.');
    return res.redirect('/admin/usuarios');
  }
  const user = await one('SELECT ID, email, status + 0 AS active FROM tb_users WHERE ID = ?', [id]);
  if (!user) {
    setFlash(req, 'error', 'Usuario no encontrado.');
    return res.redirect('/admin/usuarios');
  }
  const nextStatus = user.active ? 0 : 1;
  await query('UPDATE tb_users SET status = ? WHERE ID = ?', [nextStatus, id]);
  await audit.log(req, {
    action: 'usuario_estado', entity: 'tb_users', entityId: id,
    detail: `${user.email}: ${user.active ? 'activo' : 'inactivo'} → ${nextStatus ? 'activo' : 'inactivo'}`
  });
  setFlash(req, 'success', `Cuenta ${nextStatus ? 'habilitada' : 'deshabilitada'}.`);
  res.redirect('/admin/usuarios');
}));

router.post('/artesanos/:id/verificar', asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  const artisan = id ? await one('SELECT ID, workshop_name, verified + 0 AS verified FROM tb_artisan_profiles WHERE ID = ?', [id]) : null;
  if (!artisan) {
    setFlash(req, 'error', 'Artesano no encontrado.');
    return res.redirect('/admin/usuarios');
  }
  await query(
    'UPDATE tb_artisan_profiles SET verified = ?, verification_date = IF(?, NOW(), NULL) WHERE ID = ?',
    [artisan.verified ? 0 : 1, artisan.verified ? 0 : 1, id]
  );
  await audit.log(req, { action: 'artesano_verificar', entity: 'tb_artisan_profiles', entityId: id, detail: `${artisan.workshop_name}: verificación ${artisan.verified ? 'retirada' : 'otorgada'}` });
  setFlash(req, 'success', 'Verificación del taller actualizada.');
  res.redirect('/admin/usuarios');
}));

router.get('/productos', asyncHandler(async (req, res) => {
  const { page, size, offset } = pageParams(req.query, 20);
  const data = await report.adminProducts({
    q: text(req.query.q, 80),
    status: ['Publicado', 'Pausado', 'Borrador', 'Agotado'].includes(req.query.estado) ? req.query.estado : '',
    limit: size,
    offset
  });
  res.render('admin/products', {
    title: 'Moderación de productos',
    products: data.rows,
    total: data.total,
    filters: { q: req.query.q || '', status: req.query.estado || '' },
    pagination: { page, pages: Math.max(1, Math.ceil(data.total / size)) }
  });
}));

router.post('/productos/:id/estado', asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  const status = ['Publicado', 'Pausado'].includes(req.body.status) ? req.body.status : null;
  const product = id ? await one('SELECT name, stock FROM tb_products WHERE ID = ? AND status = 1', [id]) : null;
  if (!product || !status) {
    setFlash(req, 'error', 'Producto no encontrado.');
    return res.redirect('/admin/productos');
  }
  if (status === 'Publicado' && Number(product.stock) <= 0) {
    setFlash(req, 'error', 'No se puede publicar una pieza sin inventario.');
    return res.redirect('/admin/productos');
  }
  await query('UPDATE tb_products SET publication_status = ? WHERE ID = ?', [status, id]);
  await audit.log(req, { action: 'producto_moderar', entity: 'tb_products', entityId: id, detail: `${product.name} → ${status}` });
  setFlash(req, 'success', 'Estado del producto actualizado.');
  res.redirect('/admin/productos');
}));

router.get('/pedidos', asyncHandler(async (req, res) => {
  const { page, size, offset } = pageParams(req.query, 20);
  const data = await report.listAllOrders({
    q: text(req.query.q, 80),
    status: req.query.estado || '',
    limit: size,
    offset
  });
  res.render('admin/orders', {
    title: 'Pedidos',
    orders: data.rows,
    total: data.total,
    filters: { q: req.query.q || '', status: req.query.estado || '' },
    pagination: { page, pages: Math.max(1, Math.ceil(data.total / size)) }
  });
}));

router.post('/pedidos/:id/estado', asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  const status = req.body.status;
  const result = id ? await orderService.updateStatus(id, status) : { ok: false, message: 'Pedido no válido.' };
  if (!result.ok) {
    setFlash(req, 'error', result.message);
    return res.redirect(`/admin/pedidos`);
  }
  await audit.log(req, { action: 'pedido_estado', entity: 'tb_orders', entityId: id, detail: `Estado → ${status}` });
  setFlash(req, 'success', 'Estado del pedido actualizado.');
  res.redirect(`/admin/pedidos`);
}));

router.post('/pedidos/:id/pago', asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  const result = id ? await orderService.markPaymentPaid(id) : { ok: false };
  if (!result.ok) {
    setFlash(req, 'error', result.message || 'No fue posible confirmar el pago.');
    return res.redirect('/admin/pedidos');
  }
  await audit.log(req, { action: 'pago_confirmar', entity: 'tb_payments', entityId: id, detail: 'Pago confirmado manualmente' });
  setFlash(req, 'success', 'Pago confirmado y pedido marcado como Pagado.');
  res.redirect('/admin/pedidos');
}));

router.post('/pedidos/:id/cancelar', asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  const result = id ? await orderService.cancelOrder(id) : { ok: false };
  if (!result.ok) {
    setFlash(req, 'error', result.message || 'No fue posible cancelar.');
    return res.redirect('/admin/pedidos');
  }
  await audit.log(req, { action: 'pedido_cancelar_admin', entity: 'tb_orders', entityId: id, detail: 'Cancelación y reembolso sandbox' });
  setFlash(req, 'success', 'Pedido cancelado y reembolso registrado.');
  res.redirect('/admin/pedidos');
}));

router.get('/pagos', asyncHandler(async (req, res) => {
  const payments = await report.listPayments();
  res.render('admin/payments', { title: 'Pagos y transacciones', payments });
}));

router.get('/logistica', asyncHandler(async (req, res) => {
  const [groups, consolidations] = await Promise.all([
    logistics.pendingGroups(),
    logistics.listConsolidations()
  ]);
  res.render('admin/logistics', { title: 'Logística y consolidación', groups, consolidations });
}));

router.post('/logistica/consolidar', asyncHandler(async (req, res) => {
  const originId = toInt(req.body.originId, null, 1, 999999);
  const destinationId = toInt(req.body.destinationId, null, 1, 999999);
  const plannedDate = /^\d{4}-\d{2}-\d{2}$/.test(req.body.plannedDate || '') ? req.body.plannedDate : new Date().toISOString().slice(0, 10);
  if (!originId || !destinationId) {
    setFlash(req, 'error', 'Selecciona una ruta válida.');
    return res.redirect('/admin/logistica');
  }
  const result = await logistics.createConsolidation(originId, destinationId, plannedDate);
  if (!result.ok) {
    setFlash(req, 'error', result.message);
    return res.redirect('/admin/logistica');
  }
  await audit.log(req, {
    action: 'consolidacion_crear', entity: 'tb_shipment_consolidations', entityId: result.consolidationId,
    detail: `${result.shipments} guías · ${result.weight} kg · ahorro ${result.savings} · ${result.routeSummary}`
  });
  setFlash(req, 'success', `Consolidación #${result.consolidationId} creada: ${result.shipments} guías, ahorro estimado $${result.savings}.`);
  res.redirect('/admin/logistica');
}));

router.get('/logistica/:id', asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  const data = id ? await logistics.getConsolidation(id) : null;
  if (!data) return res.status(404).render('errors/404', { title: 'Consolidación no encontrada' });
  res.render('admin/logistics-detail', { title: `Consolidación #${id}`, ...data });
}));

router.post('/logistica/:id/estado', asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  const status = req.body.status;
  const result = id ? await logistics.updateConsolidationStatus(id, status) : { ok: false };
  if (!result.ok) {
    setFlash(req, 'error', result.message || 'Estado no válido.');
    return res.redirect('/admin/logistica');
  }
  await audit.log(req, { action: 'consolidacion_estado', entity: 'tb_shipment_consolidations', entityId: id, detail: `Estado → ${status}` });
  setFlash(req, 'success', 'Estado de la consolidación actualizado.');
  res.redirect(`/admin/logistica/${id}`);
}));

router.get('/bitacora', asyncHandler(async (req, res) => {
  const [appLogs, dbLogs, tables] = await Promise.all([
    audit.recentEvents(150),
    report.listLogs({ table: text(req.query.tabla, 80), operation: req.query.operacion || '', limit: 100 }),
    db.query('SELECT DISTINCT table_name FROM tb_logs ORDER BY table_name')
  ]);
  res.render('admin/logs', {
    title: 'Bitácora y monitoreo',
    appLogs,
    dbLogs,
    tables,
    filters: { table: req.query.tabla || '', operation: req.query.operacion || '' }
  });
}));

router.get('/seguridad', asyncHandler(async (req, res) => {
  const [attempts, summary, failedByIp] = await Promise.all([
    db.query(
      `SELECT * FROM tb_login_attempts ORDER BY ID DESC LIMIT 80`
    ),
    one(
      `SELECT COUNT(*) AS total, SUM(success = 0) AS failed, SUM(success = 1) AS success
       FROM tb_login_attempts WHERE attempted_at >= DATE_SUB(NOW(), INTERVAL 24 HOUR)`
    ),
    db.query(
      `SELECT ip_address, COUNT(*) AS failures, MAX(attempted_at) AS last_attempt
       FROM tb_login_attempts WHERE success = 0 AND attempted_at >= DATE_SUB(NOW(), INTERVAL 24 HOUR)
       GROUP BY ip_address ORDER BY failures DESC LIMIT 10`
    )
  ]);
  res.render('admin/security', { title: 'Seguridad y accesos', attempts, summary, failedByIp });
}));

router.get('/usabilidad', asyncHandler(async (req, res) => {
  const [{ summary, rows }, users] = await Promise.all([
    report.usabilityMetrics(),
    db.query(
      `SELECT u.ID, u.email, CONCAT(COALESCE(p.first_name,''), ' ', COALESCE(p.last_name,'')) AS name
       FROM tb_users u LEFT JOIN tb_people p ON p.user_ID = u.ID WHERE u.status = 1 ORDER BY u.ID`
    )
  ]);
  res.render('admin/usability', { title: 'Pruebas de usabilidad', summary, rows, users, errors: [] });
}));

router.post('/usabilidad', asyncHandler(async (req, res) => {
  const userId = toInt(req.body.userId, null, 1, 99999999);
  const sprint = toInt(req.body.sprint, null, 1, 5);
  const taskName = text(req.body.taskName, 150);
  const duration = toInt(req.body.durationSeconds, null, 0, 100000);
  const satisfaction = toInt(req.body.satisfactionScore, null, 1, 5);
  const feedback = multiline(req.body.feedback, 1000);
  const errors = [];
  if (!userId) errors.push('Selecciona al participante.');
  if (!sprint) errors.push('El sprint debe estar entre 1 y 5.');
  if (taskName.length < 5) errors.push('Describe la tarea evaluada.');
  if (duration === null) errors.push('Escribe la duración en segundos.');
  if (!satisfaction) errors.push('La satisfacción debe estar entre 1 y 5.');

  if (errors.length) {
    const [{ summary, rows }, users] = await Promise.all([
      report.usabilityMetrics(),
      db.query(`SELECT u.ID, u.email, CONCAT(COALESCE(p.first_name,''), ' ', COALESCE(p.last_name,'')) AS name
                FROM tb_users u LEFT JOIN tb_people p ON p.user_ID = u.ID WHERE u.status = 1 ORDER BY u.ID`)
    ]);
    return res.status(400).render('admin/usability', { title: 'Pruebas de usabilidad', summary, rows, users, errors });
  }

  await query(
    `INSERT INTO tb_usability_tests (user_ID, sprint, task_name, completed, duration_seconds, help_needed, satisfaction_score, feedback)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    [userId, sprint, taskName, req.body.completed === 'on' ? 1 : 0, duration, req.body.helpNeeded === 'on' ? 1 : 0, satisfaction, feedback || null]
  );
  await audit.log(req, { action: 'usabilidad_registrar', entity: 'tb_usability_tests', detail: `${taskName} · sprint ${sprint}` });
  setFlash(req, 'success', 'Resultado de usabilidad registrado.');
  res.redirect('/admin/usabilidad');
}));

router.get('/liquidaciones', asyncHandler(async (req, res) => {
  const payouts = await report.listPayouts();
  res.render('admin/payouts', { title: 'Liquidaciones a artesanos', payouts });
}));

router.post('/liquidaciones/:id/estado', asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  const status = ['Pendiente', 'Procesado', 'Pagado', 'Rechazado'].includes(req.body.status) ? req.body.status : null;
  if (!id || !status) {
    setFlash(req, 'error', 'Datos no válidos.');
    return res.redirect('/admin/liquidaciones');
  }
  await query(
    'UPDATE tb_artisan_payouts SET payout_status = ?, paid_at = IF(?, NOW(), paid_at) WHERE ID = ?',
    [status, status === 'Pagado' ? 1 : 0, id]
  );
  await audit.log(req, { action: 'liquidacion_estado', entity: 'tb_artisan_payouts', entityId: id, detail: `Estado → ${status}` });
  setFlash(req, 'success', 'Liquidación actualizada.');
  res.redirect('/admin/liquidaciones');
}));

router.get('/reportes', asyncHandler(async (req, res) => {
  const [kpis, monthly, categories, artisans, topProducts] = await Promise.all([
    report.adminKpis(),
    report.salesByMonth(),
    report.topCategories(10),
    report.topArtisans(12),
    db.query(
      `SELECT p.name, p.sku, SUM(oi.quantity) AS units, ROUND(SUM(oi.quantity * oi.unit_price), 2) AS revenue
       FROM tbd_order_items oi JOIN tb_products p ON p.ID = oi.product_ID
       JOIN tb_orders o ON o.ID = oi.order_ID AND o.order_status <> 'Cancelado'
       WHERE oi.status = 1 GROUP BY p.ID, p.name, p.sku ORDER BY revenue DESC LIMIT 12`
    )
  ]);
  res.render('admin/reports', { title: 'Reportes y comisiones', kpis, monthly, categories, artisans, topProducts });
}));

function csvEscape(value) {
  const textValue = String(value ?? '');
  return /[",\n;]/.test(textValue) ? `"${textValue.replace(/"/g, '""')}"` : textValue;
}

router.get('/reportes/ventas.csv', asyncHandler(async (req, res) => {
  const rows = await db.query(
    `SELECT o.ID, o.creation_date, o.order_status, o.subtotal, o.shipping_total, o.commission_total, o.total,
            u.email AS comprador, CONCAT(COALESCE(p.first_name,''), ' ', COALESCE(p.last_name,'')) AS nombre
     FROM tb_orders o JOIN tb_users u ON u.ID = o.buyer_ID LEFT JOIN tb_people p ON p.user_ID = u.ID
     ORDER BY o.ID DESC`
  );
  const header = ['Pedido', 'Fecha', 'Estado', 'Subtotal', 'Envio', 'Comision', 'Total', 'Correo', 'Comprador'];
  const csv = [header, ...rows.map((r) => [r.ID, r.creation_date, r.order_status, r.subtotal, r.shipping_total, r.commission_total, r.total, r.comprador, r.nombre])]
    .map((line) => line.map(csvEscape).join(',')).join('\r\n');
  res.setHeader('Content-Type', 'text/csv; charset=utf-8');
  res.setHeader('Content-Disposition', 'attachment; filename="serrania-ventas.csv"');
  res.send(`\uFEFF${csv}`);
}));

router.get('/reportes/comisiones.csv', asyncHandler(async (req, res) => {
  const rows = await report.topArtisans(100);
  const header = ['Taller', 'Region', 'Pedidos', 'Venta bruta', 'Comision', 'Neto artesano'];
  const csv = [header, ...rows.map((r) => [r.workshop_name, r.region_name, r.orders, r.gross, r.commission, r.net])]
    .map((line) => line.map(csvEscape).join(',')).join('\r\n');
  res.setHeader('Content-Type', 'text/csv; charset=utf-8');
  res.setHeader('Content-Disposition', 'attachment; filename="serrania-comisiones.csv"');
  res.send(`\uFEFF${csv}`);
}));

module.exports = router;
