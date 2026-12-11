const express = require('express');
const router = express.Router();
const path = require('path');
const crypto = require('crypto');
const fs = require('fs');
const multer = require('multer');
const { asyncHandler } = require('./../utils/http');
const { requireArtisan, requireArtisanProfile } = require('./../middleware/auth');
const { setFlash } = require('./../middleware/flash');
const { noStore } = require('./../middleware/security');
const { toInt, text, multiline, validateProduct } = require('./../utils/validators');
const { encryptField, decryptField, maskTail } = require('./../services/cryptoService');
const catalog = require('./../services/catalogService');
const report = require('./../services/reportService');
const audit = require('./../services/auditService');
const env = require('./../config/env');
const { query, one, transaction } = require('./../db');

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, env.uploadsDir),
  filename: (req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase();
    cb(null, `${Date.now()}-${crypto.randomBytes(8).toString('hex')}${ext}`);
  }
});

const upload = multer({
  storage,
  limits: { fileSize: 4 * 1024 * 1024, files: 1 },
  fileFilter: (req, file, cb) => {
    const allowed = ['image/jpeg', 'image/png', 'image/webp'];
    const ext = path.extname(file.originalname).toLowerCase();
    if (!allowed.includes(file.mimetype) || !['.jpg', '.jpeg', '.png', '.webp'].includes(ext)) {
      return cb(new Error('Formato de imagen no permitido. Usa JPG, PNG o WebP.'));
    }
    cb(null, true);
  }
});

router.use(requireArtisan, requireArtisanProfile, noStore);

router.get('/panel', asyncHandler(async (req, res) => {
  const [kpis, products, items, payouts] = await Promise.all([
    report.artisanKpis(req.user.artisanId),
    report.artisanProducts(req.user.artisanId),
    report.artisanItems(req.user.artisanId, 8),
    query(
      `SELECT * FROM tb_artisan_payouts WHERE artisan_ID = ? AND status = 1 ORDER BY period_end DESC LIMIT 5`,
      [req.user.artisanId]
    )
  ]);
  res.render('artisan/dashboard', {
    title: 'Panel del taller',
    kpis,
    products: products.slice(0, 5),
    items,
    payouts
  });
}));

router.get('/productos', asyncHandler(async (req, res) => {
  const products = await report.artisanProducts(req.user.artisanId);
  res.render('artisan/products', { title: 'Mis productos', products });
}));

async function formData() {
  const [categories, techniques] = await Promise.all([
    catalog.listCategories(),
    catalog.listTechniques()
  ]);
  return { categories, techniques };
}

router.get('/productos/nuevo', asyncHandler(async (req, res) => {
  const { categories, techniques } = await formData();
  res.render('artisan/product-form', {
    title: 'Nueva pieza',
    mode: 'create',
    product: null,
    images: [],
    categories,
    techniques,
    selectedCategories: [],
    errors: []
  });
}));

async function saveProduct(req, res, isEdit) {
  const { categories, techniques } = await formData();
  const productId = isEdit ? toInt(req.params.id, null, 1, 99999999) : null;
  let existing = null;
  let existingImages = [];
  if (isEdit) {
    existing = await one('SELECT * FROM tb_products WHERE ID = ? AND artisan_ID = ? AND status = 1', [productId, req.user.artisanId]);
    if (!existing) {
      setFlash(req, 'error', 'Producto no encontrado.');
      return res.redirect('/artesano/productos');
    }
    existingImages = await query('SELECT * FROM tb_product_images WHERE product_ID = ? AND status = 1 ORDER BY is_main DESC', [productId]);
  }

  const { data, errors } = validateProduct(req.body);
  if (!data.techniqueId) errors.push('Selecciona la técnica artesanal de la pieza.');
  if (req.file) data.imageUrl = `/uploads/${req.file.filename}`;
  else if (isEdit) data.imageUrl = existingImages[0]?.image_url || data.imageUrl;

  if (errors.length) {
    return res.status(400).render('artisan/product-form', {
      title: isEdit ? 'Editar pieza' : 'Nueva pieza',
      mode: isEdit ? 'edit' : 'create',
      product: isEdit ? { ...existing, ...req.body } : req.body,
      images: existingImages,
      categories,
      techniques,
      selectedCategories: data.categoryIds,
      errors
    });
  }

  const savedId = await transaction(async (conn) => {
    let id = productId;
    if (!isEdit) {
      const sku = `SRN-${String(data.categoryIds[0]).padStart(2, '0')}-${Date.now().toString(36).toUpperCase()}`;
      const [result] = await conn.execute(
        `INSERT INTO tb_products (artisan_ID, sku, name, description, price, stock, weight_kg, dimensions_cm, materials, publication_status)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [req.user.artisanId, sku, data.name, data.description, data.price, data.stock, data.weight,
          data.dimensions || null, data.materials || null, data.status]
      );
      id = result.insertId;
    } else {
      await conn.execute(
        `UPDATE tb_products SET name = ?, description = ?, price = ?, stock = ?, weight_kg = ?, dimensions_cm = ?,
          materials = ?, publication_status = ? WHERE ID = ? AND artisan_ID = ?`,
        [data.name, data.description, data.price, data.stock, data.weight, data.dimensions || null,
          data.materials || null, data.status, id, req.user.artisanId]
      );
      await conn.execute('UPDATE tbd_products_categories SET status = 0 WHERE product_ID = ?', [id]);
    }

    for (const categoryId of data.categoryIds) {
      await conn.execute(
        `INSERT INTO tbd_products_categories (product_ID, category_ID) VALUES (?, ?)
         ON DUPLICATE KEY UPDATE status = 1`,
        [id, categoryId]
      );
    }

    if (data.imageUrl) {
      if (isEdit) {
        const currentMain = existingImages.find((img) => img.is_main);
        if (!currentMain || currentMain.image_url !== data.imageUrl) {
          await conn.execute('UPDATE tb_product_images SET is_main = 0 WHERE product_ID = ?', [id]);
          await conn.execute(
            `INSERT INTO tb_product_images (product_ID, image_url, alt_text, is_main, sort_order)
             VALUES (?, ?, ?, 1, 0)`,
            [id, data.imageUrl, data.name.slice(0, 200)]
          );
        }
      } else {
        await conn.execute(
          `INSERT INTO tb_product_images (product_ID, image_url, alt_text, is_main, sort_order)
           VALUES (?, ?, ?, 1, 0)`,
          [id, data.imageUrl, data.name.slice(0, 200)]
        );
      }
    } else if (!isEdit) {
      await conn.execute(
        `INSERT INTO tb_product_images (product_ID, image_url, alt_text, is_main, sort_order)
         VALUES (?, '/img/products/placeholder.svg', ?, 1, 0)`,
        [id, data.name.slice(0, 200)]
      );
    }

    if (data.status === 'Publicado') {
      const cert = await one('SELECT ID FROM tb_authenticity_certificates WHERE product_ID = ?', [id]);
      if (!cert) {
        const qr = `SRN-QR-${String(id).padStart(4, '0')}-${crypto.randomBytes(4).toString('hex').toUpperCase()}`;
        const artisan = await one(
          `SELECT ap.cultural_story, ap.biography, CONCAT(COALESCE(p.first_name,''), ' ', COALESCE(p.last_name,'')) AS name,
                  r.name AS region
           FROM tb_artisan_profiles ap JOIN tbc_regions r ON r.ID = ap.region_ID
           LEFT JOIN tb_people p ON p.user_ID = ap.user_ID WHERE ap.ID = ?`,
          [req.user.artisanId]
        );
        const story = artisan?.cultural_story || artisan?.biography || `Pieza elaborada por ${artisan?.name} en ${artisan?.region}.`;
        await conn.execute(
          `INSERT INTO tb_authenticity_certificates
            (product_ID, technique_ID, qr_code, qr_url, creator_story, collective_property_notice)
           VALUES (?, ?, ?, ?, ?, 'Técnica y diseños pertenecientes a la comunidad de origen.')`,
          [id, data.techniqueId, qr, `/autenticidad/${qr}`, story.slice(0, 4000)]
        );
      }
    }
    return id;
  });

  await audit.log(req, {
    action: isEdit ? 'producto_editar' : 'producto_crear',
    entity: 'tb_products', entityId: savedId,
    detail: `${data.name} · ${data.status} · stock ${data.stock} · ${data.price} MXN`
  });
  setFlash(req, 'success', isEdit ? 'Pieza actualizada.' : 'Pieza publicada en tu taller.');
  res.redirect('/artesano/productos');
}

router.post('/productos/nuevo', upload.single('image'), asyncHandler(async (req, res) => {
  await saveProduct(req, res, false);
}));

router.get('/productos/:id/editar', asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  const product = id ? await one('SELECT * FROM tb_products WHERE ID = ? AND artisan_ID = ? AND status = 1', [id, req.user.artisanId]) : null;
  if (!product) {
    setFlash(req, 'error', 'Producto no encontrado.');
    return res.redirect('/artesano/productos');
  }
  const [images, cats, { categories, techniques }] = await Promise.all([
    query('SELECT * FROM tb_product_images WHERE product_ID = ? AND status = 1 ORDER BY is_main DESC', [id]),
    query('SELECT category_ID FROM tbd_products_categories WHERE product_ID = ? AND status = 1', [id]),
    formData()
  ]);
  res.render('artisan/product-form', {
    title: 'Editar pieza',
    mode: 'edit',
    product,
    images,
    categories,
    techniques,
    selectedCategories: cats.map((c) => c.category_ID),
    errors: []
  });
}));

router.post('/productos/:id/editar', upload.single('image'), asyncHandler(async (req, res) => {
  await saveProduct(req, res, true);
}));

router.post('/productos/:id/estado', asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  const status = ['Publicado', 'Pausado', 'Borrador'].includes(req.body.status) ? req.body.status : null;
  const product = id ? await one('SELECT * FROM tb_products WHERE ID = ? AND artisan_ID = ? AND status = 1', [id, req.user.artisanId]) : null;
  if (!product || !status) {
    setFlash(req, 'error', 'No fue posible actualizar la pieza.');
    return res.redirect('/artesano/productos');
  }
  if (status === 'Publicado' && product.stock <= 0) {
    setFlash(req, 'error', 'Agrega inventario antes de publicar la pieza.');
    return res.redirect('/artesano/productos');
  }
  await query('UPDATE tb_products SET publication_status = ? WHERE ID = ?', [status, id]);
  await audit.log(req, { action: 'producto_estado', entity: 'tb_products', entityId: id, detail: `${product.name} → ${status}` });
  setFlash(req, 'success', `Estado actualizado a ${status}.`);
  res.redirect('/artesano/productos');
}));

router.post('/productos/:id/eliminar', asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  const product = id ? await one('SELECT * FROM tb_products WHERE ID = ? AND artisan_ID = ? AND status = 1', [id, req.user.artisanId]) : null;
  if (!product) {
    setFlash(req, 'error', 'Producto no encontrado.');
    return res.redirect('/artesano/productos');
  }
  await transaction(async (conn) => {
    await conn.execute('UPDATE tb_products SET status = 0, publication_status = \'Pausado\' WHERE ID = ?', [id]);
    await conn.execute('UPDATE tb_product_images SET status = 0 WHERE product_ID = ?', [id]);
    await conn.execute('UPDATE tb_authenticity_certificates SET status = 0 WHERE product_ID = ?', [id]);
    await conn.execute('UPDATE tbd_products_categories SET status = 0 WHERE product_ID = ?', [id]);
  });
  await audit.log(req, { action: 'producto_eliminar', entity: 'tb_products', entityId: id, detail: `Baja lógica: ${product.name}` });
  setFlash(req, 'success', 'Pieza dada de baja. Se conserva el historial de pedidos.');
  res.redirect('/artesano/productos');
}));

router.get('/pedidos', asyncHandler(async (req, res) => {
  const items = await report.artisanItems(req.user.artisanId, 100);
  res.render('artisan/orders', { title: 'Pedidos del taller', items });
}));

router.post('/pedidos/item/:id', asyncHandler(async (req, res) => {
  const id = toInt(req.params.id, null, 1, 99999999);
  const status = req.body.status;
  const allowed = ['Aceptado', 'Preparando', 'Enviado'];
  const item = id ? await one(
    'SELECT * FROM tbd_order_items WHERE ID = ? AND artisan_ID = ? AND status = 1',
    [id, req.user.artisanId]
  ) : null;
  if (!item || !allowed.includes(status)) {
    setFlash(req, 'error', 'No fue posible actualizar el pedido.');
    return res.redirect('/artesano/pedidos');
  }
  await query('UPDATE tbd_order_items SET item_status = ? WHERE ID = ?', [status, id]);
  if (status === 'Enviado') {
    const remaining = await one(
      `SELECT COUNT(*) AS total FROM tbd_order_items
       WHERE order_ID = ? AND status = 1 AND item_status NOT IN ('Enviado','Entregado','Cancelado')`,
      [item.order_ID]
    );
    if (Number(remaining?.total || 0) === 0) {
      await query("UPDATE tb_orders SET order_status = 'Enviado' WHERE ID = ?", [item.order_ID]);
    }
  }
  await audit.log(req, {
    action: 'pedido_item_estado', entity: 'tbd_order_items', entityId: id,
    detail: `Pedido ${item.order_ID}: ${item.item_status} → ${status}`
  });
  setFlash(req, 'success', 'Estado del artículo actualizado.');
  res.redirect('/artesano/pedidos');
}));

router.get('/liquidaciones', asyncHandler(async (req, res) => {
  const [payouts, summary] = await Promise.all([
    query(
      `SELECT * FROM tb_artisan_payouts WHERE artisan_ID = ? AND status = 1 ORDER BY period_end DESC`,
      [req.user.artisanId]
    ),
    one(
      `SELECT COALESCE(SUM(gross_amount), 0) AS gross, COALESCE(SUM(commission_amount), 0) AS commission,
              COALESCE(SUM(net_amount), 0) AS net
       FROM tb_artisan_payouts WHERE artisan_ID = ? AND status = 1 AND payout_status = 'Pagado'`,
      [req.user.artisanId]
    )
  ]);
  res.render('artisan/payouts', { title: 'Liquidaciones', payouts, summary });
}));

router.get('/perfil', asyncHandler(async (req, res) => {
  const profile = await one(
    `SELECT ap.*, r.name AS region_name FROM tb_artisan_profiles ap
     JOIN tbc_regions r ON r.ID = ap.region_ID
     WHERE ap.ID = ? AND ap.user_ID = ?`,
    [req.user.artisanId, req.user.id]
  );
  const regions = await catalog.listRegions();
  res.render('artisan/profile', {
    title: 'Perfil del taller',
    profile: { ...profile, payout_account_masked: maskTail(decryptField(profile.payout_account)) },
    regions: regions.filter((r) => r.region_type !== 'Ciudad destino'),
    errors: []
  });
}));

router.post('/perfil', asyncHandler(async (req, res) => {
  const workshopName = text(req.body.workshopName, 150);
  const biography = multiline(req.body.biography, 2000);
  const culturalStory = multiline(req.body.culturalStory, 4000);
  const regionId = toInt(req.body.regionId, null, 1, 999999);
  const payoutMethod = ['Transferencia SPEI', 'Retiro en efectivo', 'OXXO'].includes(req.body.payoutMethod) ? req.body.payoutMethod : 'Transferencia SPEI';
  const payoutAccount = text(req.body.payoutAccount, 30);
  const errors = [];
  if (workshopName.length < 3) errors.push('Escribe el nombre del taller.');
  if (biography.length < 20) errors.push('La biografía debe tener al menos 20 caracteres.');
  if (!regionId) errors.push('Selecciona una región.');
  if (errors.length) {
    const profile = await one('SELECT * FROM tb_artisan_profiles WHERE ID = ?', [req.user.artisanId]);
    const regions = await catalog.listRegions();
    return res.status(400).render('artisan/profile', {
      title: 'Perfil del taller',
      profile: { ...profile, ...req.body, payout_account_masked: maskTail(decryptField(profile.payout_account)) },
      regions: regions.filter((r) => r.region_type !== 'Ciudad destino'),
      errors
    });
  }
  await query(
    `UPDATE tb_artisan_profiles SET workshop_name = ?, biography = ?, cultural_story = ?, region_ID = ?,
       payout_method = ?, payout_account = CASE WHEN ? = 1 THEN NULL ELSE COALESCE(?, payout_account) END WHERE ID = ? AND user_ID = ?`,
    [workshopName, biography, culturalStory || null, regionId, payoutMethod,
      req.body.clearPayoutAccount === '1' ? 1 : 0,
      payoutAccount ? encryptField(payoutAccount) : null, req.user.artisanId, req.user.id]
  );
  await audit.log(req, { action: 'artesano_perfil', entity: 'tb_artisan_profiles', entityId: req.user.artisanId, detail: 'Perfil y datos de cobro actualizados (cuenta cifrada AES-256-GCM)' });
  setFlash(req, 'success', 'Perfil actualizado. Tu cuenta de cobro se guardó cifrada.');
  res.redirect('/artesano/perfil');
}));

module.exports = router;
