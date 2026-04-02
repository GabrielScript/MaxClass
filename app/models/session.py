"""
MaxClass — Modelos ORM para sessões de áudio, chunks e relatórios processados.
"""

import uuid
from datetime import datetime
from enum import Enum as PyEnum

from sqlalchemy import (
    Column,
    DateTime,
    Enum,
    Float,
    ForeignKey,
    Integer,
    String,
    Text,
    Boolean,
    BigInteger,
)
from sqlalchemy.dialects.postgresql import UUID, JSONB
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func

# Import User para habilitar o FK — importado aqui para evitar ciclos
import app.models.user  # noqa: F401

from app.database import Base


# ═══════════════════════════════════════════════════════════════════════════
# Enums
# ═══════════════════════════════════════════════════════════════════════════

class SessionStatus(str, PyEnum):
    """Estado da sessão de áudio ao longo do pipeline."""
    CREATED = "created"
    UPLOADING = "uploading"
    UPLOAD_COMPLETE = "upload_complete"
    PREPROCESSING = "preprocessing"
    TRANSCRIBING = "transcribing"
    SUMMARIZING = "summarizing"
    BUILDING_ASSETS = "building_assets"
    NOTIFYING = "notifying"
    COMPLETED = "completed"
    FAILED = "failed"


class ChunkStatus(str, PyEnum):
    """Estado de um chunk individual de áudio."""
    PENDING = "pending"
    UPLOADED = "uploaded"
    FAILED = "failed"


# ═══════════════════════════════════════════════════════════════════════════
# AudioSession — Representa uma aula/palestra/reunião gravada
# ═══════════════════════════════════════════════════════════════════════════

class AudioSession(Base):
    __tablename__ = "audio_sessions"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)

    # Metadata da aula
    title = Column(String(512), nullable=True)
    description = Column(Text, nullable=True)
    language = Column(String(10), default="pt")

    # Status do pipeline
    status = Column(
        Enum(SessionStatus, name="session_status"),
        default=SessionStatus.CREATED,
        nullable=False,
        index=True,
    )
    current_step = Column(String(128), nullable=True)
    progress_pct = Column(Float, default=0.0)
    error_message = Column(Text, nullable=True)

    # Diretorio (topico/disciplina) ao qual a sessao pertence
    directory_id = Column(
        UUID(as_uuid=True),
        ForeignKey("directories.id", ondelete="SET NULL"),
        nullable=True,
        index=True,
    )

    # Caminhos no GCS — chave do áudio final reassemblado e do áudio processado
    raw_audio_gcs_key = Column(String(1024), nullable=True)
    enhanced_audio_gcs_key = Column(String(1024), nullable=True)

    # Celery task IDs para rastreamento
    celery_task_id = Column(String(256), nullable=True)
    runpod_job_id = Column(String(256), nullable=True)

    # Token do device para push notification (FCM)
    device_fcm_token = Column(String(512), nullable=True)

    # Duração total da aula informada pelo Device (Tempo Zero reference)
    total_duration_ms = Column(BigInteger, nullable=True)

    # Timestamps
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now(),
    )
    completed_at = Column(DateTime(timezone=True), nullable=True)

    # Relationships
    chunks = relationship("AudioChunk", back_populates="session", cascade="all, delete-orphan")
    report = relationship("ProcessedReport", back_populates="session", uselist=False, cascade="all, delete-orphan")
    user = relationship("User", back_populates="sessions")
    directory = relationship("Directory", back_populates="sessions")

    def __repr__(self):
        return f"<AudioSession {self.id} [{self.status}]>"


# ═══════════════════════════════════════════════════════════════════════════
# AudioChunk — Um pedaço de áudio enviado pelo mobile (5-10MB)
# ═══════════════════════════════════════════════════════════════════════════

class AudioChunk(Base):
    __tablename__ = "audio_chunks"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    session_id = Column(
        UUID(as_uuid=True),
        ForeignKey("audio_sessions.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )

    # Posição do chunk dentro da sessão
    chunk_index = Column(Integer, nullable=False)

    # ── VAD Timestamp Alignment ────────────────────────────────────────
    # Tempos absolutos relativos ao "Tempo Zero" da aula no device.
    # Essencial para SRT timeline → Real-world time matching.
    absolute_start_ms = Column(BigInteger, nullable=False, default=0)
    absolute_end_ms = Column(BigInteger, nullable=False, default=0)
    contains_speech = Column(Boolean, default=True)

    # GCS key do chunk individual
    gcs_key = Column(String(1024), nullable=False)
    size_bytes = Column(BigInteger, default=0)

    # Status
    status = Column(
        Enum(ChunkStatus, name="chunk_status"),
        default=ChunkStatus.PENDING,
        nullable=False,
    )

    # Timestamps
    uploaded_at = Column(DateTime(timezone=True), server_default=func.now())

    # Relationship
    session = relationship("AudioSession", back_populates="chunks")

    def __repr__(self):
        return f"<AudioChunk {self.chunk_index} of session {self.session_id}>"


# ═══════════════════════════════════════════════════════════════════════════
# ProcessedReport — Resultado final do pipeline (transcrição + resumo + assets)
# ═══════════════════════════════════════════════════════════════════════════

class ProcessedReport(Base):
    __tablename__ = "processed_reports"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    session_id = Column(
        UUID(as_uuid=True),
        ForeignKey("audio_sessions.id", ondelete="CASCADE"),
        nullable=False,
        unique=True,
        index=True,
    )

    # ── Transcrição ────────────────────────────────────────────────────
    transcription_raw = Column(Text, nullable=True)
    transcription_srt = Column(Text, nullable=True)  # SRT com timestamps corrigidos (VAD-aligned)

    # ── Relatórios do DeepSeek ─────────────────────────────────────────
    report_markdown = Column(Text, nullable=True)
    report_html_s3_key = Column(String(1024), nullable=True)
    report_pdf_s3_key = Column(String(1024), nullable=True)

    # ── JSON Estruturado (para consumo pelo Flutter) ──────────────────
    # Contém: {summary, topics, questions, flashcards, mindmap_mermaid}
    structured_data = Column(JSONB, nullable=True)

    # ── Assets gerados ────────────────────────────────────────────────
    apkg_s3_key = Column(String(1024), nullable=True)  # Flashcards Anki
    mermaid_syntax = Column(Text, nullable=True)  # Mermaid.js graph source

    # ── Metadados de processamento ────────────────────────────────────
    transcription_duration_s = Column(Float, nullable=True)
    nlp_duration_s = Column(Float, nullable=True)
    total_pipeline_duration_s = Column(Float, nullable=True)
    whisper_model_used = Column(String(64), default="large-v3-turbo")
    deepseek_model_used = Column(String(64), default="deepseek-chat")

    # Timestamps
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    # Relationship
    session = relationship("AudioSession", back_populates="report")

    def __repr__(self):
        return f"<ProcessedReport for session {self.session_id}>"
