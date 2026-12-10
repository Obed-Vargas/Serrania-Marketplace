const crypto = require('crypto');
const { query, one, transaction } = require('../db');
const { getOrCreateCart } = require('./cartService');

const HUB_ADDRESS_ID = 12;

function reference(prefix) {
  return `${prefix}_${Date.now().toString(36)}_${crypto.randomBytes(4).toString('hex')}`;
}

async function listAddresses(userId) {
  return query(
    `SELECT a.*, r.name AS region_name, r.state
     FROM tb_user_addresses a JOIN tbc_regions r ON r.ID = a.region_ID
     WHERE a.user_ID = ? AND a.status = 1
     ORDER BY a.is_default DESC, a.ID DESC`,
    [Number(userId)]
  );
}

async function addAddress(userId, data) {
  return transaction(async (conn) => {
    if (data.isDefault) {
      await conn.execute('UPDATE tb_user_addresses SET is_default = 0 WHERE user_ID = ?', [Number(userId)]);
    }
    const [res] = await conn.execute(
      `INSERT INTO tb_user_addresses
        (user_ID, region_ID, address_type, street, ext_number, int_number, neighborhood, postal_code, reference_notes, is_default)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [Number(userId), data.regionId, data.addressType, data.street, data.extNumber, data.intNumber || null,
        data.neighborhood, data.postalCode, data.referenceNotes || null, data.isDefault ? 1 : 0]
    );
    return res.insertId;
  });
}

async function checkout(userId, { addressId, paymentMethodId, notes }) {
  return transaction(async (conn) => {
    const [cartRows] = await conn.execute(
      "SELECT ID FROM tb_carts WHERE user_ID = ? AND cart_status = 'Activo' AND status = 1 ORDER BY ID DESC LIMIT 1 FOR UPDATE",
      [Number(userId)]
    );
    let cartId = cartRows[0]?.ID;
    if (!cartId) cartId = await getOrCreateCart(userId, conn);

    const [items] = await conn.execute(
      `SELECT ci.ID, ci.product_ID, ci.quantity,
              p.name, p.price, p.stock, p.weight_kg, p.publication_status, p.status + 0 AS active,
              p.artisan_ID, ap.commission_percent
       FROM tbd_cart_items ci
       JOIN tb_products p ON p.ID = ci.product_ID
       JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID
       WHERE ci.cart_ID = ? AND ci.status = 1`,
      [cartId]
    );
    if (!items.length) return { ok: false, message: 'Tu carrito está vacío.' };

    const [addressRows] = await conn.execute(
      'SELECT * FROM tb_user_addresses WHERE ID = ? AND user_ID = ? AND status = 1',
      [Number(addressId), Number(userId)]
    );
    const address = addressRows[0];
    if (!address) return { ok: false, message: 'Selecciona una dirección de envío válida.' };

    const [methodRows] = await conn.execute(
      'SELECT * FROM tbc_payment_methods_types WHERE ID = ? AND status = 1',
      [Number(paymentMethodId)]
    );
    const method = methodRows[0];
    if (!method) return { ok: false, message: 'Selecciona un método de pago válido.' };

    let subtotal = 0;
    let weight = 0;
    let commissionTotal = 0;
    const lines = [];

    for (const item of items) {
      const [productRows] = await conn.execute('SELECT * FROM tb_products WHERE ID = ? FOR UPDATE', [item.product_ID]);
      const product = productRows[0];
      if (!product || !product.status || product.publication_status !== 'Publicado') {
        return { ok: false, message: `El producto "${item.name}" ya no está disponible.` };
      }
      if (Number(product.stock) < Number(item.quantity)) {
        return { ok: false, message: `Solo quedan ${product.stock} piezas de "${product.name}".` };
      }
      const lineSubtotal = Number(product.price) * Number(item.quantity);
      const commissionAmount = Math.round(lineSubtotal * Number(item.commission_percent || 8) * 100 / 100) / 100;
      subtotal += lineSubtotal;
      weight += Number(product.weight_kg) * Number(item.quantity);
      commissionTotal += commissionAmount;
      lines.push({
        productId: Number(product.ID),
        quantity: Number(item.quantity),
        unitPrice: Number(product.price),
        artisanId: Number(product.artisan_ID),
        commissionPercent: Number(item.commission_percent || 8),
        commissionAmount,
        weight: Number(product.weight_kg)
      });
    }

    subtotal = Math.round(subtotal * 100) / 100;
    commissionTotal = Math.round(commissionTotal * 100) / 100;
    const shippingTotal = subtotal >= 1500 ? 0 : Math.round(Math.max(45, 45 + 8 * weight) * 100) / 100;
    const total = Math.round((subtotal + shippingTotal) * 100) / 100;

    const isPaidNow = ['CARD', 'MP_WALLET'].includes(method.code);
    const orderStatus = isPaidNow ? 'Pagado' : 'Pendiente de pago';

    const [orderRes] = await conn.execute(
      `INSERT INTO tb_orders (buyer_ID, shipping_address_ID, subtotal, shipping_total, commission_total, total, order_status, notes)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [Number(userId), address.ID, subtotal, shippingTotal, commissionTotal, total, orderStatus, notes || null]
    );
    const orderId = orderRes.insertId;

    for (const line of lines) {
      await conn.execute(
        `INSERT INTO tbd_order_items
          (order_ID, product_ID, artisan_ID, quantity, unit_price, commission_percent, commission_amount, item_status)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
        [orderId, line.productId, line.artisanId, line.quantity, line.unitPrice, line.commissionPercent,
          line.commissionAmount, isPaidNow ? 'Aceptado' : 'Pendiente']
      );
      const newStock = Number(product.stock) - line.quantity;
      await conn.execute(
        'UPDATE tb_products SET stock = ?, publication_status = ? WHERE ID = ?',
        [newStock, newStock <= 0 ? 'Agotado' : product.publication_status, line.productId]
      );
    }

    const gateway = method.code === 'CARD' ? 'Stripe' : 'Mercado Pago';
    const paymentStatus = isPaidNow ? 'Pagado' : (method.code === 'SPEI' ? 'Autorizado' : 'Pendiente');
    const externalReference = reference(method.code === 'CARD' ? 'pi_sandbox' : 'mp_sandbox');
    const [paymentRes] = await conn.execute(
      `INSERT INTO tb_payments
        (order_ID, payment_method_type_ID, gateway, amount, currency, payment_status, external_reference, is_sandbox, paid_at)
       VALUES (?, ?, ?, ?, 'MXN', ?, ?, 1, ?)`,
      [orderId, method.ID, gateway, total, paymentStatus, externalReference, isPaidNow ? new Date() : null]
    );
    const paymentId = paymentRes.insertId;

    const transactionEvents = isPaidNow
      ? [['Intento', 'Exitosa', 'initiated', 'Intento de cobro registrado'],
         ['Autorización', 'Exitosa', 'approved', 'Autorización aprobada por la pasarela'],
         ['Captura', 'Exitosa', 'captured', 'Cargo capturado en modo sandbox']]
      : (method.code === 'SPEI'
        ? [['Intento', 'Exitosa', 'initiated', 'Solicitud SPEI generada'],
           ['Autorización', 'Exitosa', 'approved', 'Transferencia SPEI confirmada']]
        : [['Intento', 'Pendiente', 'pending', 'Referencia OXXO generada; esperando pago en tienda']]);

    for (const [eventType, result, code, message] of transactionEvents) {
      await conn.execute(
        `INSERT INTO tb_payment_transactions (payment_ID, event_type, amount, result, response_code, response_message)
         VALUES (?, ?, ?, ?, ?, ?)`,
        [paymentId, eventType, total, result, code, message]
      );
    }

    // Una guía por artesano, desde su taller (o el centro de acopio) hacia el comprador.
    const byArtisan = new Map();
    for (const line of lines) {
      const group = byArtisan.get(line.artisanId) || { subtotal: 0, weight: 0 };
      group.subtotal += line.unitPrice * line.quantity;
      group.weight += line.weight * line.quantity;
      byArtisan.set(line.artisanId, group);
    }

    for (const [artisanId, group] of byArtisan) {
      const [originRows] = await conn.execute(
        `SELECT a.ID, a.region_ID FROM tb_user_addresses a
         JOIN tb_artisan_profiles ap ON ap.user_ID = a.user_ID
         WHERE ap.ID = ? AND a.status = 1 AND a.address_type = 'Taller/Recolección'
         ORDER BY a.is_default DESC, a.ID ASC LIMIT 1`,
        [artisanId]
      );
      const origin = originRows[0] || { ID: HUB_ADDRESS_ID, region_ID: 6 };
      const [regionRows] = await conn.execute('SELECT ID FROM tbc_regions WHERE ID = ?', [origin.region_ID]);
      const local = Boolean(regionRows[0] && regionRows[0].ID === address.region_ID);
      const carrierId = local ? 2 : 1;
      const share = subtotal > 0 ? Math.round((group.subtotal / subtotal) * shippingTotal * 100) / 100 : 0;
      const tracking = `SRN-${orderId}-${artisanId}-${crypto.randomBytes(3).toString('hex').toUpperCase()}`;
      await conn.execute(
        `INSERT INTO tb_shipments
          (order_ID, carrier_ID, consolidation_ID, origin_address_ID, destination_address_ID, tracking_number,
           shipping_cost, shipment_status, shipped_at)
         VALUES (?, ?, NULL, ?, ?, ?, ?, ?, NULL)`,
        [orderId, carrierId, origin.ID, address.ID, tracking, share, 'Generada']
      );
    }

    await conn.execute("UPDATE tb_carts SET cart_status = 'Convertido' WHERE ID = ?", [cartId]);
    await conn.execute("INSERT INTO tb_carts (user_ID, cart_status) VALUES (?, 'Activo')", [Number(userId)]);

    return { ok: true, orderId, total, paymentStatus, reference: externalReference };
  });
}

async function getOrder(orderId) {
  const order = await one(
    `SELECT o.*, u.email AS buyer_email, pr.first_name AS buyer_first_name, pr.last_name AS buyer_last_name,
            a.street, a.ext_number, a.int_number, a.neighborhood, a.postal_code, a.reference_notes,
            r.name AS region_name, r.state
     FROM tb_orders o
     JOIN tb_users u ON u.ID = o.buyer_ID
     LEFT JOIN tb_people pr ON pr.user_ID = u.ID
     JOIN tb_user_addresses a ON a.ID = o.shipping_address_ID
     JOIN tbc_regions r ON r.ID = a.region_ID
     WHERE o.ID = ?`,
    [Number(orderId)]
  );
  if (!order) return null;

  const [items, payments, shipments] = await Promise.all([
    query(
      `SELECT oi.*, p.name, p.sku,
              ap.ID AS artisan_profile_ID, ap.workshop_name, ap.user_ID AS artisan_user_ID,
              ar.name AS artisan_region
       FROM tbd_order_items oi
       JOIN tb_products p ON p.ID = oi.product_ID
       JOIN tb_artisan_profiles ap ON ap.ID = oi.artisan_ID
       JOIN tbc_regions ar ON ar.ID = ap.region_ID
       WHERE oi.order_ID = ? AND oi.status = 1`,
      [order.ID]
    ),
    query(
      `SELECT pay.*, pm.name AS method_name, pm.code AS method_code
       FROM tb_payments pay JOIN tbc_payment_methods_types pm ON pm.ID = pay.payment_method_type_ID
       WHERE pay.order_ID = ? AND pay.status = 1 ORDER BY pay.ID DESC`,
      [order.ID]
    ),
    query(
      `SELECT s.*, c.name AS carrier_name, c.carrier_type, c.base_rate, c.rate_per_kg,
              sc.route_summary, sc.consolidation_status
       FROM tb_shipments s
       JOIN tbc_shipping_carriers c ON c.ID = s.carrier_ID
       LEFT JOIN tb_shipment_consolidations sc ON sc.ID = s.consolidation_ID
       WHERE s.order_ID = ? AND s.status = 1`,
      [order.ID]
    )
  ]);

  const transactions = payments.length
    ? await query(
      `SELECT * FROM tb_payment_transactions WHERE payment_ID IN (${payments.map(() => '?').join(',')})
       ORDER BY ID`,
      payments.map((p) => p.ID)
    )
    : [];

  return { order, items, payments, shipments, transactions };
}

async function listOrdersForUser(userId) {
  return query(
    `SELECT o.ID, o.total, o.order_status, o.creation_date,
            (SELECT COUNT(*) FROM tbd_order_items oi WHERE oi.order_ID = o.ID AND oi.status = 1) AS items,
            (SELECT GROUP_CONCAT(DISTINCT p.name SEPARATOR ', ')
             FROM tbd_order_items oi JOIN tb_products p ON p.ID = oi.product_ID
             WHERE oi.order_ID = o.ID AND oi.status = 1) AS product_names,
            (SELECT tracking_number FROM tb_shipments s WHERE s.order_ID = o.ID AND s.status = 1 LIMIT 1) AS tracking_number
     FROM tb_orders o
     WHERE o.buyer_ID = ? AND o.status = 1
     ORDER BY o.creation_date DESC, o.ID DESC`,
    [Number(userId)]
  );
}

async function getOrderForTracking(tracking) {
  return one(
    `SELECT s.tracking_number, s.shipment_status, s.shipped_at, s.delivered_at,
            o.ID AS order_id, o.order_status, o.total,
            c.name AS carrier_name,
            r.name AS destination_region, r.state,
            sc.route_summary, sc.consolidation_status
     FROM tb_shipments s
     JOIN tb_orders o ON o.ID = s.order_ID
     JOIN tbc_shipping_carriers c ON c.ID = s.carrier_ID
     JOIN tb_user_addresses a ON a.ID = s.destination_address_ID
     JOIN tbc_regions r ON r.ID = a.region_ID
     LEFT JOIN tb_shipment_consolidations sc ON sc.ID = s.consolidation_ID
     WHERE s.tracking_number = ?`,
    [String(tracking)]
  );
}

async function markPaymentPaid(orderId) {
  return transaction(async (conn) => {
    const [rows] = await conn.execute('SELECT * FROM tb_payments WHERE order_ID = ? ORDER BY ID DESC LIMIT 1 FOR UPDATE', [Number(orderId)]);
    const payment = rows[0];
    if (!payment) return { ok: false, message: 'El pedido no tiene un pago registrado.' };
    if (payment.payment_status === 'Pagado') return { ok: true, already: true };

    await conn.execute("UPDATE tb_payments SET payment_status = 'Pagado', paid_at = NOW() WHERE ID = ?", [payment.ID]);
    await conn.execute("UPDATE tb_orders SET order_status = 'Pagado' WHERE ID = ?", [Number(orderId)]);
    await conn.execute("UPDATE tbd_order_items SET item_status = 'Aceptado' WHERE order_ID = ? AND item_status = 'Pendiente'", [Number(orderId)]);
    await conn.execute(
      `INSERT INTO tb_payment_transactions (payment_ID, event_type, amount, result, response_code, response_message)
       VALUES (?, 'Captura', ?, 'Exitosa', 'confirmed', 'Pago confirmado manualmente por administración')`,
      [payment.ID, payment.amount]
    );
    return { ok: true };
  });
}

async function updateStatus(orderId, newStatus) {
  const allowed = ['Pendiente de pago', 'Pagado', 'En preparación', 'Enviado', 'Entregado', 'Cancelado', 'Devuelto'];
  if (!allowed.includes(newStatus)) return { ok: false, message: 'Estado no válido.' };
  return transaction(async (conn) => {
    const [rows] = await conn.execute('SELECT * FROM tb_orders WHERE ID = ? FOR UPDATE', [Number(orderId)]);
    const order = rows[0];
    if (!order) return { ok: false, message: 'Pedido no encontrado.' };
    await conn.execute('UPDATE tb_orders SET order_status = ? WHERE ID = ?', [newStatus, order.ID]);
    if (newStatus === 'Enviado') {
      await conn.execute("UPDATE tbd_order_items SET item_status = 'Enviado' WHERE order_ID = ? AND item_status NOT IN ('Cancelado')", [order.ID]);
      await conn.execute("UPDATE tb_shipments SET shipment_status = 'En tránsito', shipped_at = COALESCE(shipped_at, NOW()) WHERE order_ID = ? AND status = 1", [order.ID]);
    }
    if (newStatus === 'Entregado') {
      await conn.execute("UPDATE tbd_order_items SET item_status = 'Entregado' WHERE order_ID = ? AND item_status <> 'Cancelado'", [order.ID]);
      await conn.execute("UPDATE tb_shipments SET shipment_status = 'Entregada', delivered_at = COALESCE(delivered_at, NOW()) WHERE order_ID = ? AND status = 1", [order.ID]);
    }
    if (newStatus === 'Cancelado') {
      await conn.execute("UPDATE tbd_order_items SET item_status = 'Cancelado' WHERE order_ID = ? AND item_status <> 'Entregado'", [order.ID]);
      await conn.execute("UPDATE tb_shipments SET shipment_status = 'Cancelada' WHERE order_ID = ? AND status = 1", [order.ID]);
    }
    return { ok: true };
  });
}

async function cancelOrder(orderId, userId = null) {
  return transaction(async (conn) => {
    const [rows] = await conn.execute('SELECT * FROM tb_orders WHERE ID = ? FOR UPDATE', [Number(orderId)]);
    const order = rows[0];
    if (!order) return { ok: false, message: 'Pedido no encontrado.' };
    if (userId && order.buyer_ID !== userId) return { ok: false, message: 'No puedes cancelar este pedido.' };
    if (['Enviado', 'Entregado', 'Cancelado'].includes(order.order_status)) {
      return { ok: false, message: 'Este pedido ya no se puede cancelar.' };
    }
    const [payments] = await conn.execute('SELECT * FROM tb_payments WHERE order_ID = ? ORDER BY ID DESC LIMIT 1', [order.ID]);
    const payment = payments[0];

    const [items] = await conn.execute('SELECT * FROM tbd_order_items WHERE order_ID = ? AND status = 1', [order.ID]);
    for (const item of items) {
      await conn.execute(
        "UPDATE tb_products SET stock = stock + ?, publication_status = IF(publication_status = 'Agotado', 'Publicado', publication_status) WHERE ID = ?",
        [item.quantity, item.product_ID]
      );
    }
    await conn.execute("UPDATE tb_orders SET order_status = 'Cancelado' WHERE ID = ?", [order.ID]);
    await conn.execute("UPDATE tbd_order_items SET item_status = 'Cancelado' WHERE order_ID = ?", [order.ID]);
    await conn.execute("UPDATE tb_shipments SET shipment_status = 'Cancelada' WHERE order_ID = ? AND status = 1", [order.ID]);
    if (payment && payment.payment_status === 'Pagado') {
      await conn.execute("UPDATE tb_payments SET payment_status = 'Reembolsado' WHERE ID = ?", [payment.ID]);
      await conn.execute(
        `INSERT INTO tb_payment_transactions (payment_ID, event_type, amount, result, response_code, response_message)
         VALUES (?, 'Reembolso', ?, 'Exitosa', 'refunded', 'Reembolso registrado por cancelación del pedido')`,
        [payment.ID, payment.amount]
      );
    }
    return { ok: true };
  });
}

module.exports = {
  listAddresses, addAddress, checkout, getOrder, listOrdersForUser,
  getOrderForTracking, markPaymentPaid, updateStatus, cancelOrder
};
