"""
MaxClass — Serviço de Storage (Google Cloud Storage).
Gera Signed URLs para upload/download direto pelo Flutter,
sem trafegar bytes pelo FastAPI.
"""

import datetime
import logging

from google.cloud import storage
from google.oauth2 import service_account

from app.config import get_settings

settings = get_settings()
logger = logging.getLogger(__name__)


class StorageService:
    """
    Encapsula operações no Google Cloud Storage (GCS).
    O Flutter NUNCA envia bytes para o FastAPI.
    Fluxo:
      1. Flutter pede signed URL ao FastAPI
      2. FastAPI gera a URL via google-cloud-storage
      3. Flutter faz PUT direto no GCS
      4. Flutter confirma upload ao FastAPI (metadados)
    """

    def __init__(self):
        try:
            # Reutiliza a mesma service account do Firebase (FCM)
            # Ela precisa ter permissão de "Storage Object Admin" no GCP IAM
            self.credentials = service_account.Credentials.from_service_account_file(
                settings.FCM_CREDENTIALS_PATH
            )
            self.client = storage.Client(credentials=self.credentials, project=self.credentials.project_id)
            self.bucket = self.client.bucket(settings.GCS_BUCKET_NAME)
        except Exception as e:
            logger.error(f"Falha ao carregar credenciais GCS/Firebase: {e}")
            raise

    _CONTENT_TYPE_EXT = {
        "audio/wav": "wav",
        "audio/mpeg": "mp3",
        "audio/mp3": "mp3",
        "audio/m4a": "m4a",
        "audio/x-m4a": "m4a",
        "audio/aac": "aac",
        "audio/ogg": "ogg",
        "audio/flac": "flac",
        "audio/x-ms-wma": "wma",
        "audio/opus": "opus",
        "audio/webm": "webm",
    }

    def generate_upload_presigned_url(
        self,
        session_id: str,
        chunk_index: int,
        content_type: str = "audio/wav",
        expires_in: int = 900,
    ) -> tuple[str, str]:
        """
        Gera uma Signed URL v4 para o Flutter fazer PUT de um chunk de áudio.
        Retorna (signed_url, gcs_key).
        """
        ext = self._CONTENT_TYPE_EXT.get(content_type.lower(), "audio")
        gcs_key = f"sessions/{session_id}/chunks/chunk_{chunk_index:04d}.{ext}"
        blob = self.bucket.blob(gcs_key)

        signed_url = blob.generate_signed_url(
            version="v4",
            expiration=datetime.timedelta(seconds=expires_in),
            method="PUT",
            content_type=content_type,
        )
        return signed_url, gcs_key

    def generate_download_presigned_url(
        self,
        gcs_key: str,
        expires_in: int = 3600,
    ) -> str:
        """
        Gera uma Signed URL v4 para o Flutter baixar um asset (PDF, APKG, HTML).
        """
        blob = self.bucket.blob(gcs_key)
        signed_url = blob.generate_signed_url(
            version="v4",
            expiration=datetime.timedelta(seconds=expires_in),
            method="GET",
        )
        return signed_url

    def download_file(self, gcs_key: str, local_path: str) -> str:
        """Baixa um arquivo do GCS para processamento local (Celery workers)."""
        blob = self.bucket.blob(gcs_key)
        blob.download_to_filename(local_path)
        return local_path

    def upload_file(self, local_path: str, gcs_key: str, content_type: str = "application/octet-stream") -> str:
        """Faz upload de um arquivo processado pelo worker de volta ao GCS."""
        blob = self.bucket.blob(gcs_key)
        blob.upload_from_filename(local_path, content_type=content_type)
        return gcs_key

    def list_chunk_keys(self, session_id: str) -> list[str]:
        """Lista todas as chaves de chunks de uma sessão, ordenadas por índice."""
        prefix = f"sessions/{session_id}/chunks/"
        blobs = self.bucket.list_blobs(prefix=prefix)
        keys = [blob.name for blob in blobs]
        return sorted(keys)
