const targetDb = db.getSiblingDB("serrania_marketplace");

const shipmentStatuses = [
  "Generada",
  "Recolectada",
  "En tránsito",
  "Entregada",
  "Incidencia",
  "Cancelada"
];

targetDb.createCollection("col_products_reviews", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: [
        "product_id",
        "user_id",
        "rating",
        "comment",
        "verified_purchase",
        "active",
        "created_at"
      ],
      properties: {
        product_id: { bsonType: "int" },
        user_id: { bsonType: "int" },
        rating: { bsonType: "int", minimum: 1, maximum: 5 },
        title: { bsonType: ["string", "null"], maxLength: 100 },
        comment: { bsonType: "string", maxLength: 1000 },
        verified_purchase: { bsonType: "bool" },
        active: { bsonType: "bool" },
        created_at: { bsonType: "date" },
        updated_at: { bsonType: ["date", "null"] }
      }
    }
  }
});

targetDb.createCollection("col_shipment_tracking", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: [
        "shipment_id",
        "order_id",
        "current_status",
        "events",
        "created_at",
        "updated_at"
      ],
      properties: {
        shipment_id: { bsonType: "int" },
        order_id: { bsonType: "int" },
        current_status: { enum: shipmentStatuses },
        events: {
          bsonType: "array",
          items: {
            bsonType: "object",
            required: ["status", "event_date", "actor_id"],
            properties: {
              status: { enum: shipmentStatuses },
              location: { bsonType: ["string", "null"] },
              note: { bsonType: ["string", "null"] },
              event_date: { bsonType: "date" },
              actor_id: { bsonType: "int" }
            }
          }
        },
        created_at: { bsonType: "date" },
        updated_at: { bsonType: "date" }
      }
    }
  }
});

targetDb.createCollection("col_logs", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: [
        "request_id",
        "occurred_at",
        "actor_role",
        "method",
        "endpoint",
        "operation",
        "outcome",
        "http_status"
      ],
      properties: {
        request_id: { bsonType: "string" },
        occurred_at: { bsonType: "date" },
        actor_id: { bsonType: ["int", "null"] },
        actor_role: {
          enum: ["Administrador", "Artesano", "Cliente", "not_registered"]
        },
        method: { enum: ["GET", "POST", "PATCH", "DELETE"] },
        endpoint: { bsonType: "string" },
        operation: { enum: ["CREATE", "READ", "UPDATE", "DELETE", "AUTH"] },
        resource: { bsonType: ["string", "null"] },
        record_id: { bsonType: ["int", "string", "null"] },
        outcome: { enum: ["SUCCESS", "DENIED", "ERROR", "PENDING"] },
        http_status: { bsonType: "int" },
        duration_ms: { bsonType: ["int", "null"] },
        ip: { bsonType: ["string", "null"] },
        description: { bsonType: ["string", "null"] }
      }
    }
  }
});
