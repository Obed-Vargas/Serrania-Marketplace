const express = require('express');
const router = express.Router();
const { asyncHandler } = require('./../utils/http');
const { requireCustomer } = require('./../middleware/auth');
const { setFlash } = require('./../middleware/flash');
const { noStore } = require('./../middleware/security');
const { toInt, validateAddress, text } = require('./../utils/validators');
const orderService = require('./../services/orderService');
const catalog = require('./../services/catalogService');
const audit = require('./../services/auditService');
const { query, one } = require('./../db');

router.get('/mi-cuenta/pedidos', requireCustomer, noStore, asyncHandler(async (req, res) => {
  const orders = await orderService.listOrdersForUser(req.user.id);
  res.render('customer/orders', { title: 'Mis pedidos', orders });
}));

router.get('/mi-cuenta/direcciones', requireCustomer, noStore, asyncHandler(async (req, res) => {
  const [addresses, regions] = await Promise.all([
    orderService.listAddresses(req.user.id),
    catalog.listRegions()
  ]);
  res.render('customer/addresses', {
    title: 'Mis direcciones',
    addresses,
    regions: regions.filter((r) => r.region_type !== 'Centro de acopio'),
    errors: []
  });
}));

router.post('/mi-cuenta/direcciones', requireCustomer, noStore, asyncHandler(async (req, res) => {
  const regions = await catalog.listRegions();
  const { data, errors } = validateAddress(req.body, regions.map((r) => r.ID));
  if (errors.length) {
    const addresses = await orderService.listAddresses(req.user.id);
    return res.status(400).render('customer/addresses', {
      title: 'Mis direcciones',
      addresses,
      regions: regions.filter((r) => r.region_type !== 'Centro de acopio'),
      errors
    });
  }
  await orderService.addAddress(req.user.id, data);
  await audit.log(req, { action: 'direccion_crear', entity: 'tb_user_addresses', detail: 'Dirección guardada; datos omitidos del registro.' });
  setFlash(req, 'success', 'Dirección guardada.');
  res.redirect('/mi-cuenta/direcciones');
}));

router.post('/mi-cuenta/direcciones/:id/eliminar', requireCustomer, noStore, asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  const address = id ? await one('SELECT * FROM tb_user_addresses WHERE ID = ? AND user_ID = ?', [id, req.user.id]) : null;
  if (!address) {
    setFlash(req, 'error', 'Dirección no encontrada.');
    return res.redirect('/mi-cuenta/direcciones');
  }
  const used = await one('SELECT COUNT(*) AS total FROM tb_orders WHERE shipping_address_ID = ?', [id]);
  if (Number(used?.total || 0) > 0) {
    await query(`UPDATE tb_user_addresses SET status = 0, is_default = 0,
      street = 'ELIMINADO', ext_number = 'ELIMINADO', int_number = NULL,
      neighborhood = 'ELIMINADO', postal_code = '00000', reference_notes = NULL WHERE ID = ?`, [id]);
  } else {
    await query('DELETE FROM tb_user_addresses WHERE ID = ?', [id]);
  }
  await audit.log(req, { action: 'direccion_eliminar', entity: 'tb_user_addresses', entityId: id, detail: 'Datos de dirección eliminados o anonimizados.' });
  setFlash(req, 'success', 'Dirección eliminada.');
  res.redirect('/mi-cuenta/direcciones');
}));

router.post('/mi-cuenta/pedidos/:id/cancelar', requireCustomer, noStore, asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  const reason = text(req.body.reason, 300);
  const result = id ? await orderService.cancelOrder(id, req.user.id) : { ok: false, message: 'Pedido no válido.' };
  if (!result.ok) {
    setFlash(req, 'error', result.message);
    return res.redirect(`/pedido/${id}`);
  }
  await audit.log(req, {
    action: 'pedido_cancelar', entity: 'tb_orders', entityId: id,
    detail: reason ? `Motivo: ${reason}` : 'Cancelación solicitada por el cliente'
  });
  setFlash(req, 'success', 'Pedido cancelado. Si el pago estaba aprobado, se registró el reembolso en modo sandbox.');
  res.redirect(`/pedido/${id}`);
}));

module.exports = router;
