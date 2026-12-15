const { query, one, transaction } = require('../db');

async function getOrCreateCart(userId, conn = null) {
  const db = conn || { execute: (sql, params) => require('../db').pool.execute(sql, params) };
  const [rows] = await db.execute(
    "SELECT ID FROM tb_carts WHERE user_ID = ? AND cart_status = 'Activo' AND status = 1 ORDER BY ID DESC LIMIT 1",
    [Number(userId)]
  );
  if (rows[0]) return rows[0].ID;
  const [res] = await db.execute(
    "INSERT INTO tb_carts (user_ID, cart_status) VALUES (?, 'Activo')",
    [Number(userId)]
  );
  return res.insertId;
}

async function getCart(userId) {
  const cartId = await getOrCreateCart(userId);
  const cart = await one('SELECT * FROM tb_carts WHERE ID = ?', [cartId]);
  const items = await query(
    `SELECT ci.ID, ci.product_ID, ci.quantity, ci.unit_price,
            p.name, p.price, p.stock, p.publication_status, p.status + 0 AS active,
            ap.ID AS artisan_ID, ap.workshop_name, r.name AS region_name,
            (SELECT image_url FROM tb_product_images i WHERE i.product_ID = p.ID AND i.status = 1
             ORDER BY i.is_main DESC, i.sort_order ASC LIMIT 1) AS image_url
     FROM tbd_cart_items ci
     JOIN tb_products p ON p.ID = ci.product_ID
     JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID
     JOIN tbc_regions r ON r.ID = ap.region_ID
     WHERE ci.cart_ID = ? AND ci.status = 1
     ORDER BY ci.creation_date DESC, ci.ID DESC`,
    [cartId]
  );

  let subtotal = 0;
  let weight = 0;
  let count = 0;
  for (const item of items) {
    const available = Boolean(item.active) && item.publication_status === 'Publicado' && item.stock > 0;
    item.available = available;
    item.line_total = Number(item.unit_price) * Number(item.quantity);
    if (available) {
      subtotal += item.line_total;
      count += Number(item.quantity);
      weight += 0.5 * Number(item.quantity);
    }
  }
  return {
    cart, items, subtotal: Math.round(subtotal * 100) / 100,
    count, weight: Math.round(weight * 1000) / 1000,
    shipping: subtotal >= 1500 || subtotal === 0 ? 0 : Math.max(45, Math.round((45 + 8 * weight) * 100) / 100),
    total: Math.round((subtotal + (subtotal >= 1500 || subtotal === 0 ? 0 : Math.max(45, 45 + 8 * weight))) * 100) / 100
  };
}

async function countItems(userId) {
  const row = await one(
    `SELECT COALESCE(SUM(ci.quantity), 0) AS total
     FROM tb_carts c JOIN tbd_cart_items ci ON ci.cart_ID = c.ID AND ci.status = 1
     WHERE c.user_ID = ? AND c.cart_status = 'Activo' AND c.status = 1`,
    [Number(userId)]
  );
  return Number(row?.total || 0);
}

async function addItem(userId, productId, quantity = 1) {
  const qty = Math.max(1, Math.min(50, Number(quantity) || 1));
  return transaction(async (conn) => {
    const [products] = await conn.execute(
      `SELECT ID, stock, publication_status, status + 0 AS active FROM tb_products WHERE ID = ? FOR UPDATE`,
      [Number(productId)]
    );
    const product = products[0];
    if (!product || !product.active || product.publication_status !== 'Publicado') {
      return { ok: false, message: 'Este producto ya no está disponible.' };
    }
    if (product.stock < qty) return { ok: false, message: 'No hay suficiente inventario disponible.' };

    const cartId = await getOrCreateCart(userId, conn);
    const [existing] = await conn.execute(
      'SELECT ID, quantity FROM tbd_cart_items WHERE cart_ID = ? AND product_ID = ? AND status = 1',
      [cartId, Number(productId)]
    );
    const current = existing[0];
    const newQty = current ? Number(current.quantity) + qty : qty;
    if (newQty > product.stock) {
      return { ok: false, message: `Solo hay ${product.stock} piezas disponibles.` };
    }
    if (current) {
      await conn.execute('UPDATE tbd_cart_items SET quantity = ?, unit_price = (SELECT price FROM tb_products WHERE ID = ?) WHERE ID = ?',
        [newQty, Number(productId), current.ID]);
    } else {
      await conn.execute(
        'INSERT INTO tbd_cart_items (cart_ID, product_ID, quantity, unit_price) SELECT ?, ID, ?, price FROM tb_products WHERE ID = ?',
        [cartId, qty, Number(productId)]
      );
    }
    return { ok: true, cartId, quantity: newQty };
  });
}

async function updateItem(userId, itemId, quantity) {
  const qty = Number(quantity);
  return transaction(async (conn) => {
    const [rows] = await conn.execute(
      `SELECT ci.ID, ci.product_ID, ci.cart_ID, p.stock
       FROM tbd_cart_items ci
       JOIN tb_carts c ON c.ID = ci.cart_ID
       JOIN tb_products p ON p.ID = ci.product_ID
       WHERE ci.ID = ? AND c.user_ID = ? AND c.cart_status = 'Activo' AND ci.status = 1`,
      [Number(itemId), Number(userId)]
    );
    const item = rows[0];
    if (!item) return { ok: false, message: 'Artículo no encontrado en tu carrito.' };
    if (!Number.isFinite(qty) || qty <= 0) {
      await conn.execute('UPDATE tbd_cart_items SET status = 0 WHERE ID = ?', [item.ID]);
      return { ok: true, removed: true };
    }
    if (qty > 50) return { ok: false, message: 'Máximo 50 piezas por producto.' };
    if (qty > item.stock) return { ok: false, message: `Solo hay ${item.stock} piezas disponibles.` };
    await conn.execute('UPDATE tbd_cart_items SET quantity = ? WHERE ID = ?', [qty, item.ID]);
    return { ok: true };
  });
}

async function removeItem(userId, itemId) {
  const row = await one(
    `SELECT ci.ID FROM tbd_cart_items ci JOIN tb_carts c ON c.ID = ci.cart_ID
     WHERE ci.ID = ? AND c.user_ID = ? AND c.cart_status = 'Activo' AND ci.status = 1`,
    [Number(itemId), Number(userId)]
  );
  if (!row) return { ok: false, message: 'Artículo no encontrado.' };
  await query('UPDATE tbd_cart_items SET status = 0 WHERE ID = ?', [row.ID]);
  return { ok: true };
}

module.exports = { getOrCreateCart, getCart, countItems, addItem, updateItem, removeItem };
