const targetDb = db.getSiblingDB("serrania_marketplace");

targetDb.col_products_reviews.insertMany([
  {
    product_id: NumberInt(1),
    user_id: NumberInt(6),
    rating: NumberInt(5),
    title: "Bordado muy detallado",
    comment: "El quechquémitl de Cuetzalan tiene un bordado excelente y muy buena tela.",
    verified_purchase: true,
    active: true,
    created_at: new Date("2026-11-20T15:00:00Z"),
    updated_at: null
  },
  {
    product_id: NumberInt(5),
    user_id: NumberInt(7),
    rating: NumberInt(4),
    title: "Buena talla en madera",
    comment: "Pedí la caja tallada en madera de Zacatlán y su envío sigue en tránsito según el seguimiento.",
    verified_purchase: true,
    active: true,
    created_at: new Date("2026-11-29T18:10:00Z"),
    updated_at: null
  }
]);

targetDb.col_shipment_tracking.insertMany([
  {
    shipment_id: NumberInt(1),
    order_id: NumberInt(1),
    current_status: "Entregada",
    events: [
      {
        status: "Generada",
        location: "Cuetzalan del Progreso, Puebla",
        note: "Guía CM-DEMO-0001 generada",
        event_date: new Date("2026-11-12T08:30:00Z"),
        actor_id: NumberInt(1)
      },
      {
        status: "Entregada",
        location: "Roma Norte, Ciudad de México",
        note: "Entregado en portería",
        event_date: new Date("2026-11-18T16:20:00Z"),
        actor_id: NumberInt(6)
      }
    ],
    created_at: new Date("2026-11-12T08:30:00Z"),
    updated_at: new Date("2026-11-18T16:20:00Z")
  },
  {
    shipment_id: NumberInt(3),
    order_id: NumberInt(2),
    current_status: "En tránsito",
    events: [
      {
        status: "Generada",
        location: "Zacatlán, Puebla",
        note: "Guía CM-DEMO-0003 generada",
        event_date: new Date("2026-11-27T09:30:00Z"),
        actor_id: NumberInt(1)
      },
      {
        status: "En tránsito",
        location: "Centro de acopio Xicotepec, Puebla",
        note: "En ruta hacia Guadalajara",
        event_date: new Date("2026-11-27T10:00:00Z"),
        actor_id: NumberInt(1)
      }
    ],
    created_at: new Date("2026-11-27T09:30:00Z"),
    updated_at: new Date("2026-11-27T10:00:00Z")
  }
]);

targetDb.col_logs.insertMany([
  {
    request_id: "req-0001",
    occurred_at: new Date("2026-11-20T15:00:00Z"),
    actor_id: NumberInt(6),
    actor_role: "Cliente",
    method: "POST",
    endpoint: "/api/v1/products/1/reviews",
    operation: "CREATE",
    resource: "col_products_reviews",
    record_id: NumberInt(1),
    outcome: "SUCCESS",
    http_status: NumberInt(201),
    duration_ms: NumberInt(38),
    ip: "127.0.0.1",
    description: "Reseña registrada para el producto 1 por el usuario 6"
  }
]);
