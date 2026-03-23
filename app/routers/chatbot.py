"""
MaxClass — Router de Chatbot (RAG com DeepSeek).
Permite ao usuario consultar seus materiais processados via chat.
"""

import logging
import uuid

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.database import get_db
from app.models.directory import Directory
from app.models.session import AudioSession, ProcessedReport
from app.models.user import User
from app.services.auth import get_current_user

logger = logging.getLogger(__name__)
settings = get_settings()

router = APIRouter(prefix="/api/v1/chat", tags=["Chatbot"])


async def _get_directory_tree_ids(db: AsyncSession, user_id, directory_id: str) -> list:
    """Retorna IDs do diretorio e todos os sub-diretorios recursivamente."""
    result = await db.execute(
        select(Directory.id, Directory.parent_id)
        .where(Directory.user_id == user_id)
    )
    all_dirs = result.all()

    # BFS para encontrar todos os descendentes
    collected = {uuid.UUID(directory_id) if isinstance(directory_id, str) else directory_id}
    changed = True
    while changed:
        changed = False
        for dir_id, parent_id in all_dirs:
            if parent_id in collected and dir_id not in collected:
                collected.add(dir_id)
                changed = True
    return list(collected)


class ChatRequest(BaseModel):
    question: str
    session_id: str | None = None  # Optional: restrict to specific session
    directory_id: str | None = None  # Optional: restrict to directory (+ sub-dirs)


class ChatResponse(BaseModel):
    answer: str
    sources: list[dict] = []


@router.post("/ask", response_model=ChatResponse)
async def ask_chatbot(
    payload: ChatRequest,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """
    Chatbot RAG: busca nos materiais processados do usuario
    e responde usando DeepSeek com contexto relevante.
    """
    # Buscar materiais do usuario para contexto
    if payload.session_id:
        # Buscar de sessao especifica
        result = await db.execute(
            select(ProcessedReport)
            .join(AudioSession)
            .where(
                AudioSession.user_id == current_user.id,
                AudioSession.id == payload.session_id,
            )
        )
        reports = [r for r in result.scalars().all()]
    elif payload.directory_id:
        # Buscar de diretorio especifico (incluindo sub-diretorios)
        dir_ids = await _get_directory_tree_ids(db, current_user.id, payload.directory_id)
        result = await db.execute(
            select(ProcessedReport)
            .join(AudioSession)
            .where(
                AudioSession.user_id == current_user.id,
                AudioSession.directory_id.in_(dir_ids),
            )
            .order_by(ProcessedReport.created_at.desc())
            .limit(20)
        )
        reports = list(result.scalars().all())
    else:
        # Chat global: buscar dos ultimos 20 materiais de todos os diretorios
        result = await db.execute(
            select(ProcessedReport)
            .join(AudioSession)
            .where(AudioSession.user_id == current_user.id)
            .order_by(ProcessedReport.created_at.desc())
            .limit(20)
        )
        reports = list(result.scalars().all())

    if not reports:
        return ChatResponse(
            answer="Voce ainda nao tem materiais processados. Grave uma aula primeiro!",
            sources=[],
        )

    # Montar contexto dos materiais
    context_parts = []
    sources = []
    for report in reports:
        content = ""
        if report.report_markdown:
            content = report.report_markdown[:3000]
        elif report.transcription_raw:
            content = report.transcription_raw[:3000]

        if content:
            context_parts.append(content)
            sources.append({
                "session_id": str(report.session_id),
                "type": "report",
            })

    context = "\n---\n".join(context_parts)

    # Chamar DeepSeek com RAG
    from openai import OpenAI

    client = OpenAI(
        api_key=settings.DEEPSEEK_API_KEY,
        base_url="https://api.deepseek.com/v1",
    )

    try:
        response = client.chat.completions.create(
            model="deepseek-chat",
            messages=[
                {
                    "role": "system",
                    "content": (
                        "Voce e o assistente de estudos MaxClass. "
                        "Responda perguntas APENAS com base no contexto fornecido. "
                        "Se a informacao nao esta no contexto, diga que nao encontrou. "
                        "Responda em portugues brasileiro. Seja conciso e didatico."
                    ),
                },
                {
                    "role": "user",
                    "content": f"CONTEXTO DOS MATERIAIS:\n{context}\n\nPERGUNTA: {payload.question}",
                },
            ],
            max_tokens=1024,
            temperature=0.3,
        )

        answer = response.choices[0].message.content or "Sem resposta."

        return ChatResponse(answer=answer, sources=sources)

    except Exception as e:
        logger.error(f"Erro no chatbot: {e}")
        raise HTTPException(status_code=500, detail="Erro ao processar sua pergunta.")
