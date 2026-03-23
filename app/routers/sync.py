"""
MaxClass — Router de Sincronização.
Endpoints leves para o Flutter puxar dados processados offline.
"""

import uuid

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.database import get_db
from app.models.session import AudioSession, ProcessedReport
from app.schemas.schemas import ReportSyncResponse
from app.services.storage import StorageService

router = APIRouter(prefix="/api/v1/sync", tags=["Sync"])


@router.get("/{session_id}", response_model=ReportSyncResponse)
async def sync_session_report(
    session_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
):
    """
    O Flutter puxa o JSON completo de uma sessão processada.
    Inclui: markdown report, JSON estruturado (flashcards, mindmap),
    e download URLs dos assets.
    """
    result = await db.execute(
        select(AudioSession)
        .options(selectinload(AudioSession.report))
        .where(AudioSession.id == session_id)
    )
    session = result.scalar_one_or_none()
    if not session:
        raise HTTPException(status_code=404, detail="Sessão não encontrada.")

    report = session.report
    storage = StorageService()

    # Gerar download URLs temporárias para assets
    apkg_url = None
    html_url = None
    pdf_url = None

    if report:
        if report.apkg_s3_key:
            apkg_url = storage.generate_download_presigned_url(report.apkg_s3_key)
        if report.report_html_s3_key:
            html_url = storage.generate_download_presigned_url(report.report_html_s3_key)
        if report.report_pdf_s3_key:
            pdf_url = storage.generate_download_presigned_url(report.report_pdf_s3_key)

    return ReportSyncResponse(
        session_id=session.id,
        title=session.title,
        status=session.status.value if session.status else "unknown",
        report_markdown=report.report_markdown if report else None,
        structured_data=report.structured_data if report else None,
        mermaid_syntax=report.mermaid_syntax if report else None,
        apkg_download_url=apkg_url,
        html_download_url=html_url,
        pdf_download_url=pdf_url,
        transcription_raw=report.transcription_raw if report else None,
        created_at=session.created_at,
    )
