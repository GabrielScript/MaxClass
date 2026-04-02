"""
MaxClass — Router de Upload de Chunks (Presigned URLs).
O Flutter NUNCA envia bytes para o FastAPI.
Fluxo: pedir URL → upload direto S3 → confirmar → finalizar sessão.
"""

import uuid

from celery import chain
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select, func
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.models.session import AudioSession, AudioChunk, ChunkStatus, SessionStatus
from app.models.user import User
from app.schemas.schemas import (
    ChunkUploadRequest,
    PresignedUrlResponse,
    ChunkConfirmRequest,
    FinalizeSessionRequest,
    FinalizeSessionResponse,
)
from app.services.auth import get_current_user
from app.services.storage import StorageService

router = APIRouter(prefix="/api/v1/sessions/{session_id}/upload", tags=["Upload"])


@router.post("/presign", response_model=PresignedUrlResponse)
async def request_presigned_url(
    session_id: uuid.UUID,
    payload: ChunkUploadRequest,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """
    Step 1: Flutter solicita uma Presigned URL para upload direto ao S3.
    O FastAPI gera a URL e registra o chunk como PENDING no banco.
    """
    # Verificar sessão
    result = await db.execute(
        select(AudioSession).where(AudioSession.id == session_id)
    )
    session = result.scalar_one_or_none()
    if not session:
        raise HTTPException(status_code=404, detail="Sessão não encontrada.")

    # Verificar propriedade da sessão
    if session.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Acesso negado.")

    # Gerar presigned URL
    storage = StorageService()
    upload_url, s3_key = storage.generate_upload_presigned_url(
        session_id=str(session_id),
        chunk_index=payload.chunk_index,
        content_type=payload.content_type,
    )

    # Registrar chunk no banco (PENDING)
    chunk = AudioChunk(
        session_id=session_id,
        chunk_index=payload.chunk_index,
        absolute_start_ms=payload.absolute_start_ms,
        absolute_end_ms=payload.absolute_end_ms,
        contains_speech=payload.contains_speech,
        gcs_key=s3_key,
        size_bytes=payload.size_bytes,
        status=ChunkStatus.PENDING,
    )
    db.add(chunk)

    # Atualizar status da sessão
    session.status = SessionStatus.UPLOADING
    await db.commit()
    await db.refresh(chunk)

    return PresignedUrlResponse(
        upload_url=upload_url,
        s3_key=s3_key,
        chunk_id=chunk.id,
        expires_in_seconds=900,
    )


@router.post("/confirm")
async def confirm_chunk_upload(
    session_id: uuid.UUID,
    payload: ChunkConfirmRequest,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """
    Step 2: Flutter confirma que o chunk foi carregado no S3 com sucesso.
    Marca o chunk como UPLOADED.
    """
    result = await db.execute(
        select(AudioChunk).where(AudioChunk.id == payload.chunk_id)
    )
    chunk = result.scalar_one_or_none()
    if not chunk:
        raise HTTPException(status_code=404, detail="Chunk não encontrado.")

    # Verificar propriedade via sessão do chunk
    session_result = await db.execute(
        select(AudioSession).where(AudioSession.id == chunk.session_id)
    )
    session = session_result.scalar_one_or_none()
    if not session or session.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Acesso negado.")

    chunk.status = ChunkStatus.UPLOADED
    await db.commit()

    return {"status": "confirmed", "chunk_id": str(payload.chunk_id)}


@router.post("/finalize", response_model=FinalizeSessionResponse)
async def finalize_upload(
    session_id: uuid.UUID,
    payload: FinalizeSessionRequest,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """
    Step 3: Flutter sinaliza que TODOS os chunks foram enviados.
    Valida totais e dispara a pipeline Celery (Task 1 → Task 2).
    Task 2 dispara RunPod com webhook; Task 3-5 são engatilhadas em sequência.
    """
    # Verificar sessão
    result = await db.execute(
        select(AudioSession).where(AudioSession.id == session_id)
    )
    session = result.scalar_one_or_none()
    if not session:
        raise HTTPException(status_code=404, detail="Sessão não encontrada.")

    # Verificar propriedade da sessão
    if session.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Acesso negado.")

    # Contar chunks confirmados
    count_result = await db.execute(
        select(func.count()).select_from(AudioChunk).where(
            AudioChunk.session_id == session_id,
            AudioChunk.status == ChunkStatus.UPLOADED,
        )
    )
    uploaded_count = count_result.scalar()

    if uploaded_count < payload.total_chunks:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Esperados {payload.total_chunks} chunks, mas {uploaded_count} confirmados.",
        )

    # Atualizar sessão
    session.status = SessionStatus.UPLOAD_COMPLETE
    session.total_duration_ms = payload.total_duration_ms
    await db.commit()

    # ── Disparar Pipeline Celery (chain completo 1→2→bridge→3→4→5) ──
    from app.workers.tasks import (
        task_preprocess_audio,
        task_transcribe,
        cloudrun_bridge_to_nlp,
        task_build_assets,
        task_notify_client,
    )

    pipeline = chain(
        task_preprocess_audio.s(str(session_id)),
        task_transcribe.s(),
        cloudrun_bridge_to_nlp.s(),
        task_build_assets.s(),
        task_notify_client.s(),
    )
    async_result = pipeline.apply_async()

    # Salvar Celery task ID
    session.celery_task_id = async_result.id
    await db.commit()

    return FinalizeSessionResponse(
        session_id=session_id,
        celery_task_id=async_result.id,
    )
