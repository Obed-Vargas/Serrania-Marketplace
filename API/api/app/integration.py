from datetime import datetime, timezone
from typing import Optional
from uuid import uuid4

from fastapi import APIRouter, Depends, Header, HTTPException, Query, status
from pydantic import BaseModel, Field
from pymongo.errors import PyMongoError
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError

from app.auth import get_current_user, require_role
from app.crud_mongo import VALID_SHIPMENT_STATUSES, _serialize_doc
from app.crud_sql import VALID_ORDER_STATUS, _serialize_row
from app.db_mongo import db
from app.db_sql import engine

router = APIRouter(prefix="/api/v1", tags=["Integración SQL + NoSQL"])


class HybridShipmentTransitionIn(BaseModel):
    order_status: str = Field(..., min_length=2, max_length=40)
    tracking_status: str = Field(..., min_length=2, max_length=40)
    location: Optional[str] = Field(default=None, max_length=150)
    note: Optional[str] = Field(default=None, max_length=300)


@router.get("/products/{product_id}/detail")
def get_product_hybrid_detail(
    product_id: int,
    reviews_limit: int = Query(default=10, ge=1, le=50),
    x_request_id: Optional[str] = Header(default=None),
):
    request_id = x_request_id or f"req-{uuid4().hex[:12]}"

    with engine.connect() as conn:
        prod = conn.execute(
            text("""
                SELECT
                    p.ID, p.artisan_ID, ap.workshop_name,
                    p.sku, p.name, p.description, p.price, p.stock,
                    p.weight_kg, p.dimensions_cm, p.materials,
                    p.publication_status, p.creation_date
                FROM tb_products p
                JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID
                WHERE p.ID = :pid AND p.status = TRUE
            """),
            {"pid": product_id},
        ).mappings().first()

    if not prod:
        raise HTTPException(status_code=404, detail="Producto no encontrado en SQL")

    try:
        col = db["col_products_reviews"]
        query = {"product_id": int(product_id), "active": True}
        total_reviews = col.count_documents(query)

        agg = list(
            col.aggregate([
                {"$match": query},
                {
                    "$group": {
                        "_id": "$product_id",
                        "avg_rating": {"$avg": "$rating"},
                        "count": {"$sum": 1},
                    }
                },
            ])
        )
        avg_rating = round(float(agg[0]["avg_rating"]), 2) if agg else None

        recent_reviews = [
            _serialize_doc(r)
            for r in col.find(query).sort("created_at", -1).limit(reviews_limit)
        ]
        mongo_status = "ok"
    except PyMongoError:
        total_reviews = None
        avg_rating = None
        recent_reviews = []
        mongo_status = "degraded"

    return {
        "request_id": request_id,
        "mongo_reviews_status": mongo_status,
        "product": _serialize_row(prod),
        "reviews_summary": {
            "total": total_reviews,
            "avg_rating": avg_rating,
            "returned": len(recent_reviews),
        },
        "reviews": recent_reviews,
    }


@router.get("/orders/{order_id}/detail")
def get_order_hybrid_detail(
    order_id: int,
    current_user: dict = Depends(get_current_user),
    x_request_id: Optional[str] = Header(default=None),
):
    request_id = x_request_id or f"req-{uuid4().hex[:12]}"

    with engine.connect() as conn:
        order = conn.execute(
            text("SELECT * FROM tb_orders WHERE ID = :oid AND status = TRUE"),
            {"oid": order_id},
        ).mappings().first()

        if not order:
            raise HTTPException(status_code=404, detail="Pedido no encontrado en SQL")

        if current_user["role"] != "Administrador" and order["buyer_id"] != current_user["id"]:
            raise HTTPException(status_code=403, detail="No tienes permiso para consultar este pedido")

        items = conn.execute(
            text("SELECT * FROM tbd_order_items WHERE order_ID = :oid AND status = TRUE"),
            {"oid": order_id},
        ).mappings().all()

        shipment = conn.execute(
            text("SELECT * FROM tb_shipments WHERE order_ID = :oid AND status = TRUE LIMIT 1"),
            {"oid": order_id},
        ).mappings().first()

    try:
        tracking_docs = [
            _serialize_doc(d)
            for d in db["col_shipment_tracking"].find({"order_id": int(order_id)}).sort("created_at", -1)
        ]
        mongo_status = "ok"
    except PyMongoError:
        tracking_docs = []
        mongo_status = "degraded"

    order_data = _serialize_row(order)
    order_data["items"] = [_serialize_row(i) for i in items]
    order_data["shipment"] = _serialize_row(shipment) if shipment else None

    return {
        "request_id": request_id,
        "mongo_tracking_status": mongo_status,
        "order": order_data,
        "tracking": tracking_docs,
    }


@router.post("/orders/{order_id}/shipment-status", status_code=status.HTTP_200_OK)
def update_order_and_tracking_hybrid(
    order_id: int,
    payload: HybridShipmentTransitionIn,
    current_user: dict = Depends(require_role("Administrador", "Artesano")),
    x_request_id: Optional[str] = Header(default=None),
):
    request_id = x_request_id or f"req-{uuid4().hex[:12]}"

    if payload.order_status not in VALID_ORDER_STATUS:
        raise HTTPException(status_code=400, detail="order_status inválido")
    if payload.tracking_status not in VALID_SHIPMENT_STATUSES:
        raise HTTPException(status_code=400, detail="tracking_status inválido")

    try:
        db.client.admin.command("ping")
    except PyMongoError as exc:
        raise HTTPException(
            status_code=503,
            detail=f"[{request_id}] MongoDB no disponible; operación híbrida cancelada sin cambios parciales: {exc}",
        )

    try:
        with engine.begin() as conn:
            order = conn.execute(
                text("SELECT ID, order_status FROM tb_orders WHERE ID = :oid AND status = TRUE"),
                {"oid": order_id},
            ).mappings().first()
            if not order:
                raise HTTPException(status_code=404, detail="Pedido no encontrado en SQL")

            prev_order_status = order["order_status"]
            conn.execute(
                text("UPDATE tb_orders SET order_status = :st WHERE ID = :oid"),
                {"st": payload.order_status, "oid": order_id},
            )

            shipment = conn.execute(
                text("SELECT ID, shipment_status FROM tb_shipments WHERE order_ID = :oid AND status = TRUE LIMIT 1"),
                {"oid": order_id},
            ).mappings().first()

            shipment_id = shipment["id"] if shipment else None
            if shipment:
                conn.execute(
                    text("UPDATE tb_shipments SET shipment_status = :tst WHERE ID = :sid"),
                    {"tst": payload.tracking_status, "sid": shipment_id},
                )
    except HTTPException:
        raise
    except SQLAlchemyError as exc:
        raise HTTPException(status_code=503, detail=f"[{request_id}] Error en PostgreSQL: {exc}")

    now = datetime.now(timezone.utc)
    event = {
        "status": payload.tracking_status,
        "location": payload.location,
        "note": payload.note,
        "event_date": now,
        "actor_id": int(current_user["id"]),
        "request_id": request_id,
    }

    try:
        col = db["col_shipment_tracking"]
        existing = col.find_one({"order_id": int(order_id)})
        if existing:
            col.update_one(
                {"_id": existing["_id"]},
                {
                    "$set": {
                        "current_status": payload.tracking_status,
                        "updated_at": now,
                        "last_request_id": request_id,
                    },
                    "$push": {"events": event},
                },
            )
            tracking_doc = col.find_one({"_id": existing["_id"]})
        else:
            new_doc = {
                "shipment_id": int(shipment_id) if shipment_id is not None else int(order_id),
                "order_id": int(order_id),
                "current_status": payload.tracking_status,
                "request_id": request_id,
                "events": [event],
                "created_at": now,
                "updated_at": now,
            }
            res = col.insert_one(new_doc)
            tracking_doc = col.find_one({"_id": res.inserted_id})
    except PyMongoError as exc:
        with engine.begin() as conn:
            conn.execute(
                text("UPDATE tb_orders SET order_status = :prev WHERE ID = :oid"),
                {"prev": prev_order_status, "oid": order_id},
            )
            if shipment_id is not None and shipment:
                conn.execute(
                    text("UPDATE tb_shipments SET shipment_status = :prev_s WHERE ID = :sid"),
                    {"prev_s": shipment["shipment_status"], "sid": shipment_id},
                )
        raise HTTPException(
            status_code=503,
            detail=f"[{request_id}] Falló MongoDB; se revirtió el cambio en PostgreSQL: {exc}",
        )

    return {
        "request_id": request_id,
        "order_id": order_id,
        "previous_order_status": prev_order_status,
        "new_order_status": payload.order_status,
        "tracking": _serialize_doc(tracking_doc),
    }
