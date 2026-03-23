"""
MaxClass — Engine Assíncrono do SQLAlchemy + SessionMaker.
Utiliza asyncpg como driver (sem bloqueio do event loop do FastAPI).
"""

from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine
from sqlalchemy.orm import DeclarativeBase

from app.config import get_settings

settings = get_settings()

# ── Engine assíncrono (pool de conexões do asyncpg) ─────────────────────
engine = create_async_engine(
    settings.DATABASE_URL,
    echo=settings.DEBUG,
    pool_size=20,
    max_overflow=10,
    pool_pre_ping=True,  # Verifica conexões mortas antes de usar
)

# ── Session Factory ────────────────────────────────────────────────────────
async_session_maker = async_sessionmaker(
    engine,
    class_=AsyncSession,
    expire_on_commit=False,
)


class Base(DeclarativeBase):
    """Classe base para todos os modelos ORM do MaxClass."""
    pass


async def get_db() -> AsyncSession:
    """
    Dependency Injection do FastAPI.
    Garante que a sessão é fechada após cada request.
    """
    async with async_session_maker() as session:
        try:
            yield session
        finally:
            await session.close()
