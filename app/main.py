"""
MaxClass — FastAPI Application Entry Point.
Gateway para o ecossistema mobile Flutter.
"""

import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.trustedhost import TrustedHostMiddleware
from fastapi.responses import JSONResponse
from slowapi import Limiter, _rate_limit_exceeded_handler
from slowapi.util import get_remote_address
from slowapi.errors import RateLimitExceeded

from app.config import get_settings
from app.database import engine, Base

# ── Routers ─────────────────────────────────────────────────────────────
from app.routers import sessions, upload, ws_status, webhooks, sync, auth, payments, chatbot, directories

# Garantir que todos os modelos sejam registrados no metadata
import app.models.user  # noqa: F401
import app.models.session  # noqa: F401
import app.models.directory  # noqa: F401

settings = get_settings()

# ── Rate Limiter ─────────────────────────────────────────────────────────
limiter = Limiter(
    key_func=get_remote_address,
    default_limits=[settings.RATE_LIMIT_DEFAULT],
    storage_uri=settings.CELERY_BROKER_URL,
)

# ── Logging ─────────────────────────────────────────────────────────────
logging.basicConfig(
    level=logging.DEBUG if settings.DEBUG else logging.INFO,
    format="%(asctime)s | %(levelname)-7s | %(name)s | %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
)
logger = logging.getLogger("maxclass")


# ── Lifespan (substituiu on_startup/on_shutdown) ────────────────────────
@asynccontextmanager
async def lifespan(app: FastAPI):
    """Gerencia o ciclo de vida da aplicacao: criacao de tabelas e cleanup."""
    logger.info("MaxClass API iniciando...")

    # Validar secrets criticos
    if settings.JWT_SECRET_KEY in ("change-me-in-production", ""):
        if not settings.DEBUG:
            raise RuntimeError(
                "FATAL: JWT_SECRET_KEY nao pode ser o valor padrao em producao. "
                "Defina JWT_SECRET_KEY no .env com uma chave segura de pelo menos 32 caracteres."
            )
        logger.warning("JWT_SECRET_KEY usando valor padrao — APENAS para desenvolvimento local!")

    # Criar tabelas (dev only — em prod, usar Alembic)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    logger.info("Tabelas PostgreSQL sincronizadas.")

    yield

    # Cleanup
    await engine.dispose()
    logger.info("MaxClass API encerrada.")


# ── App ─────────────────────────────────────────────────────────────────
app = FastAPI(
    title=settings.APP_NAME,
    version=settings.APP_VERSION,
    description=(
        "MaxClass Backend API — Transforma gravacoes de aulas em transcricoes, "
        "resumos detalhados, flashcards Anki e mapas mentais."
    ),
    lifespan=lifespan,
)

# ── Rate Limiter no app ─────────────────────────────────────────────────
app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)

# ── CORS ────────────────────────────────────────────────────────────────
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.ALLOWED_ORIGINS,
    allow_origin_regex=settings.ALLOWED_ORIGIN_REGEX,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
    expose_headers=["*"],
    max_age=600,
)


# ── Security Headers Middleware ──────────────────────────────────────────
@app.middleware("http")
async def add_security_headers(request: Request, call_next):
    if request.method == "OPTIONS":
        response = await call_next(request)
        return response
    response = await call_next(request)
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["X-Frame-Options"] = "DENY"
    response.headers["X-XSS-Protection"] = "1; mode=block"
    response.headers["Referrer-Policy"] = "strict-origin-when-cross-origin"
    response.headers["Cache-Control"] = "no-store"
    return response


# ── Global Exception Handler ──────────────────────────────────────────
@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    """Captura erros nao-tratados e retorna JSON padronizado em vez de stack trace."""
    logger.error(f"Erro nao-tratado: {exc}", exc_info=True)
    return JSONResponse(
        status_code=500,
        content={"detail": "Erro interno do servidor. Tente novamente mais tarde."},
    )


# ── Montar Routers ─────────────────────────────────────────────────────
app.include_router(auth.router)
app.include_router(sessions.router)
app.include_router(upload.router)
app.include_router(ws_status.router)
app.include_router(webhooks.router)  # standby — usado se reativar RunPod
app.include_router(sync.router)
app.include_router(payments.router)
app.include_router(chatbot.router)
app.include_router(directories.router)


# ── Health Check ────────────────────────────────────────────────────────
@app.get("/health", tags=["System"])
async def health_check():
    """Endpoint de saude para load balancers e monitoring."""
    return {
        "status": "healthy",
        "service": settings.APP_NAME,
        "version": settings.APP_VERSION,
    }


@app.get("/", tags=["System"])
async def root():
    """Raiz da API."""
    return {
        "message": "MaxClass API",
        "docs": "/docs",
        "version": settings.APP_VERSION,
    }
