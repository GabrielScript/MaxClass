"""
MaxClass — Schemas Pydantic para validação de request/response.
Contrato formal entre o Flutter e o FastAPI.
"""

from datetime import datetime
from typing import Any, Optional
from uuid import UUID

from pydantic import BaseModel, Field


# ═══════════════════════════════════════════════════════════════════════════
# Session Schemas
# ═══════════════════════════════════════════════════════════════════════════

class SessionCreate(BaseModel):
    """Request: Flutter cria uma nova sessão de gravação."""
    title: Optional[str] = Field(None, max_length=512)
    description: Optional[str] = Field(None, max_length=5000)
    language: str = Field("pt", max_length=10)
    device_fcm_token: Optional[str] = Field(None, max_length=512)
    total_duration_ms: Optional[int] = Field(None, ge=0)
    directory_id: Optional[UUID] = None

class SessionResponse(BaseModel):
    """Response: Dados da sessão retornados ao Flutter."""
    id: UUID
    user_id: UUID
    title: Optional[str]
    status: str
    progress_pct: float
    current_step: Optional[str]
    directory_id: Optional[UUID] = None
    created_at: datetime
    updated_at: datetime
    completed_at: Optional[datetime]
    error_message: Optional[str]

    model_config = {"from_attributes": True}


# ═══════════════════════════════════════════════════════════════════════════
# Chunk Schemas
# ═══════════════════════════════════════════════════════════════════════════

class ChunkUploadRequest(BaseModel):
    """
    Request: Metadados do chunk a ser enviado.
    O Flutter solicita uma Presigned URL com esses dados.
    """
    chunk_index: int = Field(..., ge=0, description="Índice sequencial do chunk")
    absolute_start_ms: int = Field(..., ge=0, description="Início absoluto relativo ao Tempo Zero")
    absolute_end_ms: int = Field(..., ge=0, description="Fim absoluto relativo ao Tempo Zero (0 para arquivos anexados)")
    contains_speech: bool = Field(True, description="VAD detectou fala neste chunk?")
    size_bytes: int = Field(..., gt=0, description="Tamanho em bytes do chunk de áudio")
    content_type: str = Field("audio/wav", max_length=64, description="MIME type do arquivo de áudio")

class PresignedUrlResponse(BaseModel):
    """Response: URL pré-assinada para upload direto ao S3."""
    upload_url: str = Field(..., description="PUT URL pré-assinada (validade ~15min)")
    s3_key: str = Field(..., description="Chave S3 onde o chunk será armazenado")
    chunk_id: UUID
    expires_in_seconds: int = 900

class ChunkConfirmRequest(BaseModel):
    """Request: Flutter confirma que o chunk foi carregado com sucesso no S3."""
    chunk_id: UUID
    etag: Optional[str] = Field(None, max_length=256)  # ETag retornado pelo S3 após upload

class ChunkResponse(BaseModel):
    """Response: Estado de um chunk."""
    id: UUID
    chunk_index: int
    absolute_start_ms: int
    absolute_end_ms: int
    contains_speech: bool
    status: str
    size_bytes: int

    model_config = {"from_attributes": True}


# ═══════════════════════════════════════════════════════════════════════════
# Finalize Schema
# ═══════════════════════════════════════════════════════════════════════════

class FinalizeSessionRequest(BaseModel):
    """
    Request: Flutter sinaliza que todos os chunks foram enviados.
    Dispara o pipeline Celery.
    """
    total_chunks: int = Field(..., gt=0)
    total_duration_ms: int = Field(..., ge=0)

class FinalizeSessionResponse(BaseModel):
    """Response: Confirmação de enfileiramento no Celery."""
    session_id: UUID
    celery_task_id: str
    message: str = "Pipeline de processamento iniciado com sucesso."


# ═══════════════════════════════════════════════════════════════════════════
# Webhook Schema (RunPod → FastAPI)
# ═══════════════════════════════════════════════════════════════════════════

class RunPodWebhookPayload(BaseModel):
    """Payload recebido do RunPod quando a transcrição termina."""
    id: str  # RunPod job ID
    status: str  # "COMPLETED" | "FAILED"
    output: Optional[Any] = None  # Transcrição retornada
    error: Optional[str] = None


# ═══════════════════════════════════════════════════════════════════════════
# Report / Sync Schemas (Flutter puxa dados processados)
# ═══════════════════════════════════════════════════════════════════════════

class ReportSyncResponse(BaseModel):
    """
    Response: JSON leve para o Flutter consumir offline.
    Contém o resumo, flashcards e mapa mental.
    """
    session_id: UUID
    title: Optional[str]
    status: str
    report_markdown: Optional[str]
    structured_data: Optional[dict]
    mermaid_syntax: Optional[str]
    apkg_download_url: Optional[str]
    html_download_url: Optional[str]
    pdf_download_url: Optional[str]
    transcription_raw: Optional[str]
    created_at: datetime

    model_config = {"from_attributes": True}


# ═══════════════════════════════════════════════════════════════════════════
# WebSocket Status Schemas
# ═══════════════════════════════════════════════════════════════════════════

class WSStatusMessage(BaseModel):
    """Mensagem de status enviada via WebSocket ao Flutter."""
    session_id: str
    status: str
    current_step: str
    progress_pct: float
    message: Optional[str] = None
