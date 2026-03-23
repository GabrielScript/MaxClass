"""Add directories table and directory_id to audio_sessions

Revision ID: b3c4d5e6f7a8
Revises: a2b3c4d5e6f7
Create Date: 2026-03-23 00:00:00.000000
"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers
revision = 'b3c4d5e6f7a8'
down_revision = 'a2b3c4d5e6f7'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        'directories',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column('user_id', postgresql.UUID(as_uuid=True),
                   sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('parent_id', postgresql.UUID(as_uuid=True),
                   sa.ForeignKey('directories.id', ondelete='CASCADE'), nullable=True),
        sa.Column('name', sa.String(256), nullable=False),
        sa.Column('icon', sa.String(64), nullable=True),
        sa.Column('sort_order', sa.Integer(), server_default='0'),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.func.now()),
    )
    op.create_index('ix_directories_user_id', 'directories', ['user_id'])
    op.create_index('ix_directories_parent_id', 'directories', ['parent_id'])

    # Add directory_id to audio_sessions
    op.add_column(
        'audio_sessions',
        sa.Column('directory_id', postgresql.UUID(as_uuid=True), nullable=True),
    )
    op.create_foreign_key(
        'fk_audio_sessions_directory_id',
        'audio_sessions', 'directories',
        ['directory_id'], ['id'],
        ondelete='SET NULL',
    )
    op.create_index('ix_audio_sessions_directory_id', 'audio_sessions', ['directory_id'])


def downgrade() -> None:
    op.drop_index('ix_audio_sessions_directory_id', table_name='audio_sessions')
    op.drop_constraint('fk_audio_sessions_directory_id', 'audio_sessions', type_='foreignkey')
    op.drop_column('audio_sessions', 'directory_id')
    op.drop_index('ix_directories_parent_id', table_name='directories')
    op.drop_index('ix_directories_user_id', table_name='directories')
    op.drop_table('directories')
