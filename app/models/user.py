"""
MaxClass — Modelo ORM para Usuários.
Armazena email, senha hasheada e metadados de conta.
"""

import uuid
from datetime import datetime

from sqlalchemy import Column, DateTime, String, Boolean
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func

from app.database import Base


class User(Base):
    __tablename__ = "users"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    email = Column(String(256), unique=True, nullable=False, index=True)
    hashed_password = Column(String(256), nullable=True)  # nullable for OAuth users

    full_name = Column(String(256), nullable=True)
    is_active = Column(Boolean, default=True)

    # OAuth fields
    auth_provider = Column(String(32), default="email")  # "email", "google"
    google_id = Column(String(256), unique=True, nullable=True, index=True)
    avatar_url = Column(String(1024), nullable=True)

    # Stripe fields
    stripe_customer_id = Column(String(256), unique=True, nullable=True, index=True)
    stripe_subscription_id = Column(String(256), nullable=True)
    subscription_status = Column(String(32), default="free")  # "free", "active", "canceled", "past_due"
    subscription_plan = Column(String(64), default="free")  # "free", "pro", "premium"
    subscription_expires_at = Column(DateTime(timezone=True), nullable=True)

    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now(),
    )

    # Relationships
    sessions = relationship("AudioSession", back_populates="user", cascade="all, delete-orphan")
    directories = relationship("Directory", back_populates="user", cascade="all, delete-orphan")

    def __repr__(self):
        return f"<User {self.email}>"
