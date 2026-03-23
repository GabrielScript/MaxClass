"""
MaxClass — Modelo ORM para Diretorios (topicos/disciplinas).
Estrutura hierarquica com parent/children para sub-diretorios.
"""

import uuid
from datetime import datetime

from sqlalchemy import Column, DateTime, ForeignKey, Integer, String
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func

from app.database import Base


class Directory(Base):
    __tablename__ = "directories"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    parent_id = Column(
        UUID(as_uuid=True),
        ForeignKey("directories.id", ondelete="CASCADE"),
        nullable=True,
        index=True,
    )

    name = Column(String(256), nullable=False)
    icon = Column(String(64), nullable=True)
    sort_order = Column(Integer, default=0)

    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now(),
    )

    # Relationships
    user = relationship("User", back_populates="directories")
    parent = relationship("Directory", remote_side=[id], back_populates="children")
    children = relationship(
        "Directory",
        back_populates="parent",
        cascade="all, delete-orphan",
    )
    sessions = relationship("AudioSession", back_populates="directory")

    def __repr__(self):
        return f"<Directory {self.name} ({self.id})>"
