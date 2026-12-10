import os
import random
from datetime import datetime, timedelta, timezone
from uuid import uuid4

from faker import Faker
from pymongo import MongoClient
from sqlalchemy import create_engine, text

fake = Faker("es_MX")

MYSQL_URL = os.getenv("DATABASE_URL") or os.getenv("SQL_URL")
MONGO_URI = os.getenv("MONGO_URI") or os.getenv("MONGODB_URI")
MONGO_DB = os.getenv("MONGO_DB") or os.getenv("MONGO_DB_NAME") or "serrania_marketplace"

if not MYSQL_URL:
    m_host = os.getenv("MYSQL_HOST", "mysql_db")
    m_port = os.getenv("MYSQL_PORT", "3306")
    m_db = os.getenv("MYSQL_DATABASE", "serrania_marketplace")
    m_user = os.getenv("MYSQL_USER", "root")
    m_pass = os.getenv("MYSQL_PASSWORD", "1234")
    MYSQL_URL = f"mysql+pymysql://{m_user}:{m_pass}@{m_host}:{m_port}/{m_db}"

if not MONGO_URI:
    mg_host = os.getenv("MONGO_HOST", "mongodb")
    mg_port = os.getenv("MONGO_PORT", "27017")
    mg_user = os.getenv("MONGO_INITDB_ROOT_USERNAME", "root")
    mg_pass = os.getenv("MONGO_INITDB_ROOT_PASSWORD", "1234")
    MONGO_URI = f"mongodb://{mg_user}:{mg_pass}@{mg_host}:{mg_port}/?authSource=admin"

engine = create_engine(MYSQL_URL)
mongo_client = MongoClient(MONGO_URI)
mdb = mongo_client[MONGO_DB]


def fetch_sql_ids():
    with engine.connect() as conn:
        product_ids = [
            r[0]
            for r in conn.execute(text("SELECT ID FROM tb_products WHERE status = TRUE")).fetchall()
        ]
        user_ids = [
            r[0]
            for r in conn.execute(text("SELECT ID FROM tb_users WHERE status = TRUE")).fetchall()
        ]
        shipments = (
            conn.execute(
                text("SELECT ID, order_ID, shipment_status FROM tb_shipments WHERE status = TRUE")
            )
            .mappings()
            .all()
        )
    return product_ids, user_ids, [dict(s) for s in shipments]


def simulate_reviews(product_ids, user_ids, count=15):
    if not product_ids or not user_ids:
        return 0
    col = mdb["col_products_reviews"]
    inserted = 0
    now = datetime.now(timezone.utc)
    for _ in range(count):
        pid = int(random.choice(product_ids))
        uid = int(random.choice(user_ids))
        rating = random.randint(3, 5)
        doc = {
            "product_id": pid,
            "user_id": uid,
            "rating": rating,
            "title": fake.sentence(nb_words=4).rstrip("."),
            "comment": fake.paragraph(nb_sentences=2),
            "verified_purchase": random.choice([True, False]),
            "active": True,
            "created_at": now - timedelta(hours=random.randint(1, 240)),
            "updated_at": None,
        }
        try:
            col.insert_one(doc)
            inserted += 1
        except Exception:
            pass
    return inserted


def simulate_logs(count=20):
    col = mdb["col_logs"]
    roles = ["Administrador", "Artesano", "Cliente", "not_registered"]
    methods_ops = [
        ("GET", "READ", "/api/v1/products", "products", 200, "SUCCESS"),
        ("GET", "READ", "/api/v1/products/1/detail", "products", 200, "SUCCESS"),
        ("POST", "CREATE", "/api/v1/products/1/reviews", "products", 201, "SUCCESS"),
        ("GET", "READ", "/api/v1/orders/1/tracking", "orders", 401, "DENIED"),
    ]
    now = datetime.now(timezone.utc)
    docs = []
    for _ in range(count):
        method, op, endpoint, resource, status_code, outcome = random.choice(methods_ops)
        role = random.choice(roles)
        actor_id = random.randint(1, 10) if role != "not_registered" else None
        docs.append({
            "request_id": f"sim-{uuid4().hex[:10]}",
            "occurred_at": now - timedelta(minutes=random.randint(1, 1440)),
            "actor_id": actor_id,
            "actor_role": role,
            "method": method,
            "endpoint": endpoint,
            "operation": op,
            "resource": resource,
            "record_id": 1,
            "outcome": outcome,
            "http_status": status_code,
            "duration_ms": random.randint(12, 240),
            "ip": fake.ipv4(),
            "description": f"[Faker] {method} {endpoint} -> HTTP {status_code}",
        })
    res = col.insert_many(docs)
    return len(res.inserted_ids)


def main():
    reviews_n = int(os.getenv("SIM_REVIEWS", "15"))
    logs_n = int(os.getenv("SIM_LOGS", "20"))

    product_ids, user_ids, shipments = fetch_sql_ids()
    rev_added = simulate_reviews(product_ids, user_ids, count=reviews_n)
    logs_added = simulate_logs(count=logs_n)

    print(f"SQL -> productos: {len(product_ids)}, usuarios: {len(user_ids)}, envíos: {len(shipments)}")
    print(f"Mongo -> reseñas simuladas insertadas: {rev_added}")
    print(f"Mongo -> logs simulados insertados: {logs_added}")


if __name__ == "__main__":
    main()
