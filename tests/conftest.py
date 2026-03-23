"""
MaxClass — conftest.py
Fixtures globais do Pytest para todos os testes da suíte.

Estratégia de banco de dados:
  - Usamos SQLite em memória (aiosqlite) para:
    ✅ Velocidade (sem I/O em disco)
    ✅ Isolamento total (sem sujar o PostgreSQL de dev)
    ✅ Sem necessidade de Docker rodando durante os testes

Problema de compatibilidade resolvido aqui:
  Os modelos de produção usam tipos PostgreSQL exclusivos:
    - JSONB  (dialeto PostgreSQL para JSON binário)
    - UUID   (dialeto PostgreSQL para UUIDs)
    - Enum nomeado (CREATE TYPE no PG)
  O SQLite não conhece nenhum desses. A solução é substituí-los
  antes do `create_all` usando o evento `before_create` do SQLAlchemy,
  sem modificar nada nos modelos de produção.
"""

import pytest_asyncio
from httpx import AsyncClient, ASGITransport
from sqlalchemy import JSON, String, Text, event
from sqlalchemy.engine import Engine
from sqlalchemy.ext.asyncio import (
    AsyncSession,
    create_async_engine,
    async_sessionmaker,
)

from app.main import app
from app.database import Base, get_db

# ── Banco de dados em memória para testes ─────────────────────────────────
TEST_DATABASE_URL = "sqlite+aiosqlite:///:memory:"


def _coerce_pg_types_for_sqlite(target, connection, **kwargs):
    """
    Listener do evento `before_create` do SQLAlchemy.
    Percorre todas as colunas das tabelas e substitui tipos
    exclusivos do PostgreSQL por equivalentes genéricos do SQLAlchemy.

    Por que aqui e não nos modelos?
    Alterar os modelos quebraria a produção. Aqui fazemos uma substituição
    temporária apenas para a sessão de testes, sem side-effects em prod.
    """
    from sqlalchemy.dialects.postgresql import UUID as PG_UUID, JSONB
    from sqlalchemy import Enum as SAEnum

    for table in Base.metadata.tables.values():
        for col in table.columns:
            # JSONB → JSON (suportado pelo SQLite via TEXT)
            if isinstance(col.type, JSONB):
                col.type = JSON()

            # UUID do dialect PostgreSQL → Uuid(as_uuid=True)
            elif isinstance(col.type, PG_UUID):
                from sqlalchemy.types import Uuid
                col.type = Uuid(as_uuid=True)

            # Enum nomeado (CREATE TYPE session_status...) → String
            # SQLite não suporta CREATE TYPE, mas aceita String.
            elif isinstance(col.type, SAEnum) and col.type.name is not None:
                col.type = String(64)


@pytest_asyncio.fixture(scope="session")
async def test_engine():
    """
    Cria o engine SQLite para toda a sessão de testes.
    Registra o listener que troca os tipos PG → SQLite antes do create_all.
    """
    # Importar os modelos para popular o metadata ANTES de registrar o evento
    import app.models.user    # noqa: F401
    import app.models.session  # noqa: F401

    engine = create_async_engine(
        TEST_DATABASE_URL,
        connect_args={"check_same_thread": False},
    )

    # Registra o listener para substituir tipos antes de criar as tabelas
    event.listen(Base.metadata, "before_create", _coerce_pg_types_for_sqlite)

    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    yield engine

    # Cleanup: remove tabelas e listeners
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.drop_all)

    event.remove(Base.metadata, "before_create", _coerce_pg_types_for_sqlite)
    await engine.dispose()


@pytest_asyncio.fixture(scope="session")
def session_factory(test_engine):
    """Cria a fábrica de sessões apontando para o banco de teste."""
    return async_sessionmaker(
        bind=test_engine,
        class_=AsyncSession,
        expire_on_commit=False,
    )


@pytest_asyncio.fixture()
async def db_session(session_factory):
    """
    Fornece uma sessão de banco de dados isolada por teste.
    Usa rollback ao fim de cada teste para garantir que os dados
    de um teste não vazem para o próximo.
    """
    async with session_factory() as session:
        yield session
        await session.rollback()


@pytest_asyncio.fixture()
async def async_client(db_session):
    """
    Fornece um cliente HTTP assíncrono (httpx.AsyncClient) apontando
    para o app FastAPI com o banco de dados de teste injetado via
    dependency_overrides do FastAPI.
    """
    async def override_get_db():
        yield db_session

    app.dependency_overrides[get_db] = override_get_db

    async with AsyncClient(
        transport=ASGITransport(app=app),
        base_url="http://test",
    ) as client:
        yield client

    app.dependency_overrides.clear()
