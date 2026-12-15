from datetime import datetime, timedelta, timezone
import hashlib
import hmac
from typing import Callable, Optional

from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
import jwt
from pydantic import BaseModel
from sqlalchemy import text

from app.config import JWT_SECRET
from app.db_sql import engine

router = APIRouter(prefix="/auth", tags=["Auth"])
security = HTTPBearer(auto_error=False)

ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = 120


class LoginRequest(BaseModel):
    identifier: str  # puede ser email o nick
    password: str


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int
    user: dict


def _verify_password(plain_password: str, stored_password: str) -> bool:
    if not stored_password or not stored_password.startswith("pbkdf2$"):
        return False
    try:
        _, iterations, salt_hex, digest_hex = stored_password.split("$")
        if not 210_000 <= int(iterations) <= 2_000_000 or len(bytes.fromhex(salt_hex)) != 16 or len(digest_hex) != 64:
            return False
        digest = hashlib.pbkdf2_hmac("sha256", plain_password.encode(), bytes.fromhex(salt_hex), int(iterations), 32).hex()
    except (ValueError, TypeError):
        return False
    if hmac.compare_digest(digest, digest_hex):
        return True
    return False


def _create_access_token(data: dict, expires_minutes: int = ACCESS_TOKEN_EXPIRE_MINUTES) -> str:
    if not JWT_SECRET:
        raise RuntimeError("JWT_SECRET no está configurado en el entorno")
    expire = datetime.now(timezone.utc) + timedelta(minutes=expires_minutes)
    payload = {**data, "exp": expire, "iat": datetime.now(timezone.utc)}
    return jwt.encode(payload, JWT_SECRET, algorithm=ALGORITHM)


def _fetch_user_with_role(user_id: Optional[int] = None, identifier: Optional[str] = None) -> Optional[dict]:
    query = """
        SELECT
            u.ID AS id,
            u.email,
            u.nick,
            u.password,
            u.role_ID AS role_id,
            r.name AS role_name,
            u.status
        FROM tb_users u
        JOIN tbc_roles r ON r.ID = u.role_ID
        WHERE
            (:user_id IS NOT NULL AND u.ID = :user_id)
            OR (:identifier IS NOT NULL AND (u.email = :identifier OR u.nick = :identifier))
        LIMIT 1
    """
    with engine.connect() as conn:
        row = conn.execute(text(query), {"user_id": user_id, "identifier": identifier}).mappings().first()
    return dict(row) if row else None


@router.post("/login", response_model=TokenResponse)
def login(payload: LoginRequest):
    user = _fetch_user_with_role(identifier=payload.identifier.strip())
    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Credenciales inválidas",
        )

    # Verifica status activo (en PostgreSQL BIT(1) suele llegar como bytes b'\x01' o int 1)
    is_active = user["status"] in (1, b"\x01", True)
    if not is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Usuario inactivo",
        )

    if not _verify_password(payload.password, user["password"]):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Credenciales inválidas",
        )

    # Actualiza last_login en PostgreSQL
    with engine.begin() as conn:
        conn.execute(
            text("UPDATE tb_users SET last_login = NOW() WHERE ID = :id"),
            {"id": user["id"]},
        )

    token_data = {
        "sub": str(user["id"]),
        "role": user["role_name"],
        "nick": user["nick"],
    }
    token = _create_access_token(token_data)

    return {
        "access_token": token,
        "token_type": "bearer",
        "expires_in": ACCESS_TOKEN_EXPIRE_MINUTES * 60,
        "user": {
            "id": user["id"],
            "email": user["email"],
            "nick": user["nick"],
            "role": user["role_name"],
        },
    }


def get_current_user(credentials: Optional[HTTPAuthorizationCredentials] = Depends(security)) -> dict:
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token Bearer requerido",
            headers={"WWW-Authenticate": "Bearer"},
        )

    if not JWT_SECRET:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="JWT_SECRET no configurado",
        )

    try:
        payload = jwt.decode(credentials.credentials, JWT_SECRET, algorithms=[ALGORITHM])
        sub = payload.get("sub")
        if sub is None:
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Token sin sujeto")
        user_id = int(sub)
    except jwt.ExpiredSignatureError:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Token expirado")
    except (jwt.InvalidTokenError, ValueError):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Token inválido")

    user = _fetch_user_with_role(user_id=user_id)
    if not user:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Usuario no encontrado")

    is_active = user["status"] in (1, b"\x01", True)
    if not is_active:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Usuario inactivo")

    return {
        "id": user["id"],
        "email": user["email"],
        "nick": user["nick"],
        "role": user["role_name"],
    }


def require_role(*allowed_roles: str) -> Callable:
    def role_checker(current_user: dict = Depends(get_current_user)) -> dict:
        if current_user["role"] not in allowed_roles:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"Acceso denegado para el rol '{current_user['role']}'",
            )
        return current_user

    return role_checker


@router.get("/me")
def me(current_user: dict = Depends(get_current_user)):
    return current_user
