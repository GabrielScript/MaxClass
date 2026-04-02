"""
MaxClass — Schemas Pydantic para Diretorios.
"""

from __future__ import annotations

from datetime import datetime
from typing import Optional
from uuid import UUID

from pydantic import BaseModel, Field


class DirectoryCreate(BaseModel):
    name: str = Field(..., min_length=1, max_length=256)
    parent_id: Optional[UUID] = None
    icon: Optional[str] = Field(None, max_length=64)


class DirectoryUpdate(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=256)
    parent_id: Optional[UUID] = None
    icon: Optional[str] = Field(None, max_length=64)
    sort_order: Optional[int] = None


class DirectoryResponse(BaseModel):
    id: UUID
    user_id: UUID
    parent_id: Optional[UUID]
    name: str
    icon: Optional[str]
    sort_order: int
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


class DirectoryTreeNode(BaseModel):
    id: UUID
    name: str
    icon: Optional[str]
    parent_id: Optional[UUID]
    sort_order: int
    session_count: int = 0
    children: list[DirectoryTreeNode] = []

    model_config = {"from_attributes": True}
