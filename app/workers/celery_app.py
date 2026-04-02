"""
MaxClass — Configuração do Celery.
Broker: Redis | Backend: Redis
"""

from celery import Celery
from app.config import get_settings

settings = get_settings()

celery_app = Celery(
    "maxclass",
    broker=settings.CELERY_BROKER_URL,
    backend=settings.CELERY_RESULT_BACKEND,
)

celery_app.conf.update(
    # ── Serialização ─────────────────────────────────────────────────
    task_serializer="json",
    accept_content=["json"],
    result_serializer="json",

    # ── Timezone ─────────────────────────────────────────────────────
    timezone="America/Sao_Paulo",
    enable_utc=True,

    # ── Concorrência e Prefetch ──────────────────────────────────────
    # Prefetch 1 garante fair scheduling: cada worker pega 1 task por vez.
    # Essencial para tasks pesadas (áudio de 2h não deve bloquear a fila).
    worker_prefetch_multiplier=1,
    worker_concurrency=4,

    # ── Retry e Tolerância a Falhas ──────────────────────────────────
    task_acks_late=True,  # ACK só após conclusão (evita perda se worker crashar)
    task_reject_on_worker_lost=True,

    # ── Roteamento de Filas ──────────────────────────────────────────
    task_routes={
        "app.workers.tasks.task_preprocess_audio": {"queue": "audio_processing"},
        "app.workers.tasks.task_transcribe": {"queue": "gpu_dispatch"},
        "app.workers.tasks.cloudrun_bridge_to_nlp": {"queue": "gpu_dispatch"},
        "app.workers.tasks.task_nlp_report": {"queue": "nlp_processing"},
        "app.workers.tasks.task_build_assets": {"queue": "asset_building"},
        "app.workers.tasks.task_notify_client": {"queue": "notifications"},
    },

    # ── Result expiry ────────────────────────────────────────────────
    result_expires=86400,  # 24h

    # ── Autodiscovery ────────────────────────────────────────────────
    include=["app.workers.tasks"],
)
