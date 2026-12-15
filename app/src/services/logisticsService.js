const { query, one, transaction } = require('../db');

function haversine(a, b) {
  if (!a || !b || a.latitude === null || b.latitude === null) return 0;
  const toRad = (v) => (Number(v) * Math.PI) / 180;
  const R = 6371;
  const dLat = toRad(b.latitude - a.latitude);
  const dLon = toRad(b.longitude - a.longitude);
  const lat1 = toRad(a.latitude);
  const lat2 = toRad(b.latitude);
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(lat1) * Math.cos(lat2) * Math.sin(dLon / 2) ** 2;
  return Math.round(2 * R * Math.asin(Math.sqrt(h)));
}

async function pendingGroups() {
  return query(
    `SELECT orr.ID AS origin_id, orr.name AS origin_name,
            dr.ID AS destination_id, dr.name AS destination_name,
            COUNT(DISTINCT s.ID) AS shipments,
            ROUND(SUM(oi.quantity * p.weight_kg), 3) AS total_weight,
            ROUND(SUM(s.shipping_cost), 2) AS shipping_cost
     FROM tb_shipments s
     JOIN tb_orders o ON o.ID = s.order_ID AND o.status = 1
     JOIN tb_user_addresses oa ON oa.ID = s.origin_address_ID
     JOIN tb_user_addresses da ON da.ID = s.destination_address_ID
     JOIN tbc_regions orr ON orr.ID = oa.region_ID
     JOIN tbc_regions dr ON dr.ID = da.region_ID
     JOIN tb_artisan_profiles ap ON ap.user_ID = oa.user_ID
     JOIN tbd_order_items oi ON oi.order_ID = s.order_ID AND oi.artisan_ID = ap.ID AND oi.status = 1
     JOIN tb_products p ON p.ID = oi.product_ID
     WHERE s.status = 1 AND s.consolidation_ID IS NULL
       AND s.shipment_status = 'Generada'
     GROUP BY orr.ID, orr.name, dr.ID, dr.name
     HAVING total_weight > 0
     ORDER BY total_weight DESC`
  );
}

async function createConsolidation(originId, destinationId, plannedDate) {
  return transaction(async (conn) => {
    const [shipments] = await conn.execute(
      `SELECT s.ID, s.order_ID, s.shipping_cost,
              ROUND(SUM(oi.quantity * p.weight_kg), 3) AS weight
       FROM tb_shipments s
       JOIN tb_orders o ON o.ID = s.order_ID AND o.status = 1
       JOIN tb_user_addresses oa ON oa.ID = s.origin_address_ID
       JOIN tb_artisan_profiles ap ON ap.user_ID = oa.user_ID
       JOIN tbd_order_items oi ON oi.order_ID = s.order_ID AND oi.artisan_ID = ap.ID AND oi.status = 1
       JOIN tb_products p ON p.ID = oi.product_ID
       WHERE s.status = 1 AND s.consolidation_ID IS NULL
         AND s.shipment_status = 'Generada'
         AND oa.region_ID = ? AND s.destination_address_ID IN (
           SELECT ID FROM tb_user_addresses WHERE region_ID = ?
         )
       GROUP BY s.ID, s.order_ID, s.shipping_cost
       FOR UPDATE`,
      [Number(originId), Number(destinationId)]
    );
    if (!shipments.length) return { ok: false, message: 'No hay guías pendientes para esa ruta.' };

    const weight = Math.round(shipments.reduce((sum, s) => sum + Number(s.weight), 0) * 1000) / 1000;
    const [regions] = await conn.execute(
      'SELECT ID, name, latitude, longitude, is_collection_hub + 0 AS hub FROM tbc_regions WHERE ID IN (?, ?, 6)',
      [Number(originId), Number(destinationId)]
    );
    const origin = regions.find((r) => r.ID === Number(originId));
    const destination = regions.find((r) => r.ID === Number(destinationId));
    const hub = regions.find((r) => r.ID === 6);

    const estimatedCost = Math.round((85 + 12 * weight) * 100) / 100;
    const individual = Math.round((shipments.length * 85 + 12 * weight) * 100) / 100;
    const savings = Math.max(0, Math.round((individual - estimatedCost) * 100) / 100);

    let distance = haversine(origin, destination);
    let route = `${origin?.name || 'Origen'} → ${destination?.name || 'Destino'}`;
    if (origin && destination && hub && !origin.hub && origin.ID !== hub.ID) {
      distance = haversine(origin, hub) + haversine(hub, destination);
      route = `${origin.name} → Centro de acopio Xicotepec → ${destination.name}`;
    }
    const hours = Math.max(1, Math.round((distance / 60) * 10) / 10);
    const routeSummary = `${route} (≈${distance} km, ≈${hours} h)`;

    const [result] = await conn.execute(
      `INSERT INTO tb_shipment_consolidations
        (origin_region_ID, destination_region_ID, planned_date, total_weight_kg, estimated_cost,
         estimated_savings, route_summary, consolidation_status)
       VALUES (?, ?, ?, ?, ?, ?, ?, 'Propuesta')`,
      [Number(originId), Number(destinationId), plannedDate || new Date().toISOString().slice(0, 10),
        weight, estimatedCost, savings, routeSummary]
    );
    const consolidationId = result.insertId;

    for (const shipment of shipments) {
      await conn.execute('UPDATE tb_shipments SET consolidation_ID = ? WHERE ID = ?', [consolidationId, shipment.ID]);
    }
    return { ok: true, consolidationId, shipments: shipments.length, weight, estimatedCost, savings, routeSummary };
  });
}

async function listConsolidations() {
  return query(
    `SELECT sc.*, orr.name AS origin_name, dr.name AS destination_name,
            (SELECT COUNT(*) FROM tb_shipments s WHERE s.consolidation_ID = sc.ID) AS total_shipments
     FROM tb_shipment_consolidations sc
     JOIN tbc_regions orr ON orr.ID = sc.origin_region_ID
     JOIN tbc_regions dr ON dr.ID = sc.destination_region_ID
     WHERE sc.status = 1
     ORDER BY sc.creation_date DESC, sc.ID DESC`
  );
}

async function getConsolidation(id) {
  const consolidation = await one(
    `SELECT sc.*, orr.name AS origin_name, dr.name AS destination_name
     FROM tb_shipment_consolidations sc
     JOIN tbc_regions orr ON orr.ID = sc.origin_region_ID
     JOIN tbc_regions dr ON dr.ID = sc.destination_region_ID
     WHERE sc.ID = ? AND sc.status = 1`,
    [Number(id)]
  );
  if (!consolidation) return null;
  const shipments = await query(
    `SELECT s.*, o.total AS order_total, u.email AS buyer_email,
            CONCAT(pr.first_name, ' ', pr.last_name) AS buyer_name,
            c.name AS carrier_name, dr.name AS destination_region
     FROM tb_shipments s
     JOIN tb_orders o ON o.ID = s.order_ID
     JOIN tb_users u ON u.ID = o.buyer_ID
     LEFT JOIN tb_people pr ON pr.user_ID = u.ID
     JOIN tbc_shipping_carriers c ON c.ID = s.carrier_ID
     JOIN tb_user_addresses a ON a.ID = s.destination_address_ID
     JOIN tbc_regions dr ON dr.ID = a.region_ID
     WHERE s.consolidation_ID = ? AND s.status = 1`,
    [consolidation.ID]
  );
  return { consolidation, shipments };
}

async function updateConsolidationStatus(id, status) {
  const allowed = ['Propuesta', 'Confirmada', 'En tránsito', 'Completada', 'Cancelada'];
  if (!allowed.includes(status)) return { ok: false, message: 'Estado no válido.' };
  await query('UPDATE tb_shipment_consolidations SET consolidation_status = ? WHERE ID = ?', [status, Number(id)]);
  if (status === 'En tránsito') {
    await query("UPDATE tb_shipments SET shipment_status = 'En tránsito', shipped_at = COALESCE(shipped_at, NOW()) WHERE consolidation_ID = ?", [Number(id)]);
  }
  if (status === 'Completada') {
    await query("UPDATE tb_shipments SET shipment_status = 'Entregada', delivered_at = COALESCE(delivered_at, NOW()) WHERE consolidation_ID = ?", [Number(id)]);
  }
  if (status === 'Cancelada') {
    await query("UPDATE tb_shipments SET consolidation_ID = NULL WHERE consolidation_ID = ? AND shipment_status = 'Generada'", [Number(id)]);
    await query("UPDATE tb_shipments SET shipment_status = 'Cancelada' WHERE consolidation_ID = ?", [Number(id)]);
  }
  return { ok: true };
}

module.exports = {
  pendingGroups, createConsolidation, listConsolidations, getConsolidation, updateConsolidationStatus
};
