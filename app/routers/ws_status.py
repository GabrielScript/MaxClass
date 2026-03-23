"""
MaxClass — WebSocket para Status em Tempo Real.
O Flutter conecta aqui para receber atualizações de progresso (0%-100%)
sem precisar fazer long-polling.
Usa Redis Pub/Sub como backbone.
"""

import asyncio
import json
import logging

import redis.asyncio as aioredis
from fastapi import APIRouter, WebSocket, WebSocketDisconnect

from app.config import get_settings

logger = logging.getLogger(__name__)
settings = get_settings()

router = APIRouter(tags=["WebSocket"])


@router.websocket("/api/v1/ws/{session_id}")
async def websocket_status(websocket: WebSocket, session_id: str):
    """
    WebSocket endpoint para o Flutter.
    Subscreve ao canal Redis `session:{session_id}` e encaminha
    todas as mensagens de status em tempo real.
    """
    await websocket.accept()
    logger.info(f"WebSocket conectado para sessão {session_id}")

    redis_client = aioredis.from_url(settings.CELERY_BROKER_URL)

    try:
        pubsub = redis_client.pubsub()
        await pubsub.subscribe(f"session:{session_id}")

        async for message in pubsub.listen():
            if message["type"] == "message":
                data = message["data"]
                if isinstance(data, bytes):
                    data = data.decode("utf-8")

                # Enviar a mensagem JSON para o Flutter
                await websocket.send_text(data)

                # Se o status for "completed" ou "failed", podemos fechar
                try:
                    parsed = json.loads(data)
                    if parsed.get("status") in ("completed", "failed"):
                        logger.info(f"Pipeline finalizado para {session_id}. Fechando WebSocket.")
                        await websocket.close()
                        break
                except json.JSONDecodeError:
                    pass

    except WebSocketDisconnect:
        logger.info(f"WebSocket desconectado: {session_id}")
    except Exception as e:
        logger.error(f"Erro no WebSocket: {e}")
    finally:
        await pubsub.unsubscribe(f"session:{session_id}")
        await redis_client.aclose()
