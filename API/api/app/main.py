import os
from fastapi import FastAPI
from starlette.middleware.httpsredirect import HTTPSRedirectMiddleware
from sqlalchemy import text

from app.audit import AuditMiddleware, router as audit_router
from app.auth import router as auth_router
from app.crud_mongo import router as crud_mongo_router
from app.crud_sql import router as crud_sql_router
from app.db_mongo import client
from app.db_sql import engine
from app.integration import router as integration_router

app = FastAPI(title="API Híbrida Serranía Marketplace", version="0.6.0")

if os.getenv("NODE_ENV") == "production" and os.getenv("FORCE_HTTPS") != "1":
    raise RuntimeError("La API requiere FORCE_HTTPS=1 en producción.")
if os.getenv("FORCE_HTTPS") == "1":
    app.add_middleware(HTTPSRedirectMiddleware)

app.add_middleware(AuditMiddleware)

app.include_router(auth_router)
app.include_router(crud_sql_router)
app.include_router(crud_mongo_router)
app.include_router(integration_router)
app.include_router(audit_router)


@app.get("/health")
def health():
    estado = {"postgres": "ok", "mongo": "ok"}
    try:
        with engine.connect() as c:
            c.execute(text("SELECT 1"))
    except Exception:
        estado["postgres"] = "error"
    try:
        client.admin.command("ping")
    except Exception:
        estado["mongo"] = "error"
    return estado
