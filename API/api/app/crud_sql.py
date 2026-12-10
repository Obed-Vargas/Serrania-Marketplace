from decimal import Decimal
from typing import List, Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError

from app.auth import get_current_user, require_role
from app.db_sql import engine

router = APIRouter(prefix="/api/v1", tags=["CRUD SQL"])


def _serialize_row(row_mapping) -> dict:
    out = {}
    for k, v in dict(row_mapping).items():
        if isinstance(v, (bytes, bytearray)):
            out[k] = v == b"\x01"
        elif isinstance(v, Decimal):
            out[k] = float(v)
        else:
            out[k] = v
    return out


VALID_PUB_STATUS = {"Borrador", "Publicado", "Pausado", "Agotado"}
VALID_ORDER_STATUS = {
    "Pendiente de pago",
    "Pagado",
    "En preparación",
    "Enviado",
    "Entregado",
    "Cancelado",
    "Devuelto",
}


class ProductCreate(BaseModel):
    artisan_ID: Optional[int] = None
    sku: str = Field(..., min_length=2, max_length=40)
    name: str = Field(..., min_length=2, max_length=150)
    description: str = Field(..., min_length=3)
    price: float = Field(..., gt=0)
    stock: int = Field(default=0, ge=0)
    weight_kg: float = Field(default=0.5, gt=0)
    dimensions_cm: Optional[str] = Field(default=None, max_length=40)
    materials: Optional[str] = Field(default=None, max_length=255)
    publication_status: str = Field(default="Publicado")


class ProductUpdate(BaseModel):
    name: Optional[str] = Field(default=None, min_length=2, max_length=150)
    description: Optional[str] = Field(default=None, min_length=3)
    price: Optional[float] = Field(default=None, gt=0)
    stock: Optional[int] = Field(default=None, ge=0)
    weight_kg: Optional[float] = Field(default=None, gt=0)
    dimensions_cm: Optional[str] = Field(default=None, max_length=40)
    materials: Optional[str] = Field(default=None, max_length=255)
    publication_status: Optional[str] = None


class OrderItemIn(BaseModel):
    product_ID: int = Field(..., gt=0)
    quantity: int = Field(..., gt=0)


class OrderCreate(BaseModel):
    shipping_address_ID: int = Field(..., gt=0)
    shipping_total: float = Field(default=0.0, ge=0)
    notes: Optional[str] = None
    items: List[OrderItemIn] = Field(..., min_length=1)


class OrderStatusUpdate(BaseModel):
    order_status: str


@router.get("/products")
def list_products(
    limit: int = Query(default=10, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    publication_status: Optional[str] = Query(default=None),
    artisan_id: Optional[int] = Query(default=None),
):
    if publication_status and publication_status not in VALID_PUB_STATUS:
        raise HTTPException(status_code=400, detail="publication_status inválido")

    where_clauses = ["p.status = TRUE"]
    params = {"limit": limit, "offset": offset}

    if publication_status:
        where_clauses.append("p.publication_status = :pub_status")
        params["pub_status"] = publication_status
    if artisan_id is not None:
        where_clauses.append("p.artisan_ID = :artisan_id")
        params["artisan_id"] = artisan_id

    where_sql = " AND ".join(where_clauses)

    with engine.connect() as conn:
        total = conn.execute(
            text(f"SELECT COUNT(*) FROM tb_products p WHERE {where_sql}"),
            params,
        ).scalar_one()

        rows = conn.execute(
            text(f"""
                SELECT
                    p.ID, p.artisan_ID, ap.workshop_name,
                    p.sku, p.name, p.description, p.price, p.stock,
                    p.weight_kg, p.dimensions_cm, p.materials,
                    p.publication_status, p.status, p.creation_date, p.last_update
                FROM tb_products p
                JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID
                WHERE {where_sql}
                ORDER BY p.ID DESC
                LIMIT :limit OFFSET :offset
            """),
            params,
        ).mappings().all()

    return {
        "total": total,
        "limit": limit,
        "offset": offset,
        "items": [_serialize_row(r) for r in rows],
    }


@router.get("/products/{product_id}")
def get_product(product_id: int):
    with engine.connect() as conn:
        row = conn.execute(
            text("""
                SELECT
                    p.ID, p.artisan_ID, ap.workshop_name,
                    p.sku, p.name, p.description, p.price, p.stock,
                    p.weight_kg, p.dimensions_cm, p.materials,
                    p.publication_status, p.status, p.creation_date, p.last_update
                FROM tb_products p
                JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID
                WHERE p.ID = :id AND p.status = TRUE
            """),
            {"id": product_id},
        ).mappings().first()

    if not row:
        raise HTTPException(status_code=404, detail="Producto no encontrado")
    return _serialize_row(row)


@router.post("/products", status_code=status.HTTP_201_CREATED)
def create_product(
    payload: ProductCreate,
    current_user: dict = Depends(require_role("Artesano", "Administrador")),
):
    if payload.publication_status not in VALID_PUB_STATUS:
        raise HTTPException(status_code=400, detail="publication_status inválido")

    with engine.begin() as conn:
        if current_user["role"] == "Artesano":
            artisan = conn.execute(
                text("SELECT ID FROM tb_artisan_profiles WHERE user_ID = :uid AND status = TRUE"),
                {"uid": current_user["id"]},
            ).mappings().first()
            if not artisan:
                raise HTTPException(status_code=403, detail="El usuario no tiene un perfil de artesano activo")
            target_artisan_id = artisan["id"]
        else:
            if not payload.artisan_ID:
                raise HTTPException(status_code=400, detail="Administrador debe especificar artisan_ID")
            artisan = conn.execute(
                text("SELECT ID FROM tb_artisan_profiles WHERE ID = :aid AND status = TRUE"),
                {"aid": payload.artisan_ID},
            ).mappings().first()
            if not artisan:
                raise HTTPException(status_code=404, detail="Perfil de artesano no encontrado")
            target_artisan_id = payload.artisan_ID

        try:
            res = conn.execute(
                text("""
                    INSERT INTO tb_products (
                        artisan_ID, sku, name, description, price, stock,
                        weight_kg, dimensions_cm, materials, publication_status
                    ) VALUES (
                        :artisan_ID, :sku, :name, :description, :price, :stock,
                        :weight_kg, :dimensions_cm, :materials, :publication_status
                    ) RETURNING ID
                """),
                {
                    "artisan_ID": target_artisan_id,
                    "sku": payload.sku.strip(),
                    "name": payload.name.strip(),
                    "description": payload.description.strip(),
                    "price": payload.price,
                    "stock": payload.stock,
                    "weight_kg": payload.weight_kg,
                    "dimensions_cm": payload.dimensions_cm,
                    "materials": payload.materials,
                    "publication_status": payload.publication_status,
                },
            )
            new_id = res.scalar_one()
        except IntegrityError as exc:
            raise HTTPException(
                status_code=409,
                detail=f"Conflicto de integridad (posible SKU duplicado '{payload.sku}'): {exc.orig}",
            )

        created = conn.execute(
            text("SELECT * FROM tb_products WHERE ID = :id"),
            {"id": new_id},
        ).mappings().first()

    return _serialize_row(created)


@router.patch("/products/{product_id}")
def update_product(
    product_id: int,
    payload: ProductUpdate,
    current_user: dict = Depends(require_role("Artesano", "Administrador")),
):
    updates = payload.model_dump(exclude_unset=True)
    if not updates:
        raise HTTPException(status_code=400, detail="No se enviaron campos para actualizar")

    if "publication_status" in updates and updates["publication_status"] not in VALID_PUB_STATUS:
        raise HTTPException(status_code=400, detail="publication_status inválido")

    with engine.begin() as conn:
        prod = conn.execute(
            text("""
                SELECT p.*, ap.user_ID AS owner_user_id
                FROM tb_products p
                JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID
                WHERE p.ID = :id AND p.status = TRUE
            """),
            {"id": product_id},
        ).mappings().first()

        if not prod:
            raise HTTPException(status_code=404, detail="Producto no encontrado")

        if current_user["role"] == "Artesano" and prod["owner_user_id"] != current_user["id"]:
            raise HTTPException(status_code=403, detail="No puedes editar productos de otro artesano")

        set_clause = ", ".join(f"{col} = :{col}" for col in updates.keys())
        updates["id"] = product_id

        try:
            conn.execute(
                text(f"UPDATE tb_products SET {set_clause} WHERE ID = :id"),
                updates,
            )
        except IntegrityError as exc:
            raise HTTPException(status_code=409, detail=f"Conflicto al actualizar producto: {exc.orig}")

        updated = conn.execute(
            text("SELECT * FROM tb_products WHERE ID = :id"),
            {"id": product_id},
        ).mappings().first()

    return _serialize_row(updated)


@router.delete("/products/{product_id}", status_code=status.HTTP_200_OK)
def delete_product(
    product_id: int,
    current_user: dict = Depends(require_role("Artesano", "Administrador")),
):
    with engine.begin() as conn:
        prod = conn.execute(
            text("""
                SELECT p.ID, p.status, ap.user_ID AS owner_user_id
                FROM tb_products p
                JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID
                WHERE p.ID = :id
            """),
            {"id": product_id},
        ).mappings().first()

        if not prod:
            raise HTTPException(status_code=404, detail="Producto no encontrado")

        if current_user["role"] == "Artesano" and prod["owner_user_id"] != current_user["id"]:
            raise HTTPException(status_code=403, detail="No puedes dar de baja productos de otro artesano")

        conn.execute(
            text("UPDATE tb_products SET status = FALSE, publication_status = 'Pausado' WHERE ID = :id"),
            {"id": product_id},
        )

    return {"message": "Producto dado de baja lógicamente", "id": product_id}


@router.get("/orders")
def list_orders(
    limit: int = Query(default=10, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    current_user: dict = Depends(get_current_user),
):
    params = {"limit": limit, "offset": offset}
    if current_user["role"] == "Administrador":
        where_sql = "o.status = TRUE"
    else:
        where_sql = "o.status = TRUE AND o.buyer_ID = :uid"
        params["uid"] = current_user["id"]

    with engine.connect() as conn:
        total = conn.execute(
            text(f"SELECT COUNT(*) FROM tb_orders o WHERE {where_sql}"),
            params,
        ).scalar_one()
        rows = conn.execute(
            text(f"""
                SELECT o.*
                FROM tb_orders o
                WHERE {where_sql}
                ORDER BY o.ID DESC
                LIMIT :limit OFFSET :offset
            """),
            params,
        ).mappings().all()

    return {
        "total": total,
        "limit": limit,
        "offset": offset,
        "items": [_serialize_row(r) for r in rows],
    }


@router.get("/orders/{order_id}")
def get_order(
    order_id: int,
    current_user: dict = Depends(get_current_user),
):
    with engine.connect() as conn:
        order = conn.execute(
            text("SELECT * FROM tb_orders WHERE ID = :id AND status = TRUE"),
            {"id": order_id},
        ).mappings().first()

        if not order:
            raise HTTPException(status_code=404, detail="Pedido no encontrado")

        if current_user["role"] != "Administrador" and order["buyer_id"] != current_user["id"]:
            raise HTTPException(status_code=403, detail="No tienes permiso para ver este pedido")

        items = conn.execute(
            text("SELECT * FROM tbd_order_items WHERE order_ID = :oid AND status = TRUE"),
            {"oid": order_id},
        ).mappings().all()

    data = _serialize_row(order)
    data["items"] = [_serialize_row(i) for i in items]
    return data


@router.post("/orders", status_code=status.HTTP_201_CREATED)
def create_order(
    payload: OrderCreate,
    current_user: dict = Depends(get_current_user),
):
    with engine.begin() as conn:
        addr = conn.execute(
            text("SELECT ID, user_ID FROM tb_user_addresses WHERE ID = :aid AND status = TRUE"),
            {"aid": payload.shipping_address_ID},
        ).mappings().first()
        if not addr:
            raise HTTPException(status_code=404, detail="Dirección de envío no encontrada")
        if current_user["role"] != "Administrador" and addr["user_id"] != current_user["id"]:
            raise HTTPException(status_code=403, detail="La dirección no pertenece al usuario autenticado")

        subtotal = Decimal("0.00")
        commission_total = Decimal("0.00")
        prepared_items = []

        for item in payload.items:
            prod = conn.execute(
                text("""
                    SELECT p.ID, p.artisan_ID, p.price, p.stock, ap.commission_percent
                    FROM tb_products p
                    JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID
                    WHERE p.ID = :pid AND p.status = TRUE
                """),
                {"pid": item.product_ID},
            ).mappings().first()

            if not prod:
                raise HTTPException(status_code=404, detail=f"Producto {item.product_ID} no encontrado")
            if prod["stock"] < item.quantity:
                raise HTTPException(
                    status_code=409,
                    detail=f"Stock insuficiente para producto {item.product_ID} (disponible: {prod['stock']})",
                )

            unit_price = Decimal(str(prod["price"]))
            qty = Decimal(str(item.quantity))
            comm_pct = Decimal(str(prod["commission_percent"]))
            line_subtotal = (unit_price * qty).quantize(Decimal("0.01"))
            line_comm = (line_subtotal * comm_pct / Decimal("100")).quantize(Decimal("0.01"))

            subtotal += line_subtotal
            commission_total += line_comm
            prepared_items.append(
                {
                    "product_ID": prod["id"],
                    "artisan_ID": prod["artisan_id"],
                    "quantity": item.quantity,
                    "unit_price": unit_price,
                    "commission_percent": comm_pct,
                    "commission_amount": line_comm,
                }
            )

        shipping_total = Decimal(str(payload.shipping_total)).quantize(Decimal("0.01"))
        total = (subtotal + shipping_total).quantize(Decimal("0.01"))

        try:
            res = conn.execute(
                text("""
                    INSERT INTO tb_orders (
                        buyer_ID, shipping_address_ID, subtotal, shipping_total,
                        commission_total, total, order_status, notes
                    ) VALUES (
                        :buyer_ID, :shipping_address_ID, :subtotal, :shipping_total,
                        :commission_total, :total, 'Pendiente de pago', :notes
                    ) RETURNING ID
                """),
                {
                    "buyer_ID": current_user["id"],
                    "shipping_address_ID": payload.shipping_address_ID,
                    "subtotal": subtotal,
                    "shipping_total": shipping_total,
                    "commission_total": commission_total,
                    "total": total,
                    "notes": payload.notes,
                },
            )
            order_id = res.scalar_one()

            for pi in prepared_items:
                conn.execute(
                    text("""
                        INSERT INTO tbd_order_items (
                            order_ID, product_ID, artisan_ID, quantity,
                            unit_price, commission_percent, commission_amount, item_status
                        ) VALUES (
                            :order_ID, :product_ID, :artisan_ID, :quantity,
                            :unit_price, :commission_percent, :commission_amount, 'Pendiente'
                        )
                    """),
                    {"order_ID": order_id, **pi},
                )
                conn.execute(
                    text("UPDATE tb_products SET stock = stock - :qty WHERE ID = :pid"),
                    {"qty": pi["quantity"], "pid": pi["product_ID"]},
                )
        except IntegrityError as exc:
            raise HTTPException(status_code=409, detail=f"Conflicto al crear pedido: {exc.orig}")

        created = conn.execute(
            text("SELECT * FROM tb_orders WHERE ID = :id"),
            {"id": order_id},
        ).mappings().first()

    return _serialize_row(created)


@router.patch("/orders/{order_id}/status")
def update_order_status(
    order_id: int,
    payload: OrderStatusUpdate,
    current_user: dict = Depends(require_role("Administrador", "Artesano")),
):
    if payload.order_status not in VALID_ORDER_STATUS:
        raise HTTPException(status_code=400, detail="order_status inválido")

    with engine.begin() as conn:
        order = conn.execute(
            text("SELECT ID FROM tb_orders WHERE ID = :id AND status = TRUE"),
            {"id": order_id},
        ).mappings().first()
        if not order:
            raise HTTPException(status_code=404, detail="Pedido no encontrado")

        conn.execute(
            text("UPDATE tb_orders SET order_status = :st WHERE ID = :id"),
            {"st": payload.order_status, "id": order_id},
        )
        updated = conn.execute(
            text("SELECT * FROM tb_orders WHERE ID = :id"),
            {"id": order_id},
        ).mappings().first()

    return _serialize_row(updated)
