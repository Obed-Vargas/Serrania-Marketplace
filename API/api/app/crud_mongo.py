from datetime import datetime, timezone
from typing import Optional

from bson import ObjectId
from bson.errors import InvalidId
from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field
from pymongo.errors import DuplicateKeyError, PyMongoError
from sqlalchemy import text

from app.auth import get_current_user, require_role
from app.db_mongo import db
from app.db_sql import engine

router = APIRouter(prefix="/api/v1", tags=["CRUD MongoDB"])

VALID_SHIPMENT_STATUSES = [
    "Generada",
    "Recolectada",
    "En tránsito",
    "Entregada",
    "Incidencia",
    "Cancelada",
]


class ReviewCreate(BaseModel):
    rating: int = Field(..., ge=1, le=5)
    title: Optional[str] = Field(default=None, max_length=100)
    comment: str = Field(..., min_length=1, max_length=1000)


class ReviewUpdate(BaseModel):
    rating: Optional[int] = Field(default=None, ge=1, le=5)
    title: Optional[str] = Field(default=None, max_length=100)
    comment: Optional[str] = Field(default=None, min_length=1, max_length=1000)


class TrackingCreate(BaseModel):
    shipment_id: int = Field(..., gt=0)
    current_status: str = Field(default="Generada")
    location: Optional[str] = Field(default=None, max_length=150)
    note: Optional[str] = Field(default=None, max_length=300)


class TrackingEventAdd(BaseModel):
    status: str
    location: Optional[str] = Field(default=None, max_length=150)
    note: Optional[str] = Field(default=None, max_length=300)


def _parse_object_id(oid_str: str) -> ObjectId:
    try:
        return ObjectId(oid_str)
    except InvalidId:
        raise HTTPException(status_code=400, detail="ID de MongoDB inválido")


def _serialize_doc(doc: dict) -> dict:
    out = {}
    for k, v in doc.items():
        if isinstance(v, ObjectId):
            out[k] = str(v)
        elif isinstance(v, datetime):
            out[k] = v.isoformat()
        elif isinstance(v, list):
            out[k] = [
                _serialize_doc(item) if isinstance(item, dict) else (
                    item.isoformat() if isinstance(item, datetime) else item
                )
                for item in v
            ]
        else:
            out[k] = v
    return out


def _product_exists(product_id: int) -> bool:
    with engine.connect() as conn:
        row = conn.execute(
            text("SELECT ID FROM tb_products WHERE ID = :pid AND status = TRUE"),
            {"pid": product_id},
        ).first()
    return row is not None


def _user_has_purchased_product(user_id: int, product_id: int) -> bool:
    with engine.connect() as conn:
        row = conn.execute(
            text("""
                SELECT 1
                FROM tbd_order_items oi
                JOIN tb_orders o ON o.ID = oi.order_ID
                WHERE o.buyer_ID = :uid
                  AND oi.product_ID = :pid
                  AND o.status = TRUE
                  AND oi.status = TRUE
                LIMIT 1
            """),
            {"uid": user_id, "pid": product_id},
        ).first()
    return row is not None


def _get_order_and_shipment(order_id: int, shipment_id: Optional[int] = None) -> Optional[dict]:
    sql = """
        SELECT
            o.ID AS order_id,
            o.buyer_ID AS buyer_id,
            s.ID AS shipment_id,
            s.shipment_status
        FROM tb_orders o
        LEFT JOIN tb_shipments s ON s.order_ID = o.ID AND s.status = TRUE
        WHERE o.ID = :oid AND o.status = TRUE
    """
    params = {"oid": order_id}
    if shipment_id is not None:
        sql += " AND s.ID = :sid"
        params["sid"] = shipment_id
    sql += " LIMIT 1"

    with engine.connect() as conn:
        row = conn.execute(text(sql), params).mappings().first()
    return dict(row) if row else None


@router.get("/products/{product_id}/reviews")
def list_product_reviews(
    product_id: int,
    limit: int = Query(default=10, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    min_rating: Optional[int] = Query(default=None, ge=1, le=5),
):
    if not _product_exists(product_id):
        raise HTTPException(status_code=404, detail="Producto no encontrado en SQL")

    query = {"product_id": int(product_id), "active": True}
    if min_rating is not None:
        query["rating"] = {"$gte": int(min_rating)}

    col = db["col_products_reviews"]
    total = col.count_documents(query)
    cursor = (
        col.find(query)
        .sort("created_at", -1)
        .skip(offset)
        .limit(limit)
    )
    return {
        "product_id": product_id,
        "total": total,
        "limit": limit,
        "offset": offset,
        "items": [_serialize_doc(d) for d in cursor],
    }


@router.get("/products/{product_id}/reviews/{review_id}")
def get_product_review(product_id: int, review_id: str):
    oid = _parse_object_id(review_id)
    doc = db["col_products_reviews"].find_one({
        "_id": oid,
        "product_id": int(product_id),
        "active": True,
    })
    if not doc:
        raise HTTPException(status_code=404, detail="Reseña no encontrada")
    return _serialize_doc(doc)


@router.post("/products/{product_id}/reviews", status_code=status.HTTP_201_CREATED)
def create_product_review(
    product_id: int,
    payload: ReviewCreate,
    current_user: dict = Depends(get_current_user),
):
    if not _product_exists(product_id):
        raise HTTPException(status_code=404, detail="Producto no encontrado en SQL")

    now = datetime.now(timezone.utc)
    verified = _user_has_purchased_product(current_user["id"], product_id)

    doc = {
        "product_id": int(product_id),
        "user_id": int(current_user["id"]),
        "rating": int(payload.rating),
        "title": payload.title.strip() if payload.title else None,
        "comment": payload.comment.strip(),
        "verified_purchase": bool(verified),
        "active": True,
        "created_at": now,
        "updated_at": None,
    }

    try:
        res = db["col_products_reviews"].insert_one(doc)
    except DuplicateKeyError:
        raise HTTPException(
            status_code=409,
            detail="Ya existe una reseña de este usuario para este producto",
        )
    except PyMongoError as exc:
        raise HTTPException(status_code=503, detail=f"Error en MongoDB: {exc}")

    created = db["col_products_reviews"].find_one({"_id": res.inserted_id})
    return _serialize_doc(created)


@router.patch("/products/{product_id}/reviews/{review_id}")
def update_product_review(
    product_id: int,
    review_id: str,
    payload: ReviewUpdate,
    current_user: dict = Depends(get_current_user),
):
    oid = _parse_object_id(review_id)
    col = db["col_products_reviews"]
    existing = col.find_one({"_id": oid, "product_id": int(product_id), "active": True})
    if not existing:
        raise HTTPException(status_code=404, detail="Reseña no encontrada")

    if existing["user_id"] != current_user["id"] and current_user["role"] != "Administrador":
        raise HTTPException(status_code=403, detail="No puedes editar reseñas de otro usuario")

    updates = {}
    data = payload.model_dump(exclude_unset=True)
    if not data:
        raise HTTPException(status_code=400, detail="No se enviaron campos para actualizar")

    if "rating" in data:
        updates["rating"] = int(data["rating"])
    if "title" in data:
        updates["title"] = data["title"].strip() if data["title"] else None
    if "comment" in data:
        updates["comment"] = data["comment"].strip()
    updates["updated_at"] = datetime.now(timezone.utc)

    col.update_one({"_id": oid}, {"$set": updates})
    updated = col.find_one({"_id": oid})
    return _serialize_doc(updated)


@router.delete("/products/{product_id}/reviews/{review_id}")
def delete_product_review(
    product_id: int,
    review_id: str,
    current_user: dict = Depends(get_current_user),
):
    oid = _parse_object_id(review_id)
    col = db["col_products_reviews"]
    existing = col.find_one({"_id": oid, "product_id": int(product_id), "active": True})
    if not existing:
        raise HTTPException(status_code=404, detail="Reseña no encontrada")

    if existing["user_id"] != current_user["id"] and current_user["role"] != "Administrador":
        raise HTTPException(status_code=403, detail="No puedes eliminar reseñas de otro usuario")

    col.update_one(
        {"_id": oid},
        {"$set": {"active": False, "updated_at": datetime.now(timezone.utc)}},
    )
    return {"message": "Reseña desactivada", "id": review_id}


@router.get("/orders/{order_id}/tracking")
def get_order_tracking(
    order_id: int,
    current_user: dict = Depends(get_current_user),
):
    order_info = _get_order_and_shipment(order_id)
    if not order_info:
        raise HTTPException(status_code=404, detail="Pedido no encontrado en SQL")

    if current_user["role"] not in ("Administrador", "Artesano") and order_info["buyer_id"] != current_user["id"]:
        raise HTTPException(status_code=403, detail="No tienes permiso para ver el seguimiento de este pedido")

    docs = list(db["col_shipment_tracking"].find({"order_id": int(order_id)}).sort("created_at", -1))
    return {
        "order_id": order_id,
        "total": len(docs),
        "items": [_serialize_doc(d) for d in docs],
    }


@router.post("/orders/{order_id}/tracking", status_code=status.HTTP_201_CREATED)
def create_order_tracking(
    order_id: int,
    payload: TrackingCreate,
    current_user: dict = Depends(require_role("Administrador", "Artesano")),
):
    if payload.current_status not in VALID_SHIPMENT_STATUSES:
        raise HTTPException(status_code=400, detail="current_status inválido")

    order_info = _get_order_and_shipment(order_id, payload.shipment_id)
    if not order_info or order_info["shipment_id"] is None:
        raise HTTPException(
            status_code=404,
            detail="El pedido o envío especificado no existe en SQL para este order_id",
        )

    col = db["col_shipment_tracking"]
    if col.find_one({"shipment_id": int(payload.shipment_id)}):
        raise HTTPException(status_code=409, detail="Ya existe seguimiento para este shipment_id")

    now = datetime.now(timezone.utc)
    doc = {
        "shipment_id": int(payload.shipment_id),
        "order_id": int(order_id),
        "current_status": payload.current_status,
        "events": [
            {
                "status": payload.current_status,
                "location": payload.location,
                "note": payload.note,
                "event_date": now,
                "actor_id": int(current_user["id"]),
            }
        ],
        "created_at": now,
        "updated_at": now,
    }

    try:
        res = col.insert_one(doc)
    except DuplicateKeyError:
        raise HTTPException(status_code=409, detail="Seguimiento duplicado para este envío")
    except PyMongoError as exc:
        raise HTTPException(status_code=503, detail=f"Error en MongoDB: {exc}")

    created = col.find_one({"_id": res.inserted_id})
    return _serialize_doc(created)


@router.patch("/orders/{order_id}/tracking/{tracking_id}")
def append_tracking_event(
    order_id: int,
    tracking_id: str,
    payload: TrackingEventAdd,
    current_user: dict = Depends(require_role("Administrador", "Artesano")),
):
    if payload.status not in VALID_SHIPMENT_STATUSES:
        raise HTTPException(status_code=400, detail="status inválido")

    oid = _parse_object_id(tracking_id)
    col = db["col_shipment_tracking"]
    existing = col.find_one({"_id": oid, "order_id": int(order_id)})
    if not existing:
        raise HTTPException(status_code=404, detail="Seguimiento no encontrado para este pedido")

    now = datetime.now(timezone.utc)
    new_event = {
        "status": payload.status,
        "location": payload.location,
        "note": payload.note,
        "event_date": now,
        "actor_id": int(current_user["id"]),
    }

    col.update_one(
        {"_id": oid},
        {
            "$set": {"current_status": payload.status, "updated_at": now},
            "$push": {"events": new_event},
        },
    )
    updated = col.find_one({"_id": oid})
    return _serialize_doc(updated)
