"""
MaxClass — Pipeline de 5 Tasks do Celery (Chain Assíncrona).

Arquitetura refinada:
  Task 1: Preprocess (download chunks S3 → reassemble → enhance → re-upload)
  Task 2: Fire RunPod (dispara job com webhook callback → worker liberado)
  -- (RunPod finaliza) → webhook no FastAPI enfileira Task 3 --
  Task 3: NLP Report (DeepSeek → Markdown + JSON estruturado)
  Task 4: Build Assets (.apkg + Mermaid.js + HTML/PDF)
  Task 5: Notify (FCM push + WebSocket broadcast)

A Task 2 NÃO faz polling. Ela dispara e retorna. A Task 3 é engatilhada
pelo webhook da RunPod (ver routers/webhooks.py).
"""

import os
import time
import logging
import tempfile
import subprocess
from datetime import datetime

import httpx
from sqlalchemy import create_engine
from sqlalchemy.orm import Session as SyncSession

from app.workers.celery_app import celery_app
from app.config import get_settings

logger = logging.getLogger(__name__)
settings = get_settings()

# ── Engine síncrona singleton (reutilizada por todas as tasks) ──────────
_sync_engine = create_engine(
    settings.DATABASE_URL.replace("+asyncpg", "+psycopg2"),
    pool_size=5,
    max_overflow=10,
    pool_pre_ping=True,
)


# ═══════════════════════════════════════════════════════════════════════════
# Helpers de Status (atualiza DB + broadcast WebSocket)
# ═══════════════════════════════════════════════════════════════════════════

def _update_session_status(session_id: str, status: str, step: str, progress: float, error: str = None):
    """
    Atualiza o status da sessão no PostgreSQL de forma síncrona (dentro do Celery).
    Usa SQLAlchemy sync para evitar complexidade desnecessária.
    """
    from sqlalchemy import update
    from app.models.session import AudioSession, SessionStatus

    with SyncSession(_sync_engine) as db:
        db.execute(
            update(AudioSession)
            .where(AudioSession.id == session_id)
            .values(
                status=status,
                current_step=step,
                progress_pct=progress,
                error_message=error,
                updated_at=datetime.utcnow(),
            )
        )
        db.commit()

    # Broadcast WebSocket via Redis pub/sub
    try:
        import redis
        import json
        r = redis.Redis.from_url(settings.CELERY_BROKER_URL)
        r.publish(
            f"session:{session_id}",
            json.dumps({
                "session_id": session_id,
                "status": status,
                "current_step": step,
                "progress_pct": progress,
                "message": error or step,
            }),
        )
    except Exception as e:
        logger.warning(f"Falha no broadcast WebSocket: {e}")


# ═══════════════════════════════════════════════════════════════════════════
# SRT Generator Helper
# ═══════════════════════════════════════════════════════════════════════════

def _generate_srt_from_text(text: str, words_per_segment: int = 15) -> str:
    """
    Gera legendas SRT a partir de texto plano.
    Divide o texto em segmentos de ~15 palavras com timestamps estimados.
    Se o texto ja contem timestamps (JSON de segmentos Whisper), usa-os diretamente.
    """
    import json

    # Tentar parsear como JSON de segmentos Whisper
    try:
        data = json.loads(text) if text.strip().startswith(('[', '{')) else None
        if data and isinstance(data, list):
            srt_lines = []
            for i, seg in enumerate(data, 1):
                start = seg.get("start", 0)
                end = seg.get("end", start + 3)
                content = seg.get("text", "").strip()
                if content:
                    srt_lines.append(f"{i}")
                    srt_lines.append(f"{_format_srt_time(start)} --> {_format_srt_time(end)}")
                    srt_lines.append(content)
                    srt_lines.append("")
            return "\n".join(srt_lines)
    except (json.JSONDecodeError, TypeError):
        pass

    # Fallback: dividir texto plano em segmentos estimados
    words = text.split()
    if not words:
        return ""

    srt_lines = []
    segment_idx = 1
    avg_words_per_sec = 2.5  # ~150 palavras por minuto
    current_time = 0.0

    for i in range(0, len(words), words_per_segment):
        chunk = " ".join(words[i:i + words_per_segment])
        duration = len(chunk.split()) / avg_words_per_sec
        start = current_time
        end = current_time + duration

        srt_lines.append(f"{segment_idx}")
        srt_lines.append(f"{_format_srt_time(start)} --> {_format_srt_time(end)}")
        srt_lines.append(chunk)
        srt_lines.append("")

        current_time = end
        segment_idx += 1

    return "\n".join(srt_lines)


def _format_srt_time(seconds: float) -> str:
    """Formata segundos para o formato SRT: HH:MM:SS,mmm"""
    hours = int(seconds // 3600)
    minutes = int((seconds % 3600) // 60)
    secs = int(seconds % 60)
    millis = int((seconds % 1) * 1000)
    return f"{hours:02d}:{minutes:02d}:{secs:02d},{millis:03d}"


# ═══════════════════════════════════════════════════════════════════════════
# TASK 1: Preprocessamento de Audio
# ═══════════════════════════════════════════════════════════════════════════

@celery_app.task(
    bind=True,
    name="app.workers.tasks.task_preprocess_audio",
    max_retries=2,
    default_retry_delay=30,
    soft_time_limit=300,
    time_limit=360,
)
def task_preprocess_audio(self, session_id: str) -> dict:
    """
    1. Baixa todos os chunks do S3
    2. Reassembla em um arquivo WAV único (ordenado por chunk_index)
    3. Aplica AudioEnhancerService (filtro + noise reduction + normalize)
    4. Re-upload do áudio master processado ao S3
    """
    _update_session_status(session_id, "preprocessing", "Baixando chunks do S3...", 5.0)

    try:
        from app.services.storage import StorageService
        from app.services.audio_enhancer import AudioEnhancerService

        storage = StorageService()
        enhancer = AudioEnhancerService()

        # 1. Listar e baixar chunks
        chunk_keys = storage.list_chunk_keys(session_id)
        if not chunk_keys:
            raise ValueError(f"Nenhum chunk encontrado para sessão {session_id}.")

        _update_session_status(session_id, "preprocessing", f"Baixando {len(chunk_keys)} chunks...", 10.0)

        with tempfile.TemporaryDirectory(prefix="maxclass_") as tmpdir:
            chunk_files = []
            for i, key in enumerate(chunk_keys):
                local = os.path.join(tmpdir, f"chunk_{i:04d}.wav")
                storage.download_file(key, local)
                chunk_files.append(local)

            _update_session_status(session_id, "preprocessing", "Reassemblando áudio...", 25.0)

            # 2. Reassemblar com FFmpeg (concatenação sem re-encoding)
            concat_list = os.path.join(tmpdir, "concat_list.txt")
            with open(concat_list, "w") as f:
                for cf in chunk_files:
                    f.write(f"file '{cf}'\n")

            raw_audio = os.path.join(tmpdir, "raw_full.wav")
            subprocess.run(
                [
                    "ffmpeg", "-y",
                    "-f", "concat",
                    "-safe", "0",
                    "-i", concat_list,
                    "-c", "copy",
                    raw_audio,
                ],
                check=True,
                capture_output=True,
            )

            _update_session_status(session_id, "preprocessing", "Aplicando filtros de áudio...", 40.0)

            # 3. Enhancement
            enhanced_audio = enhancer.enhance(raw_audio)

            _update_session_status(session_id, "preprocessing", "Enviando áudio processado ao S3...", 55.0)

            # 4. Upload do master processado
            master_key = f"sessions/{session_id}/master_enhanced.wav"
            storage.upload_file(enhanced_audio, master_key, content_type="audio/wav")

            # Gerar URL pública temporária para o RunPod baixar
            download_url = storage.generate_download_presigned_url(master_key, expires_in=7200)

            _update_session_status(session_id, "preprocessing", "Preprocessamento concluído.", 60.0)

            logger.info(f"Task 1 concluída: {master_key}")
            return {
                "session_id": session_id,
                "master_s3_key": master_key,
                "audio_download_url": download_url,
            }

    except Exception as exc:
        _update_session_status(session_id, "failed", f"Erro no preprocessamento: {exc}", 0.0, str(exc))
        raise self.retry(exc=exc)


# ═══════════════════════════════════════════════════════════════════════════
# TASK 2: Disparo RunPod (Webhook, NÃO Polling)
# ═══════════════════════════════════════════════════════════════════════════

@celery_app.task(
    bind=True,
    name="app.workers.tasks.task_fire_runpod",
    max_retries=3,
    default_retry_delay=60,
    soft_time_limit=60,
    time_limit=90,
)
def task_fire_runpod(self, preprocess_result: dict) -> dict:
    """
    Dispara o job de transcrição na RunPod Serverless com webhook callback.
    NÃO faz polling. O worker é liberado imediatamente.
    Quando a RunPod terminar, ela faz POST no FastAPI webhook,
    que por sua vez enfileira Task 3.
    """
    session_id = preprocess_result["session_id"]
    audio_url = preprocess_result["audio_download_url"]

    _update_session_status(session_id, "transcribing", "Enviando para GPU (RunPod)...", 65.0)

    try:
        # URL de webhook que a RunPod chamará ao finalizar
        webhook_url = f"{settings.WEBHOOK_BASE_URL}/api/v1/webhooks/runpod/{session_id}"
        if settings.RUNPOD_WEBHOOK_SECRET:
            webhook_url += f"?token={settings.RUNPOD_WEBHOOK_SECRET}"

        response = httpx.post(
            f"https://api.runpod.ai/v2/{settings.RUNPOD_ENDPOINT_ID}/run",
            headers={
                "Content-Type": "application/json",
                "Authorization": f"Bearer {settings.RUNPOD_API_KEY}",
            },
            json={
                "input": {
                    "audio": audio_url,
                    "model": "large-v3",
                    "transcription": "plain text",
                    "translate": False,
                    "beam_size": 5,
                    "language": "pt",
                },
                "webhook": webhook_url,
            },
            timeout=30.0,
        )
        response.raise_for_status()
        job_data = response.json()
        job_id = job_data.get("id")

        # Salvar o RunPod job ID na sessão
        from sqlalchemy import update
        from app.models.session import AudioSession

        with SyncSession(_sync_engine) as db:
            db.execute(
                update(AudioSession)
                .where(AudioSession.id == session_id)
                .values(runpod_job_id=job_id)
            )
            db.commit()

        _update_session_status(
            session_id, "transcribing",
            f"Job RunPod disparado (ID: {job_id}). Aguardando GPU...", 68.0
        )

        logger.info(f"Task 2 concluída: job {job_id} disparado. Worker liberado.")
        return {
            "session_id": session_id,
            "runpod_job_id": job_id,
            "master_s3_key": preprocess_result["master_s3_key"],
        }

    except Exception as exc:
        _update_session_status(session_id, "failed", f"Erro ao disparar RunPod: {exc}", 0.0, str(exc))
        raise self.retry(exc=exc)


# ═══════════════════════════════════════════════════════════════════════════
# TASK 3: NLP Report (Engatilhada pelo webhook da RunPod)
# ═══════════════════════════════════════════════════════════════════════════

@celery_app.task(
    bind=True,
    name="app.workers.tasks.task_nlp_report",
    max_retries=2,
    default_retry_delay=30,
    soft_time_limit=180,
    time_limit=240,
)
def task_nlp_report(self, session_id: str, transcription_text: str) -> dict:
    """
    Recebe a transcrição bruta e:
    1. Gera relatório Markdown detalhado via DeepSeek
    2. Gera JSON estruturado (flashcards, mindmap, spaced_repetition)
    3. Persiste no ProcessedReport
    """
    _update_session_status(session_id, "summarizing", "Gerando relatório via DeepSeek...", 72.0)

    try:
        from app.services.deepseek_summarizer import DeepSeekSummarizerService

        summarizer = DeepSeekSummarizerService()

        # 1. Relatório Markdown
        _update_session_status(session_id, "summarizing", "Gerando relatório detalhado...", 75.0)
        report_md = summarizer.generate_full_report(transcription_text)

        # 2. JSON estruturado
        _update_session_status(session_id, "summarizing", "Extraindo flashcards e mapa mental...", 82.0)
        structured = summarizer.generate_structured_json(transcription_text)

        # 2.5. Gerar SRT a partir dos segmentos (se disponiveis no structured)
        srt_text = _generate_srt_from_text(transcription_text)

        # 3. Persistir no banco
        from app.models.session import ProcessedReport

        with SyncSession(_sync_engine) as db:
            report = ProcessedReport(
                session_id=session_id,
                transcription_raw=transcription_text,
                transcription_srt=srt_text,
                report_markdown=report_md,
                structured_data=structured,
            )
            db.add(report)
            db.commit()

        _update_session_status(session_id, "summarizing", "Relatório NLP concluído.", 85.0)

        logger.info(f"Task 3 concluída para sessão {session_id}")
        return {
            "session_id": session_id,
            "report_markdown_length": len(report_md),
            "flashcards_count": len(structured.get("flashcards", [])),
            "structured_data": structured,
        }

    except Exception as exc:
        _update_session_status(session_id, "failed", f"Erro no NLP: {exc}", 0.0, str(exc))
        raise self.retry(exc=exc)


# ═══════════════════════════════════════════════════════════════════════════
# TASK 4: Build Assets (.apkg + Mermaid + HTML/PDF)
# ═══════════════════════════════════════════════════════════════════════════

@celery_app.task(
    bind=True,
    name="app.workers.tasks.task_build_assets",
    max_retries=2,
    default_retry_delay=30,
    soft_time_limit=120,
    time_limit=180,
)
def task_build_assets(self, nlp_result: dict) -> dict:
    """
    Consome o JSON estruturado e gera:
    1. Pacote .apkg (Anki flashcards)
    2. Sintaxe Mermaid.js validada
    3. HTML report com MathJax
    Todos os assets são re-uploaded ao S3.
    """
    session_id = nlp_result["session_id"]
    structured_data = nlp_result.get("structured_data", {})

    _update_session_status(session_id, "building_assets", "Gerando flashcards Anki...", 88.0)

    try:
        from app.services.flashcard_generator import FlashcardGeneratorService
        from app.services.mindmap_generator import MindmapGeneratorService
        from app.services.storage import StorageService

        storage = StorageService()
        asset_paths = {}

        with tempfile.TemporaryDirectory(prefix="maxclass_assets_") as tmpdir:

            # 1. APKG (Flashcards Anki)
            apkg_path = os.path.join(tmpdir, "flashcards.apkg")
            fc_gen = FlashcardGeneratorService()
            result = fc_gen.generate_apkg(structured_data, apkg_path)
            if result:
                apkg_key = f"sessions/{session_id}/assets/flashcards.apkg"
                storage.upload_file(apkg_path, apkg_key, "application/octet-stream")
                asset_paths["apkg_s3_key"] = apkg_key

            _update_session_status(session_id, "building_assets", "Gerando mapa mental...", 92.0)

            # 2. Mermaid.js
            mm_gen = MindmapGeneratorService()
            mermaid_syntax = mm_gen.extract_and_validate(structured_data)

            # 3. HTML preview do mapa mental
            html_preview = mm_gen.generate_html_preview(mermaid_syntax)
            html_path = os.path.join(tmpdir, "mindmap.html")
            with open(html_path, "w", encoding="utf-8") as f:
                f.write(html_preview)
            mm_key = f"sessions/{session_id}/assets/mindmap.html"
            storage.upload_file(html_path, mm_key, "text/html")
            asset_paths["mindmap_html_key"] = mm_key

            _update_session_status(session_id, "building_assets", "Assets gerados.", 95.0)

        # 4. Atualizar report no banco com assets
        from sqlalchemy import update
        from app.models.session import ProcessedReport

        with SyncSession(_sync_engine) as db:
            updates = {"mermaid_syntax": mermaid_syntax}
            if "apkg_s3_key" in asset_paths:
                updates["apkg_s3_key"] = asset_paths["apkg_s3_key"]
            db.execute(
                update(ProcessedReport)
                .where(ProcessedReport.session_id == session_id)
                .values(**updates)
            )
            db.commit()

        logger.info(f"Task 4 concluída: assets gerados para sessão {session_id}")
        return {
            "session_id": session_id,
            "assets": asset_paths,
            "mermaid_syntax": mermaid_syntax[:200],
        }

    except Exception as exc:
        _update_session_status(session_id, "failed", f"Erro na geração de assets: {exc}", 0.0, str(exc))
        raise self.retry(exc=exc)


# ═══════════════════════════════════════════════════════════════════════════
# TASK 5: Notificação (FCM Push + WebSocket Broadcast)
# ═══════════════════════════════════════════════════════════════════════════

@celery_app.task(
    bind=True,
    name="app.workers.tasks.task_notify_client",
    max_retries=3,
    default_retry_delay=10,
    soft_time_limit=30,
    time_limit=60,
)
def task_notify_client(self, asset_result: dict) -> dict:
    """
    Dispara FCM push notification e marca a sessão como COMPLETED.
    """
    session_id = asset_result["session_id"]

    _update_session_status(session_id, "notifying", "Enviando notificação...", 98.0)

    try:
        from app.services.notification import NotificationService

        # Buscar FCM token da sessão
        from sqlalchemy import select, update
        from app.models.session import AudioSession, SessionStatus

        with SyncSession(_sync_engine) as db:
            session = db.execute(
                select(AudioSession).where(AudioSession.id == session_id)
            ).scalar_one_or_none()

            if session and session.device_fcm_token:
                notifier = NotificationService()
                title_msg = session.title or "Sua aula"
                notifier.send_processing_complete(
                    device_token=session.device_fcm_token,
                    session_id=str(session_id),
                    body=f"📚 '{title_msg}' está pronta! Flashcards e mapa mental disponíveis.",
                )

            # Marcar como concluído
            db.execute(
                update(AudioSession)
                .where(AudioSession.id == session_id)
                .values(
                    status=SessionStatus.COMPLETED,
                    current_step="Processamento concluído!",
                    progress_pct=100.0,
                    completed_at=datetime.utcnow(),
                )
            )
            db.commit()

        # Broadcast final via WebSocket
        _update_session_status(session_id, "completed", "Processamento concluído! 🎉", 100.0)

        logger.info(f"Task 5 concluída: sessão {session_id} finalizada com sucesso.")
        return {"session_id": session_id, "status": "completed"}

    except Exception as exc:
        logger.error(f"Erro na notificação (não-crítico): {exc}")
        # Notificação é best-effort, não falha o pipeline inteiro
        _update_session_status(session_id, "completed", "Concluído (notificação falhou).", 100.0)
        return {"session_id": session_id, "status": "completed_with_notification_error"}
