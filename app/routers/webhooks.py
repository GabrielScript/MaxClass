"""
MaxClass — Webhook Endpoint (RunPod → FastAPI).
Quando a RunPod finaliza a transcrição GPU, ela faz POST aqui.
Este endpoint enfileira Tasks 3→4→5 no Celery.
"""

import hmac
import hashlib
import logging

from celery import chain
from fastapi import APIRouter, HTTPException, Request, Query

from app.config import get_settings
from app.schemas.schemas import RunPodWebhookPayload

logger = logging.getLogger(__name__)
settings = get_settings()

router = APIRouter(prefix="/api/v1/webhooks", tags=["Webhooks"])


@router.post("/runpod/{session_id}")
async def runpod_webhook(
    session_id: str,
    request: Request,
    token: str = Query(default=""),
):
    """
    Callback da RunPod Serverless.
    Recebe o resultado da transcricao e engatilha Tasks 3->4->5.
    Valida via token direto (query param) e HMAC do body.
    """
    # Validacao 1: Token direto (backward compatible)
    if settings.RUNPOD_WEBHOOK_SECRET:
        # Validacao 2: HMAC do body (mais seguro)
        body_bytes = await request.body()
        x_signature = request.headers.get("x-webhook-signature", "")

        if x_signature:
            expected = hmac.new(
                settings.RUNPOD_WEBHOOK_SECRET.encode(),
                body_bytes,
                hashlib.sha256,
            ).hexdigest()
            if not hmac.compare_digest(x_signature, expected):
                logger.warning(f"Webhook HMAC invalido para sessao {session_id}")
                raise HTTPException(status_code=401, detail="HMAC de webhook invalido.")
        elif not hmac.compare_digest(token, settings.RUNPOD_WEBHOOK_SECRET):
            logger.warning(f"Webhook rejeitado para sessao {session_id}: token invalido")
            raise HTTPException(status_code=401, detail="Token de webhook invalido.")

    body = await request.json()
    logger.info(f"Webhook RunPod recebido para sessão {session_id}: status={body.get('status')}")

    status_val = body.get("status", "")

    if status_val == "COMPLETED":
        output = body.get("output", {})

        # Extrair transcrição do output da RunPod
        transcription_text = ""
        if isinstance(output, dict):
            transcription_text = output.get("transcription", "") or output.get("text", "")
        elif isinstance(output, str):
            transcription_text = output

        if not transcription_text:
            logger.error(f"Webhook RunPod sem transcrição para sessão {session_id}")
            raise HTTPException(status_code=400, detail="Output sem transcrição.")

        # ── Enfileirar Tasks 3 → 4 → 5 ─────────────────────────────
        from app.workers.tasks import (
            task_nlp_report,
            task_build_assets,
            task_notify_client,
        )

        pipeline = chain(
            task_nlp_report.s(session_id, transcription_text),
            task_build_assets.s(),
            task_notify_client.s(),
        )
        result = pipeline.apply_async()

        logger.info(f"Pipeline NLP→Assets→Notify enfileirado: {result.id}")
        return {
            "status": "accepted",
            "celery_chain_id": result.id,
            "session_id": session_id,
        }

    elif status_val == "FAILED":
        error_msg = body.get("error", "Erro desconhecido na RunPod.")
        logger.error(f"RunPod FAILED para sessão {session_id}: {error_msg}")

        # Atualizar status da sessão para FAILED
        from app.workers.tasks import _update_session_status
        _update_session_status(
            session_id, "failed",
            f"Transcrição falhou na GPU: {error_msg}", 0.0, error_msg
        )

        return {"status": "recorded_failure", "error": error_msg}

    else:
        # Status intermediário (IN_QUEUE, IN_PROGRESS)
        logger.info(f"RunPod status intermediário para {session_id}: {status_val}")
        return {"status": "acknowledged", "runpod_status": status_val}
