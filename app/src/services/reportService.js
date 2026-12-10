const { query, one } = require('../db');
const { escapeLike } = require('../utils/validators');

async function adminKpis() {
  const [sales, users, products, logistics, categories] = await Promise.all([
    one(
      `SELECT COUNT(*) AS orders, COALESCE(SUM(total), 0) AS revenue,
              COALESCE(SUM(commission_total), 0) AS commission,
              COUNT(DISTINCT buyer_ID) AS buyers
       FROM tb_orders WHERE status = 1 AND order_status <> 'Cancelado'`
    ),
    one(
      `SELECT COUNT(*) AS total,
              SUM(role_ID = 1) AS admins, SUM(role_ID = 2) AS artisans, SUM(role_ID = 3) AS clients,
              SUM(status = 0) AS disabled
       FROM tb_users`
    ),
    one(
      `SELECT COUNT(*) AS total, SUM(publication_status = 'Publicado') AS published,
              SUM(stock <= 5 AND publication_status = 'Publicado') AS low_stock
       FROM tb_products WHERE status = 1`
    ),
    one(
      `SELECT COUNT(*) AS pending_shipments FROM tb_shipments WHERE status = 1 AND shipment_status IN ('Generada','Recolectada')`
    ),
    one(`SELECT COUNT(*) AS total FROM tbc_categories WHERE status = 1`)
  ]);

  return { sales, users, products, logistics, categories };
}

async function salesByMonth() {
  return query(
    `SELECT DATE_FORMAT(creation_date, '%Y-%m') AS period,
            COUNT(*) AS orders, ROUND(SUM(total), 2) AS revenue
     FROM tb_orders
     WHERE status = 1 AND order_status NOT IN ('Cancelado')
       AND creation_date >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH)
     GROUP BY DATE_FORMAT(creation_date, '%Y-%m')
     ORDER BY period`
  );
}

async function topCategories(limit = 6) {
  return query(
    `SELECT c.name, ROUND(SUM(oi.quantity * oi.unit_price), 2) AS revenue,
            SUM(oi.quantity) AS units
     FROM tbd_order_items oi
     JOIN tb_products p ON p.ID = oi.product_ID
     JOIN tbd_products_categories pc ON pc.product_ID = p.ID
     JOIN tbc_categories c ON c.ID = pc.category_ID
     JOIN tb_orders o ON o.ID = oi.order_ID AND o.order_status NOT IN ('Cancelado')
     WHERE oi.status = 1
     GROUP BY c.ID, c.name
     ORDER BY revenue DESC LIMIT ${Number(limit)}`
  );
}

async function topArtisans(limit = 8) {
  return query(
    `SELECT ap.ID, ap.workshop_name, r.name AS region_name,
            COUNT(DISTINCT oi.order_ID) AS orders,
            ROUND(SUM(oi.quantity * oi.unit_price), 2) AS gross,
            ROUND(SUM(oi.commission_amount), 2) AS commission,
            ROUND(SUM(oi.quantity * oi.unit_price) - SUM(oi.commission_amount), 2) AS net
     FROM tbd_order_items oi
     JOIN tb_artisan_profiles ap ON ap.ID = oi.artisan_ID
     JOIN tbc_regions r ON r.ID = ap.region_ID
     JOIN tb_orders o ON o.ID = oi.order_ID AND o.order_status NOT IN ('Cancelado')
     WHERE oi.status = 1
     GROUP BY ap.ID, ap.workshop_name, r.name
     ORDER BY gross DESC LIMIT ${Number(limit)}`
  );
}

async function recentOrders(limit = 8) {
  return query(
    `SELECT o.ID, o.total, o.order_status, o.creation_date,
            CONCAT(COALESCE(pr.first_name, ''), ' ', COALESCE(pr.last_name, '')) AS buyer_name,
            (SELECT COUNT(*) FROM tbd_order_items oi WHERE oi.order_ID = o.ID) AS items
     FROM tb_orders o
     JOIN tb_users u ON u.ID = o.buyer_ID
     LEFT JOIN tb_people pr ON pr.user_ID = u.ID
     WHERE o.status = 1
     ORDER BY o.creation_date DESC, o.ID DESC LIMIT ${Number(limit)}`
  );
}

async function lowStock(limit = 8) {
  return query(
    `SELECT p.ID, p.name, p.stock, p.publication_status, ap.workshop_name
     FROM tb_products p JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID
     WHERE p.status = 1 AND p.publication_status = 'Publicado' AND p.stock <= 5
     ORDER BY p.stock ASC, p.ID DESC LIMIT ${Number(limit)}`
  );
}

async function listUsers({ q = '', role = '', status = '', limit = 50, offset = 0 }) {
  const clauses = ['1=1'];
  const params = [];
  if (q) {
    const like = `%${escapeLike(q)}%`;
    clauses.push('(u.email LIKE ? OR u.nick LIKE ? OR pr.first_name LIKE ? OR pr.last_name LIKE ?)');
    params.push(like, like, like, like);
  }
  if (role && ['1', '2', '3'].includes(String(role))) {
    clauses.push('u.role_ID = ?');
    params.push(Number(role));
  }
  if (status === '0' || status === '1') {
    clauses.push('u.status = ?');
    params.push(Number(status));
  }
  const rows = await query(
    `SELECT u.ID, u.email, u.nick, u.role_ID, u.status + 0 AS active, u.creation_date, u.last_login,
            r.name AS role, pr.first_name, pr.last_name, pr.phone,
            ap.ID AS artisan_ID, ap.workshop_name, ap.verified + 0 AS verified
     FROM tb_users u
     JOIN tbc_roles r ON r.ID = u.role_ID
     LEFT JOIN tb_people pr ON pr.user_ID = u.ID
     LEFT JOIN tb_artisan_profiles ap ON ap.user_ID = u.ID
     WHERE ${clauses.join(' AND ')}
     ORDER BY u.creation_date DESC, u.ID DESC
     LIMIT ${Number(limit)} OFFSET ${Number(offset)}`,
    params
  );
  const total = await one(
    `SELECT COUNT(*) AS total FROM tb_users u LEFT JOIN tb_people pr ON pr.user_ID = u.ID
     WHERE ${clauses.join(' AND ')}`,
    params
  );
  return { rows, total: Number(total?.total || 0) };
}

async function listAllOrders({ q = '', status = '', limit = 50, offset = 0 }) {
  const clauses = ['o.status = 1'];
  const params = [];
  if (q) {
    const like = `%${escapeLike(q)}%`;
    clauses.push('(u.email LIKE ? OR CONCAT(pr.first_name, \' \', pr.last_name) LIKE ? OR o.ID = ?)');
    params.push(like, like, Number(q) || 0);
  }
  if (status) {
    clauses.push('o.order_status = ?');
    params.push(status);
  }
  const rows = await query(
    `SELECT o.*, u.email AS buyer_email, CONCAT(COALESCE(pr.first_name, ''), ' ', COALESCE(pr.last_name, '')) AS buyer_name,
            (SELECT COUNT(*) FROM tbd_order_items oi WHERE oi.order_ID = o.ID AND oi.status = 1) AS items,
            (SELECT payment_status FROM tb_payments pay WHERE pay.order_ID = o.ID ORDER BY pay.ID DESC LIMIT 1) AS payment_status
     FROM tb_orders o
     JOIN tb_users u ON u.ID = o.buyer_ID
     LEFT JOIN tb_people pr ON pr.user_ID = u.ID
     WHERE ${clauses.join(' AND ')}
     ORDER BY o.creation_date DESC, o.ID DESC
     LIMIT ${Number(limit)} OFFSET ${Number(offset)}`,
    params
  );
  const total = await one(
    `SELECT COUNT(*) AS total FROM tb_orders o JOIN tb_users u ON u.ID = o.buyer_ID
     LEFT JOIN tb_people pr ON pr.user_ID = u.ID WHERE ${clauses.join(' AND ')}`,
    params
  );
  return { rows, total: Number(total?.total || 0) };
}

async function listPayments({ limit = 60 }) {
  return query(
    `SELECT pay.*, pm.name AS method_name, o.order_status,
            CONCAT(COALESCE(pr.first_name, ''), ' ', COALESCE(pr.last_name, '')) AS buyer_name,
            u.email AS buyer_email
     FROM tb_payments pay
     JOIN tbc_payment_methods_types pm ON pm.ID = pay.payment_method_type_ID
     JOIN tb_orders o ON o.ID = pay.order_ID
     JOIN tb_users u ON u.ID = o.buyer_ID
     LEFT JOIN tb_people pr ON pr.user_ID = u.ID
     WHERE pay.status = 1
     ORDER BY pay.creation_date DESC, pay.ID DESC LIMIT ${Number(limit)}`
  );
}

async function listPayouts({ limit = 60 }) {
  return query(
    `SELECT pay.*, ap.workshop_name, r.name AS region_name
     FROM tb_artisan_payouts pay
     JOIN tb_artisan_profiles ap ON ap.ID = pay.artisan_ID
     JOIN tbc_regions r ON r.ID = ap.region_ID
     WHERE pay.status = 1
     ORDER BY pay.period_end DESC, pay.ID DESC LIMIT ${Number(limit)}`
  );
}

async function usabilityMetrics() {
  const summary = await one(
    `SELECT COUNT(*) AS tests, ROUND(AVG(completed + 0) * 100, 1) AS completion,
            ROUND(AVG(satisfaction_score), 2) AS satisfaction,
            ROUND(AVG(duration_seconds), 0) AS avg_seconds,
            ROUND(AVG(help_needed + 0) * 100, 1) AS help_rate
     FROM tb_usability_tests WHERE status = 1`
  );
  const rows = await query(
    `SELECT t.*, CONCAT(COALESCE(p.first_name, ''), ' ', COALESCE(p.last_name, '')) AS persona,
            u.email
     FROM tb_usability_tests t
     JOIN tb_users u ON u.ID = t.user_ID
     LEFT JOIN tb_people p ON p.user_ID = t.user_ID
     WHERE t.status = 1 ORDER BY t.test_date DESC LIMIT 50`
  );
  return { summary, rows };
}

async function artisanKpis(artisanId) {
  const id = Number(artisanId);
  const products = await one(
    `SELECT COUNT(*) AS total, SUM(publication_status = 'Publicado') AS published,
            SUM(stock <= 5 AND publication_status = 'Publicado') AS low_stock
     FROM tb_products WHERE artisan_ID = ? AND status = 1`,
    [id]
  );
  const sales = await one(
    `SELECT COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS gross,
            COALESCE(SUM(oi.commission_amount), 0) AS commission,
            COALESCE(SUM(oi.quantity * oi.unit_price - oi.commission_amount), 0) AS net,
            COUNT(DISTINCT oi.order_ID) AS orders
     FROM tbd_order_items oi
     JOIN tb_orders o ON o.ID = oi.order_ID AND o.order_status <> 'Cancelado'
     WHERE oi.artisan_ID = ? AND oi.status = 1`,
    [id]
  );
  const pending = await one(
    `SELECT COUNT(*) AS items FROM tbd_order_items oi
     WHERE oi.artisan_ID = ? AND oi.status = 1 AND oi.item_status IN ('Pendiente','Aceptado','Preparando')`,
    [id]
  );
  return { products, sales, pending };
}

async function artisanItems(artisanId, limit = 50) {
  return query(
    `SELECT oi.*, o.order_status, o.creation_date AS order_date, o.total AS order_total,
            p.name AS product_name, p.sku,
            u.email AS buyer_email, CONCAT(COALESCE(pr.first_name, ''), ' ', COALESCE(pr.last_name, '')) AS buyer_name,
            sh.tracking_number, sh.shipment_status
     FROM tbd_order_items oi
     JOIN tb_orders o ON o.ID = oi.order_ID
     JOIN tb_products p ON p.ID = oi.product_ID
     JOIN tb_users u ON u.ID = o.buyer_ID
     LEFT JOIN tb_people pr ON pr.user_ID = u.ID
     LEFT JOIN tb_shipments sh ON sh.order_ID = o.ID AND sh.status = 1
     WHERE oi.artisan_ID = ? AND oi.status = 1
     ORDER BY o.creation_date DESC, oi.ID DESC LIMIT ${Number(limit)}`,
    [Number(artisanId)]
  );
}

async function artisanProducts(artisanId) {
  return query(
    `SELECT p.*, (SELECT image_url FROM tb_product_images i WHERE i.product_ID = p.ID AND i.status = 1
                  ORDER BY i.is_main DESC LIMIT 1) AS image_url,
            (SELECT GROUP_CONCAT(c.name SEPARATOR ', ') FROM tbd_products_categories pc
             JOIN tbc_categories c ON c.ID = pc.category_ID WHERE pc.product_ID = p.ID) AS categories
     FROM tb_products p
     WHERE p.artisan_ID = ? AND p.status = 1
     ORDER BY p.creation_date DESC, p.ID DESC`,
    [Number(artisanId)]
  );
}

async function adminProducts({ q = '', status = '', limit = 50, offset = 0 }) {
  const clauses = ['p.status = 1'];
  const params = [];
  if (q) {
    const like = `%${escapeLike(q)}%`;
    clauses.push('(p.name LIKE ? OR p.sku LIKE ? OR ap.workshop_name LIKE ?)');
    params.push(like, like, like);
  }
  if (status) {
    clauses.push('p.publication_status = ?');
    params.push(status);
  }
  const rows = await query(
    `SELECT p.*, ap.workshop_name, r.name AS region_name,
            (SELECT image_url FROM tb_product_images i WHERE i.product_ID = p.ID AND i.status = 1 ORDER BY i.is_main DESC LIMIT 1) AS image_url
     FROM tb_products p
     JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID
     JOIN tbc_regions r ON r.ID = ap.region_ID
     WHERE ${clauses.join(' AND ')}
     ORDER BY p.creation_date DESC LIMIT ${Number(limit)} OFFSET ${Number(offset)}`,
    params
  );
  const total = await one(
    `SELECT COUNT(*) AS total FROM tb_products p JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID
     WHERE ${clauses.join(' AND ')}`,
    params
  );
  return { rows, total: Number(total?.total || 0) };
}

async function listLogs({ table = '', operation = '', limit = 100 }) {
  const clauses = ['1=1'];
  const params = [];
  if (table) { clauses.push('table_name = ?'); params.push(table); }
  if (operation) { clauses.push('table_operation = ?'); params.push(operation); }
  return query(
    `SELECT * FROM tb_logs WHERE ${clauses.join(' AND ')} ORDER BY ID DESC LIMIT ${Number(limit)}`,
    params
  );
}

module.exports = {
  adminKpis, salesByMonth, topCategories, topArtisans, recentOrders, lowStock,
  listUsers, listAllOrders, listPayments, listPayouts, usabilityMetrics,
  artisanKpis, artisanItems, artisanProducts, adminProducts, listLogs
};
