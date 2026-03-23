"""
MaxClass — Configuração Centralizada via Pydantic BaseSettings.
Todas as variáveis de ambiente são validadas no boot da aplicação.
"""

from functools import lru_cache
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    """
    Configurações do MaxClass carregadas de variáveis de ambiente / .env.
    Pydantic BaseSettings garante type-safety e falha rápido se algo faltou.
    """

    # ── Banco de Dados ──────────────────────────────────────────────────
    DATABASE_URL: str = "postgresql+asyncpg://maxclass:maxclass@localhost:5432/maxclass"

    # ── Celery / Redis ──────────────────────────────────────────────────
    CELERY_BROKER_URL: str = "redis://localhost:6379/0"
    CELERY_RESULT_BACKEND: str = "redis://localhost:6379/1"

    # ── RunPod (GPU Serverless) ─────────────────────────────────────────
    RUNPOD_API_KEY: str = ""
    RUNPOD_ENDPOINT_ID: str = "eh7tj9uz9yx1cc"

    # ── DeepSeek (NLP) ──────────────────────────────────────────────────
    DEEPSEEK_API_KEY: str = ""

    # ── Google Cloud Storage (Storage de Chunks / Áudio) ────────────────
    GCS_BUCKET_NAME: str = "maxclass-audio"
    GCS_REGION: str = "southamerica-east1"

    # ── Firebase Cloud Messaging + GCS Auth ─────────────────────────────────
    FCM_CREDENTIALS_PATH: str = "firebase-credentials.json"

    # ── JWT (Autenticação) ────────────────────────────────────────
    JWT_SECRET_KEY: str = "change-me-in-production"
    JWT_ALGORITHM: str = "HS256"
    JWT_ACCESS_TOKEN_EXPIRE_MINUTES: int = 15

    # ── E-mail (SMTP) ──────────────────────────────────────────────────
    SMTP_SERVER: str = "smtp.gmail.com"
    SMTP_PORT: int = 587
    EMAIL_USER: str = ""
    EMAIL_PASSWORD: str = ""
    DEFAULT_RECIPIENT: str = ""

    # ── Webhook (RunPod → FastAPI) ──────────────────────────────────────
    WEBHOOK_BASE_URL: str = "https://api.maxclass.app"
    RUNPOD_WEBHOOK_SECRET: str = ""

    # ── Google OAuth ──────────────────────────────────────────────────
    GOOGLE_CLIENT_ID: str = ""
    GOOGLE_CLIENT_SECRET: str = ""

    # ── Stripe ────────────────────────────────────────────────────────
    STRIPE_SECRET_KEY: str = ""
    STRIPE_PUBLISHABLE_KEY: str = ""
    STRIPE_WEBHOOK_SECRET: str = ""
    STRIPE_PRICE_PRO_MONTHLY: str = ""
    STRIPE_PRICE_PRO_YEARLY: str = ""
    STRIPE_PRICE_PREMIUM_MONTHLY: str = ""
    STRIPE_PRICE_PREMIUM_YEARLY: str = ""

    # ── CORS ─────────────────────────────────────────────────────────────
    ALLOWED_ORIGINS: list[str] = ["*"]

    # ── Rate Limiting ─────────────────────────────────────────────────
    RATE_LIMIT_AUTH: str = "5/minute"
    RATE_LIMIT_DEFAULT: str = "60/minute"

    # ── App ─────────────────────────────────────────────────────────────
    APP_NAME: str = "MaxClass API"
    APP_VERSION: str = "1.0.0"
    DEBUG: bool = False

    # Configuração de chunks de upload
    MAX_CHUNK_SIZE_MB: int = 10
    TEMP_AUDIO_DIR: str = "/tmp/maxclass_audio"

    model_config = {
        "env_file": ".env",
        "env_file_encoding": "utf-8",
        "case_sensitive": True,
    }


@lru_cache()
def get_settings() -> Settings:
    """Singleton cacheado para evitar reload do .env a cada request."""
    return Settings()
