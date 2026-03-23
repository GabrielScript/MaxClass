"""
MaxClass — Router de Diretorios (topicos/disciplinas).
CRUD completo + arvore hierarquica.
"""

import uuid
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select, func
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.database import get_db
from app.models.directory import Directory
from app.models.session import AudioSession
from app.models.user import User
from app.schemas.directory_schemas import (
    DirectoryCreate,
    DirectoryResponse,
    DirectoryTreeNode,
    DirectoryUpdate,
)
from app.schemas.schemas import SessionResponse
from app.services.auth import get_current_user

router = APIRouter(prefix="/api/v1/directories", tags=["Directories"])


@router.post("/", response_model=DirectoryResponse, status_code=status.HTTP_201_CREATED)
async def create_directory(
    payload: DirectoryCreate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Cria um novo diretorio (topico/disciplina). Aceita parent_id para sub-diretorios."""
    # Validar parent_id pertence ao usuario
    if payload.parent_id:
        result = await db.execute(
            select(Directory).where(
                Directory.id == payload.parent_id,
                Directory.user_id == current_user.id,
            )
        )
        if not result.scalar_one_or_none():
            raise HTTPException(status_code=404, detail="Diretorio pai nao encontrado.")

    directory = Directory(
        user_id=current_user.id,
        parent_id=payload.parent_id,
        name=payload.name,
        icon=payload.icon,
    )
    db.add(directory)
    await db.commit()
    await db.refresh(directory)
    return directory


@router.get("/", response_model=list[DirectoryResponse])
async def list_directories(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Lista todos os diretorios do usuario (flat list)."""
    result = await db.execute(
        select(Directory)
        .where(Directory.user_id == current_user.id)
        .order_by(Directory.sort_order, Directory.name)
    )
    return result.scalars().all()


@router.get("/tree", response_model=list[DirectoryTreeNode])
async def get_directory_tree(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Retorna a arvore completa de diretorios do usuario com contagem de sessoes."""
    # Buscar todos os diretorios
    result = await db.execute(
        select(Directory)
        .where(Directory.user_id == current_user.id)
        .order_by(Directory.sort_order, Directory.name)
    )
    directories = result.scalars().all()

    # Contar sessoes por diretorio
    count_result = await db.execute(
        select(AudioSession.directory_id, func.count(AudioSession.id))
        .where(
            AudioSession.user_id == current_user.id,
            AudioSession.directory_id.isnot(None),
        )
        .group_by(AudioSession.directory_id)
    )
    session_counts = dict(count_result.all())

    # Construir arvore em Python
    nodes = {}
    for d in directories:
        nodes[d.id] = DirectoryTreeNode(
            id=d.id,
            name=d.name,
            icon=d.icon,
            parent_id=d.parent_id,
            sort_order=d.sort_order,
            session_count=session_counts.get(d.id, 0),
            children=[],
        )

    roots = []
    for node in nodes.values():
        if node.parent_id and node.parent_id in nodes:
            nodes[node.parent_id].children.append(node)
        else:
            roots.append(node)

    return roots


@router.get("/{directory_id}", response_model=DirectoryResponse)
async def get_directory(
    directory_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Retorna um diretorio especifico."""
    result = await db.execute(
        select(Directory).where(
            Directory.id == directory_id,
            Directory.user_id == current_user.id,
        )
    )
    directory = result.scalar_one_or_none()
    if not directory:
        raise HTTPException(status_code=404, detail="Diretorio nao encontrado.")
    return directory


@router.put("/{directory_id}", response_model=DirectoryResponse)
async def update_directory(
    directory_id: uuid.UUID,
    payload: DirectoryUpdate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Atualiza nome, icone, parent ou sort_order de um diretorio."""
    result = await db.execute(
        select(Directory).where(
            Directory.id == directory_id,
            Directory.user_id == current_user.id,
        )
    )
    directory = result.scalar_one_or_none()
    if not directory:
        raise HTTPException(status_code=404, detail="Diretorio nao encontrado.")

    if payload.parent_id is not None:
        # Impedir ciclos: nao pode ser pai de si mesmo
        if payload.parent_id == directory_id:
            raise HTTPException(status_code=400, detail="Um diretorio nao pode ser pai de si mesmo.")
        # Validar parent pertence ao usuario
        parent_result = await db.execute(
            select(Directory).where(
                Directory.id == payload.parent_id,
                Directory.user_id == current_user.id,
            )
        )
        if not parent_result.scalar_one_or_none():
            raise HTTPException(status_code=404, detail="Diretorio pai nao encontrado.")
        directory.parent_id = payload.parent_id

    if payload.name is not None:
        directory.name = payload.name
    if payload.icon is not None:
        directory.icon = payload.icon
    if payload.sort_order is not None:
        directory.sort_order = payload.sort_order

    await db.commit()
    await db.refresh(directory)
    return directory


@router.delete("/{directory_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_directory(
    directory_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Deleta um diretorio. Sub-diretorios sao deletados em cascata. Sessoes ficam sem diretorio."""
    result = await db.execute(
        select(Directory).where(
            Directory.id == directory_id,
            Directory.user_id == current_user.id,
        )
    )
    directory = result.scalar_one_or_none()
    if not directory:
        raise HTTPException(status_code=404, detail="Diretorio nao encontrado.")

    await db.delete(directory)
    await db.commit()


@router.get("/{directory_id}/sessions")
async def list_directory_sessions(
    directory_id: uuid.UUID,
    limit: int = 50,
    offset: int = 0,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Lista sessoes dentro de um diretorio especifico."""
    # Verificar que o diretorio pertence ao usuario
    dir_result = await db.execute(
        select(Directory).where(
            Directory.id == directory_id,
            Directory.user_id == current_user.id,
        )
    )
    if not dir_result.scalar_one_or_none():
        raise HTTPException(status_code=404, detail="Diretorio nao encontrado.")

    query = (
        select(AudioSession)
        .where(
            AudioSession.user_id == current_user.id,
            AudioSession.directory_id == directory_id,
        )
    )

    count_result = await db.execute(
        select(func.count()).select_from(query.subquery())
    )
    total = count_result.scalar() or 0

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
