const targetDb = db.getSiblingDB("serrania_marketplace");

targetDb.col_products_reviews.createIndex({ product_id: 1, created_at: -1 });
targetDb.col_products_reviews.createIndex({ product_id: 1, user_id: 1 }, { unique: true });

targetDb.col_shipment_tracking.createIndex({ shipment_id: 1 }, { unique: true });
targetDb.col_shipment_tracking.createIndex({ order_id: 1 });

targetDb.col_logs.createIndex({ request_id: 1 });
targetDb.col_logs.createIndex({ occurred_at: -1 });
targetDb.col_logs.createIndex({ actor_id: 1, occurred_at: 1 });
