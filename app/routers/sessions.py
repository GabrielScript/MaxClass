"""
MaxClass — Router de Sessões de Áudio.
CRUD de sessões + gestão do ciclo de vida.
"""

import uuid
from typing import Optional
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.models.session import AudioSession, SessionStatus
from app.models.user import User
from app.schemas.schemas import SessionCreate, SessionResponse
from app.services.auth import get_current_user

router = APIRouter(prefix="/api/v1/sessions", tags=["Sessions"])


@router.post("/", response_model=SessionResponse, status_code=status.HTTP_201_CREATED)
async def create_session(
    payload: SessionCreate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """
    Cria uma nova sessão de gravação vinculada ao usuário autenticado.
    O Flutter chama isso ao iniciar a gravação de uma aula.
    """
    session = AudioSession(
        user_id=current_user.id,
        title=payload.title,
        description=payload.description,
        language=payload.language,
        device_fcm_token=payload.device_fcm_token,
        total_duration_ms=payload.total_duration_ms,
        directory_id=payload.directory_id,
        status=SessionStatus.CREATED,
    )
    db.add(session)
    await db.commit()
    await db.refresh(session)
    return session


@router.get("/{session_id}", response_model=SessionResponse)
async def get_session(
    session_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Retorna o status atual de uma sessão — apenas se pertencer ao usuário autenticado."""
    result = await db.execute(
        select(AudioSession).where(
            AudioSession.id == session_id,
            AudioSession.user_id == current_user.id,
        )
    )
    session = result.scalar_one_or_none()
    if not session:
        raise HTTPException(status_code=404, detail="Sessão não encontrada.")
    return session


@router.delete("/{session_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_session(
    session_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Deleta uma sessao e todos os recursos associados (chunks, reports)."""
    result = await db.execute(
        select(AudioSession).where(
            AudioSession.id == session_id,
            AudioSession.user_id == current_user.id,
        )
    )
    session = result.scalar_one_or_none()
    if not session:
        raise HTTPException(status_code=404, detail="Sessao nao encontrada.")

    await db.delete(session)
    await db.commit()


@router.get("/")
async def list_sessions(
    limit: int = 20,
    offset: int = 0,
    status_filter: Optional[str] = None,
    directory_id: Optional[UUID] = None,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """
    Lista sessoes do usuario autenticado com paginacao.
    Retorna items + total + has_more para o Flutter implementar infinite scroll.
    """
    from sqlalchemy import func

    query = select(AudioSession).where(AudioSession.user_id == current_user.id)

    if status_filter:
        query = query.where(AudioSession.status == status_filter)

    if directory_id:
        query = query.where(AudioSession.directory_id == directory_id)

    # Count total
    count_query = select(func.count()).select_from(
        query.subquery()
    )
    total_result = await db.execute(count_query)
    total = total_result.scalar() or 0

    # Fetch page
    result = await db.execute(
        query.order_by(AudioSession.created_at.desc())
        .offset(offset)
        .limit(limit)
    )
    items = result.scalars().all()

    return {
        "items": [SessionResponse.model_validate(s) for s in items],
        "total": total,
        "offset": offset,
        "limit": limit,
        "has_more": (offset + limit) < total,
    }
