"""Add OAuth and Stripe fields to users table

Revision ID: a2b3c4d5e6f7
Revises: 09c117fbc676
Create Date: 2026-03-22 00:00:00.000000
"""
from alembic import op
import sqlalchemy as sa

# revision identifiers
revision = 'a2b3c4d5e6f7'
down_revision = '09c117fbc676'
branch_labels = None
depends_on = None


def upgrade() -> None:
    # OAuth fields
    op.add_column('users', sa.Column('auth_provider', sa.String(32), server_default='email'))
    op.add_column('users', sa.Column('google_id', sa.String(256), nullable=True))
    op.add_column('users', sa.Column('avatar_url', sa.String(1024), nullable=True))

    # Stripe fields
    op.add_column('users', sa.Column('stripe_customer_id', sa.String(256), nullable=True))
    op.add_column('users', sa.Column('stripe_subscription_id', sa.String(256), nullable=True))
    op.add_column('users', sa.Column('subscription_status', sa.String(32), server_default='free'))
    op.add_column('users', sa.Column('subscription_plan', sa.String(64), server_default='free'))
    op.add_column('users', sa.Column('subscription_expires_at', sa.DateTime(timezone=True), nullable=True))

    # Make hashed_password nullable (for OAuth users)
    op.alter_column('users', 'hashed_password', nullable=True)

    # Indexes
    op.create_index('ix_users_google_id', 'users', ['google_id'], unique=True)
    op.create_index('ix_users_stripe_customer_id', 'users', ['stripe_customer_id'], unique=True)


def downgrade() -> None:
    op.drop_index('ix_users_stripe_customer_id', table_name='users')
    op.drop_index('ix_users_google_id', table_name='users')
    op.drop_column('users', 'subscription_expires_at')
    op.drop_column('users', 'subscription_plan')
    op.drop_column('users', 'subscription_status')
    op.drop_column('users', 'stripe_subscription_id')
    op.drop_column('users', 'stripe_customer_id')
    op.drop_column('users', 'avatar_url')
    op.drop_column('users', 'google_id')
    op.drop_column('users', 'auth_provider')
    op.alter_column('users', 'hashed_password', nullable=False)
