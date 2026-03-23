"""
MaxClass — Serviço de Autenticação JWT.
Responsável por:
  - Hash e verificação de senhas (bcrypt via passlib)
  - Criação e validação de tokens JWT (python-jose)
  - Dependency injetável `get_current_user` para proteger rotas
"""

import logging
from datetime import datetime, timedelta, timezone
from typing import Optional
import uuid

from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from jose import JWTError, jwt
import bcrypt
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.database import get_db
from app.models.user import User

logger = logging.getLogger(__name__)
settings = get_settings()

# ── Cryptography ─────────────────────────────────────────────────────────
# Usando bcrypt diretamente, pois passlib está obsoleto e quebra com bcrypt >= 4.0

# ── OAuth2 Scheme — o Flutter envia o token no header Authorization: Bearer ─
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/api/v1/auth/token")


# ═══════════════════════════════════════════════════════════════════════════
# Password Utilities
# ═══════════════════════════════════════════════════════════════════════════

def hash_password(plain_password: str) -> str:
    """Gera o hash bcrypt de uma senha em texto claro."""
    salt = bcrypt.gensalt()
    hashed = bcrypt.hashpw(plain_password.encode('utf-8'), salt)
    return hashed.decode('utf-8')


def verify_password(plain_password: str, hashed_password: str) -> bool:
    """Verifica se a senha em texto claro corresponde ao hash armazenado."""
    return bcrypt.checkpw(
        plain_password.encode('utf-8'),
        hashed_password.encode('utf-8')
    )


# ═══════════════════════════════════════════════════════════════════════════
# JWT Token Utilities
# ═══════════════════════════════════════════════════════════════════════════

def create_access_token(data: dict, expires_delta: Optional[timedelta] = None) -> str:
    """
    Cria um JWT de acesso assinado com HS256.
    O payload inclui: sub (user_id como string), exp (expiração).
    """
    to_encode = data.copy()
    expire = datetime.now(timezone.utc) + (
        expires_delta or timedelta(minutes=settings.JWT_ACCESS_TOKEN_EXPIRE_MINUTES)
    )
    to_encode["exp"] = expire
    return jwt.encode(to_encode, settings.JWT_SECRET_KEY, algorithm=settings.JWT_ALGORITHM)


def create_refresh_token(data: dict) -> str:
    """
    Cria um JWT de refresh com expiração longa (30 dias).
    Usado para o Flutter renovar o access token sem pedir login novamente.
    """
    to_encode = data.copy()
    expire = datetime.now(timezone.utc) + timedelta(days=30)
    to_encode["exp"] = expire
    to_encode["type"] = "refresh"
    return jwt.encode(to_encode, settings.JWT_SECRET_KEY, algorithm=settings.JWT_ALGORITHM)


def decode_token(token: str) -> dict:
    """Decodifica e valida um JWT. Lança JWTError se inválido/expirado."""
    return jwt.decode(token, settings.JWT_SECRET_KEY, algorithms=[settings.JWT_ALGORITHM])


# ═══════════════════════════════════════════════════════════════════════════
# FastAPI Dependency — Protege rotas
# ═══════════════════════════════════════════════════════════════════════════

async def get_current_user(
    token: str = Depends(oauth2_scheme),
    db: AsyncSession = Depends(get_db),
) -> User:
    """
    Dependency injetável para proteger rotas.
    Valida o JWT e retorna o User autenticado.
    Uso: `current_user: User = Depends(get_current_user)`
    """
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Token inválido ou expirado.",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        payload = decode_token(token)
        user_id_str: str = payload.get("sub")
        if user_id_str is None:
            raise credentials_exception
        user_id = uuid.UUID(user_id_str)
    except (JWTError, ValueError):
        raise credentials_exception

    result = await db.execute(select(User).where(User.id == user_id))
    user = result.scalar_one_or_none()

    if user is None:
        raise credentials_exception
    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Conta desativada. Entre em contato com o suporte.",
        )

    # STANDBY: Grant premium to all users during beta
    # Quando Stripe for reativado, remover estas duas linhas
    user.subscription_plan = "premium"
    user.subscription_status = "active"

    return user
