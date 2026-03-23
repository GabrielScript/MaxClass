"""
MaxClass — Serviço de Notificação Push (Firebase Cloud Messaging).
Task 5 do pipeline Celery.
"""

import logging
from typing import Optional

logger = logging.getLogger(__name__)


class NotificationService:
    """
    Envia push notifications via Firebase Cloud Messaging (FCM).
    O Flutter registra o token FCM do device e armazena na AudioSession.
    """

    def __init__(self):
        self._app = None

    def _ensure_initialized(self):
        """Inicialização lazy do Firebase Admin SDK."""
        if self._app is not None:
            return

        try:
            import firebase_admin
            from firebase_admin import credentials
            from app.config import get_settings

            settings = get_settings()
            cred = credentials.Certificate(settings.FCM_CREDENTIALS_PATH)
            self._app = firebase_admin.initialize_app(cred)
            logger.info("Firebase Admin SDK inicializado com sucesso.")
        except Exception as e:
            logger.error(f"Falha ao inicializar Firebase Admin SDK: {e}")
            raise

    def send_processing_complete(
        self,
        device_token: str,
        session_id: str,
        title: str = "MaxClass",
        body: Optional[str] = None,
    ) -> bool:
        """
        Notifica o dispositivo Flutter que o processamento da aula finalizou.
        """
        self._ensure_initialized()

        try:
            from firebase_admin import messaging

            body = body or "Seu material de estudo está pronto! 📚"

            message = messaging.Message(
                notification=messaging.Notification(
                    title=title,
                    body=body,
                ),
                data={
                    "type": "processing_complete",
                    "session_id": session_id,
                    "click_action": "FLUTTER_NOTIFICATION_CLICK",
                },
                token=device_token,
                android=messaging.AndroidConfig(
                    priority="high",
                    notification=messaging.AndroidNotification(
                        icon="notification_icon",
                        color="#6366f1",
                        channel_id="maxclass_processing",
                    ),
                ),
                apns=messaging.APNSConfig(
                    headers={"apns-priority": "10"},
                    payload=messaging.APNSPayload(
                        aps=messaging.Aps(
                            badge=1,
                            sound="default",
                        )
                    ),
                ),
            )

            response = messaging.send(message)
            logger.info(f"FCM push enviado com sucesso: {response}")
            return True

        except Exception as e:
            logger.error(f"Falha ao enviar FCM push: {e}")
            return False

    def send_processing_failed(
        self,
        device_token: str,
        session_id: str,
        error_message: str = "Ocorreu um erro no processamento.",
    ) -> bool:
        """Notifica o dispositivo sobre falha no processamento."""
        self._ensure_initialized()

        try:
            from firebase_admin import messaging

            message = messaging.Message(
                notification=messaging.Notification(
                    title="MaxClass — Erro",
                    body=f"Falha ao processar gravação: {error_message[:100]}",
                ),
                data={
                    "type": "processing_failed",
                    "session_id": session_id,
                    "error": error_message[:256],
                },
                token=device_token,
            )
            messaging.send(message)
            return True
        except Exception as e:
            logger.error(f"Falha ao enviar FCM de erro: {e}")
            return False
