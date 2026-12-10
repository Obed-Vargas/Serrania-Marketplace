const express = require('express');
const router = express.Router();
const { asyncHandler, pageParams } = require('./../utils/http');
const { toInt, toDecimal, text, validateAddress } = require('./../utils/validators');
const { setFlash } = require('./../middleware/flash');
const { requireCustomer } = require('./../middleware/auth');
const catalog = require('./../services/catalogService');
const cartService = require('./../services/cartService');
const orderService = require('./../services/orderService');
const audit = require('./../services/auditService');
const db = require('./../db');
const env = require('./../config/env');

router.get('/', asyncHandler(async (req, res) => {
  const data = await catalog.homeData();
  res.render('public/home', {
    title: 'Artesanías auténticas de la Sierra Norte',
    ...data
  });
}));

router.get('/catalogo', asyncHandler(async (req, res) => {
  const { page, size, offset } = pageParams(req.query, 12);
  const filters = {
    q: text(req.query.q, 80),
    categoryId: toInt(req.query.categoria, null, 1, 999999),
    regionId: toInt(req.query.region, null, 1, 999999),
    minPrice: toDecimal(req.query.min, null, 0, 9999999),
    maxPrice: toDecimal(req.query.max, null, 0, 9999999),
    sort: ['recent', 'price_asc', 'price_desc', 'name', 'popular'].includes(req.query.sort) ? req.query.sort : 'recent',
    limit: size,
    offset
  };
  const [products, categories, regions] = await Promise.all([
    catalog.listProducts(filters),
    catalog.listCategories(),
    catalog.listRegions()
  ]);
  const pages = Math.max(1, Math.ceil(products.total / size));
  res.render('public/catalog', {
    title: filters.q ? `Resultados para "${filters.q}"` : 'Catálogo de artesanías',
    products: products.rows,
    total: products.total,
    categories,
    regions,
    filters,
    pagination: { page, size, pages, hasPrev: page > 1, hasNext: page < pages }
  });
}));

router.get('/producto/:id', asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 9999999);
  if (!id) return res.status(404).render('errors/404', { title: 'Producto no encontrado' });
  const product = await catalog.getProduct(id);
  if (!product || !product.status || product.publication_status === 'Borrador') {
    return res.status(404).render('errors/404', { title: 'Producto no encontrado' });
  }
  res.render('public/product', {
    title: product.name,
    description: product.description.slice(0, 160),
    product
  });
}));

router.get('/artesanos', asyncHandler(async (req, res) => {
  const artisans = await catalog.listArtisans();
  res.render('public/artisans', { title: 'Nuestros artesanos', artisans });
}));

router.get('/artesano/:id', asyncHandler(async (req, res, next) => {
  const id = toInt(req.params.id, null, 1, 9999999);
  if (!id) return next();
  const data = await catalog.getArtisan(id);
  if (!data) return res.status(404).render('errors/404', { title: 'Artesano no encontrado' });
  res.render('public/artisan', {
    title: data.artisan.workshop_name,
    description: data.artisan.biography?.slice(0, 160),
    artisan: data.artisan,
    products: data.products
  });
}));

router.get('/carrito', asyncHandler(async (req, res) => {
  if (!req.user || req.user.role !== 'Cliente') {
    return res.render('public/cart', { title: 'Tu carrito', cart: null, items: [], subtotal: 0, count: 0, shipping: 0, total: 0 });
  }
  const cart = await cartService.getCart(req.user.id);
  res.render('public/cart', { title: 'Tu carrito', ...cart });
}));

router.post('/carrito/agregar', requireCustomer, asyncHandler(async (req, res) => {
  const productId = toInt(req.body.productId, null, 1, 9999999);
  const quantity = toInt(req.body.quantity, 1, 1, 50);
  if (!productId) {
    setFlash(req, 'error', 'Producto no válido.');
    return res.redirect('/catalogo');
  }
  const result = await cartService.addItem(req.user.id, productId, quantity);
  if (!result.ok) {
    setFlash(req, 'error', result.message);
    return res.redirect(`/producto/${productId}`);
  }
  await audit.log(req, { action: 'carrito_agregar', entity: 'tbd_cart_items', entityId: productId, detail: `Cantidad ${quantity}` });
  setFlash(req, 'success', 'Pieza agregada a tu carrito.');
  res.redirect(req.body.redirect === 'carrito' ? '/carrito' : `/carrito`);
}));

router.post('/carrito/actualizar', requireCustomer, asyncHandler(async (req, res) => {
  const itemId = toInt(req.body.itemId, null, 1, 99999999);
  const quantity = toInt(req.body.quantity, 0, 0, 50);
  const result = itemId ? await cartService.updateItem(req.user.id, itemId, quantity) : { ok: false, message: 'Artículo no válido.' };
  if (!result.ok) setFlash(req, 'error', result.message);
  res.redirect('/carrito');
}));

router.post('/carrito/eliminar', requireCustomer, asyncHandler(async (req, res) => {
  const itemId = toInt(req.body.itemId, null, 1, 99999999);
  const result = itemId ? await cartService.removeItem(req.user.id, itemId) : { ok: false };
  if (!result.ok) setFlash(req, 'error', 'No fue posible eliminar el artículo.');
  else setFlash(req, 'success', 'Artículo eliminado del carrito.');
  res.redirect('/carrito');
}));

router.get('/checkout', requireCustomer, asyncHandler(async (req, res) => {
  const cart = await cartService.getCart(req.user.id);
  if (!cart.items.some((item) => item.available)) {
    setFlash(req, 'warning', 'Tu carrito está vacío.');
    return res.redirect('/carrito');
  }
  const [addresses, regions, methods] = await Promise.all([
    orderService.listAddresses(req.user.id),
    catalog.listRegions(),
    db.query('SELECT * FROM tbc_payment_methods_types WHERE status = 1 ORDER BY ID')
  ]);
  res.render('public/checkout', {
    title: 'Finalizar compra',
    ...cart,
    addresses,
    regions: regions.filter((r) => r.region_type !== 'Centro de acopio'),
    methods
  });
}));

router.post('/checkout/direccion', requireCustomer, asyncHandler(async (req, res) => {
  const regions = await catalog.listRegions();
  const { data, errors } = validateAddress(req.body, regions.map((r) => r.ID));
  if (errors.length) {
    setFlash(req, 'error', errors[0]);
    return res.redirect('/checkout');
  }
  await orderService.addAddress(req.user.id, data);
  await audit.log(req, { action: 'direccion_crear', entity: 'tb_user_addresses', detail: `${data.street} ${data.extNumber}, ${data.neighborhood}` });
  setFlash(req, 'success', 'Dirección guardada.');
  res.redirect('/checkout');
}));

router.post('/checkout', requireCustomer, asyncHandler(async (req, res) => {
  const addressId = toInt(req.body.addressId, null, 1, 99999999);
  const paymentMethodId = toInt(req.body.paymentMethodId, null, 1, 999999);
  const notes = text(req.body.notes, 500);
  if (!addressId || !paymentMethodId) {
    setFlash(req, 'error', 'Selecciona una dirección y un método de pago.');
    return res.redirect('/checkout');
  }
  const result = await orderService.checkout(req.user.id, { addressId, paymentMethodId, notes });
  if (!result.ok) {
    setFlash(req, 'error', result.message);
    return res.redirect('/checkout');
  }
  await audit.log(req, {
    action: 'compra_creada', entity: 'tb_orders', entityId: result.orderId,
    detail: `Total ${result.total} · pago ${result.paymentStatus} · ref ${result.reference}`
  });
  setFlash(req, 'success', '¡Tu pedido se registró correctamente!');
  res.redirect(`/pedido/${result.orderId}/confirmacion`);
}));

async function loadOrderFor(req, res, next) {
  const id = toInt(req.params.id, null, 1, 99999999);
  if (!id) return res.status(404).render('errors/404', { title: 'Pedido no encontrado' });
  const data = await orderService.getOrder(id);
  if (!data) return res.status(404).render('errors/404', { title: 'Pedido no encontrado' });
  const isOwner = req.user && data.order.buyer_ID === req.user.id;
  const isAdmin = req.user && req.user.role === 'Administrador';
  if (!isOwner && !isAdmin) {
    if (!req.user) {
      return res.redirect(`/login?next=${encodeURIComponent(req.originalUrl)}`);
    }
    return res.status(403).render('errors/403', { title: 'Pedido privado' });
  }
  req.orderData = data;
  next();
}

router.get('/pedido/:id/confirmacion', asyncHandler(async (req, res, next) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  if (!id) return res.status(404).render('errors/404', { title: 'Pedido no encontrado' });
  const data = await orderService.getOrder(id);
  if (!data) return res.status(404).render('errors/404', { title: 'Pedido no encontrado' });
  if (!req.user || (data.order.buyer_ID !== req.user.id && req.user.role !== 'Administrador')) {
    return res.redirect(`/login?next=${encodeURIComponent(`/pedido/${id}`)}`);
  }
  res.render('public/order-success', { title: 'Pedido confirmado', ...data });
}));

router.get('/pedido/:id', asyncHandler(loadOrderFor), asyncHandler(async (req, res) => {
  res.render('public/order-detail', { title: `Pedido #${req.orderData.order.ID}`, ...req.orderData });
}));

router.get('/seguimiento', asyncHandler(async (req, res) => {
  const tracking = text(req.query.guia, 60);
  const shipment = tracking ? await orderService.getOrderForTracking(tracking) : null;
  res.render('public/tracking', {
    title: 'Seguimiento de envío',
    tracking,
    shipment,
    notFound: Boolean(tracking && !shipment)
  });
}));

router.get('/autenticidad', (req, res) => {
  res.render('public/verify', { title: 'Verificar autenticidad' });
});

router.get('/como-funciona', (req, res) => {
  res.render('public/how-it-works', { title: 'Cómo funciona Serranía' });
});

router.get('/salud', asyncHandler(async (req, res) => {
  await db.health();
  res.json({ ok: true, service: 'serrania-marketplace', time: new Date().toISOString() });
}));

module.exports = router;
