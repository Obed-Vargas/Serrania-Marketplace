import base64
import json
import time
from datetime import datetime, timezone
from typing import Optional
from uuid import uuid4

from fastapi import APIRouter, Depends, HTTPException, Query
from pymongo.errors import PyMongoError
from starlette.middleware.base import BaseHTTPMiddleware
from starlette.requests import Request

from app.auth import require_role
from app.crud_mongo import _serialize_doc
from app.db_mongo import db

router = APIRouter(prefix="/api/v1/audit", tags=["Auditoría y Logs"])

VALID_ROLES = {"Administrador", "Artesano", "Cliente", "not_registered"}
VALID_METHODS = {"GET", "POST", "PATCH", "DELETE"}
VALID_OPERATIONS = {"CREATE", "READ", "UPDATE", "DELETE", "AUTH"}
VALID_OUTCOMES = {"SUCCESS", "DENIED", "ERROR", "PENDING"}


def _extract_user_from_header(request: Request) -> Optional[dict]:
    auth_header = request.headers.get("Authorization")
    if not auth_header or not auth_header.lower().startswith("bearer "):
        return None
    token = auth_header.split(" ", 1)[1].strip()
    parts = token.split(".")
    if len(parts) != 3:
        return None
    try:
        payload_b64 = parts[1] + "=" * (-len(parts[1]) % 4)
        payload = json.loads(base64.urlsafe_b64decode(payload_b64).decode("utf-8"))
        sub_raw = payload.get("sub")
        actor_id = int(sub_raw) if sub_raw is not None and str(sub_raw).isdigit() else None
        role = payload.get("role")
        return {
            "id": actor_id,
            "role": role if role in VALID_ROLES else "not_registered",
        }
    except Exception:
        return None


def _infer_operation(method: str, path: str) -> str:
    if "/auth" in path or "/login" in path:
        return "AUTH"
    mapping = {
        "GET": "READ",
        "POST": "CREATE",
        "PATCH": "UPDATE",
        "PUT": "UPDATE",
        "DELETE": "DELETE",
    }
    op = mapping.get(method.upper(), "READ")
    return op if op in VALID_OPERATIONS else "READ"


def _infer_outcome(status_code: int) -> str:
    if status_code in (401, 403):
        return "DENIED"
    if status_code >= 500:
        return "ERROR"
    if status_code >= 400:
        return "ERROR"
    return "SUCCESS"


def _infer_resource_and_record(path: str):
    parts = [p for p in path.strip("/").split("/") if p]
    # Esperado: api / v1 / <recurso> / <id?> ...
    if len(parts) >= 3 and parts[0] == "api" and parts[1] == "v1":
        resource = parts[2]
        record_id = None
        if len(parts) >= 4:
            cand = parts[3]
            record_id = int(cand) if cand.isdigit() else cand
        return resource, record_id
    return (parts[0] if parts else "system"), None


class AuditMiddleware(BaseHTTPMiddleware):
    async def dispatch(self, request: Request, call_next):
        request_id = request.headers.get("X-Request-ID") or f"req-{uuid4().hex[:12]}"
        request.state.request_id = request_id
        start = time.perf_counter()

        response = await call_next(request)

        elapsed_ms = int(round((time.perf_counter() - start) * 1000))
        response.headers["X-Request-ID"] = request_id

        method = request.method.upper()
        if method in VALID_METHODS and not request.url.path.startswith("/api/v1/audit/logs"):
            user_info = _extract_user_from_header(request)
            actor_id = user_info["id"] if user_info else None
            actor_role = user_info["role"] if user_info else "not_registered"
            resource, record_id = _infer_resource_and_record(request.url.path)
            status_code = int(response.status_code)
            outcome = _infer_outcome(status_code)
            query_str = f"?{request.url.query}" if request.url.query else ""

            log_doc = {
                "request_id": request_id,
                "occurred_at": datetime.now(timezone.utc),
                "actor_id": actor_id,
                "actor_role": actor_role,
                "method": method,
                "endpoint": f"{request.url.path}{query_str}",
                "operation": _infer_operation(method, request.url.path),
                "resource": resource,
                "record_id": record_id,
                "outcome": outcome,
                "http_status": status_code,
                "duration_ms": elapsed_ms,
                "ip": request.client.host if request.client else None,
                "description": f"{method} {request.url.path} -> HTTP {status_code}",
            }
            if log_doc["outcome"] not in VALID_OUTCOMES:
                log_doc["outcome"] = "ERROR"

            try:
                db["col_logs"].insert_one(log_doc)
            except PyMongoError:
                pass

        return response


@router.get("/logs")
def list_audit_logs(
    request_id: Optional[str] = Query(default=None),
    resource: Optional[str] = Query(default=None),
    outcome: Optional[str] = Query(default=None),
    http_status: Optional[int] = Query(default=None, ge=100, le=599),
    limit: int = Query(default=20, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    _current_user: dict = Depends(require_role("Administrador")),
):
    query = {}
    if request_id:
        query["request_id"] = request_id
    if resource:
        query["resource"] = resource
    if outcome:
        query["outcome"] = outcome
    if http_status is not None:
        query["http_status"] = int(http_status)

    try:
        col = db["col_logs"]
        total = col.count_documents(query)
        cursor = (
            col.find(query)
            .sort("occurred_at", -1)
            .skip(offset)
            .limit(limit)
        )
        items = [_serialize_doc(d) for d in cursor]
    except PyMongoError as exc:
        raise HTTPException(status_code=503, detail=f"Error consultando col_logs: {exc}")

    return {
        "total": total,
        "limit": limit,
        "offset": offset,
        "items": items,
    }
