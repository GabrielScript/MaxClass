"""
MaxClass — Router de Pagamentos (Stripe).
Endpoints:
  POST /api/v1/payments/create-checkout     — Cria sessao de checkout Stripe
  POST /api/v1/payments/create-portal       — Cria portal de gerenciamento de assinatura
  GET  /api/v1/payments/subscription-status — Status da assinatura do usuario
  POST /api/v1/payments/webhook             — Webhook do Stripe (eventos de pagamento)
"""

import logging
import stripe

from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.database import get_db
from app.models.user import User
from app.services.auth import get_current_user

logger = logging.getLogger(__name__)
settings = get_settings()

stripe.api_key = settings.STRIPE_SECRET_KEY

router = APIRouter(prefix="/api/v1/payments", tags=["Payments"])


# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# POST /create-checkout — Cria sessao Stripe Checkout
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
@router.post("/create-checkout")
async def create_checkout_session(
    price_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """
    Cria uma sessao Stripe Checkout para o usuario assinar um plano.
    O Flutter abre a URL retornada em um WebView/browser.
    """
    if not settings.STRIPE_SECRET_KEY:
        raise HTTPException(status_code=503, detail="Stripe nao configurado.")

    try:
        # Criar ou reusar Stripe customer
        if not current_user.stripe_customer_id:
            customer = stripe.Customer.create(
                email=current_user.email,
                name=current_user.full_name,
                metadata={"user_id": str(current_user.id)},
            )
            current_user.stripe_customer_id = customer.id
            await db.commit()

        checkout_session = stripe.checkout.Session.create(
            customer=current_user.stripe_customer_id,
            payment_method_types=["card"],
            line_items=[{"price": price_id, "quantity": 1}],
            mode="subscription",
            success_url=f"{settings.WEBHOOK_BASE_URL}/payments/success?session_id={{CHECKOUT_SESSION_ID}}",
            cancel_url=f"{settings.WEBHOOK_BASE_URL}/payments/cancel",
            metadata={"user_id": str(current_user.id)},
            subscription_data={
                "metadata": {"user_id": str(current_user.id)},
            },
        )

        return {
            "checkout_url": checkout_session.url,
            "session_id": checkout_session.id,
        }

    except stripe.error.StripeError as e:
        logger.error(f"Stripe error: {e}")
        raise HTTPException(status_code=400, detail=str(e))


# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# POST /create-portal — Portal de gerenciamento Stripe
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
@router.post("/create-portal")
async def create_customer_portal(
    current_user: User = Depends(get_current_user),
):
    """
    Cria um link para o Stripe Customer Portal.
    O usuario pode gerenciar assinatura, atualizar cartao, cancelar, etc.
    """
    if not current_user.stripe_customer_id:
        raise HTTPException(status_code=400, detail="Nenhuma assinatura ativa.")

    try:
        portal_session = stripe.billing_portal.Session.create(
            customer=current_user.stripe_customer_id,
            return_url=f"{settings.WEBHOOK_BASE_URL}/payments/portal-return",
        )
        return {"portal_url": portal_session.url}

    except stripe.error.StripeError as e:
        logger.error(f"Stripe portal error: {e}")
        raise HTTPException(status_code=400, detail=str(e))


# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# GET /subscription-status — Status da assinatura
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
@router.get("/subscription-status")
async def get_subscription_status(
    current_user: User = Depends(get_current_user),
):
    """Retorna o status atual da assinatura do usuario."""
    return {
        "subscription_status": current_user.subscription_status,
        "subscription_plan": current_user.subscription_plan,
        "stripe_customer_id": current_user.stripe_customer_id,
        "subscription_expires_at": current_user.subscription_expires_at,
    }


# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# GET /plans — Lista planos disponiveis
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
@router.get("/plans")
async def list_plans():
    """Retorna os planos disponiveis para o Flutter exibir na tela de pricing."""
    return {
        "plans": [
            {
                "id": "free",
                "name": "Gratuito",
                "price_monthly": 0,
                "price_yearly": 0,
                "features": [
                    "3 gravacoes por mes",
                    "Transcricao basica",
                    "Resumos simples",
                ],
            },
            {
                "id": "pro",
                "name": "Pro",
                "price_monthly": 29.90,
                "price_yearly": 299.90,
                "stripe_price_monthly": settings.STRIPE_PRICE_PRO_MONTHLY,
                "stripe_price_yearly": settings.STRIPE_PRICE_PRO_YEARLY,
                "features": [
                    "Gravacoes ilimitadas",
                    "Transcricao avancada (Whisper v3)",
                    "Resumos detalhados (DeepSeek)",
                    "Flashcards Anki",
                    "Mapa mental",
                    "Chatbot de consulta",
                ],
            },
            {
                "id": "premium",
                "name": "Premium",
                "price_monthly": 49.90,
                "price_yearly": 499.90,
                "stripe_price_monthly": settings.STRIPE_PRICE_PREMIUM_MONTHLY,
                "stripe_price_yearly": settings.STRIPE_PRICE_PREMIUM_YEARLY,
                "features": [
                    "Tudo do Pro",
                    "Exportacao PDF",
                    "Repeticao espacada avancada",
                    "Modo offline completo",
                    "Suporte prioritario",
                    "Integracao com LMS",
                ],
            },
        ]
    }


# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# POST /webhook — Stripe Webhook (eventos de pagamento)
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
@router.post("/webhook")
async def stripe_webhook(
    request: Request,
    db: AsyncSession = Depends(get_db),
):
    """
    Webhook Stripe para processar eventos de pagamento.
    Valida a assinatura HMAC do Stripe antes de processar.
    """
    payload = await request.body()
    sig_header = request.headers.get("stripe-signature")

    if not sig_header:
        raise HTTPException(status_code=400, detail="Assinatura Stripe ausente.")

    try:
        event = stripe.Webhook.construct_event(
            payload, sig_header, settings.STRIPE_WEBHOOK_SECRET
        )
    except ValueError:
        raise HTTPException(status_code=400, detail="Payload invalido.")
    except stripe.error.SignatureVerificationError:
        raise HTTPException(status_code=401, detail="Assinatura Stripe invalida.")

    event_type = event["type"]
    data = event["data"]["object"]

    logger.info(f"Stripe webhook: {event_type}")

    if event_type == "checkout.session.completed":
        await _handle_checkout_completed(data, db)
    elif event_type == "customer.subscription.updated":
        await _handle_subscription_updated(data, db)
    elif event_type == "customer.subscription.deleted":
        await _handle_subscription_deleted(data, db)
    elif event_type == "invoice.payment_failed":
        await _handle_payment_failed(data, db)

    return {"status": "ok"}


# ── Handlers de eventos Stripe ───────────────────────────────────────────

async def _handle_checkout_completed(data: dict, db: AsyncSession):
    """Processa checkout concluido — ativa assinatura."""
    customer_id = data.get("customer")
    subscription_id = data.get("subscription")
    user_id = data.get("metadata", {}).get("user_id")

    if not user_id:
        logger.warning("Checkout sem user_id nos metadata")
        return

    result = await db.execute(select(User).where(User.id == user_id))
    user = result.scalar_one_or_none()
    if not user:
        return

    user.stripe_customer_id = customer_id
    user.stripe_subscription_id = subscription_id
    user.subscription_status = "active"

    # Determinar plano baseado no price_id
    if subscription_id:
        try:
            sub = stripe.Subscription.retrieve(subscription_id)
            price_id = sub["items"]["data"][0]["price"]["id"]
            if price_id in (settings.STRIPE_PRICE_PRO_MONTHLY, settings.STRIPE_PRICE_PRO_YEARLY):
                user.subscription_plan = "pro"
            elif price_id in (settings.STRIPE_PRICE_PREMIUM_MONTHLY, settings.STRIPE_PRICE_PREMIUM_YEARLY):
                user.subscription_plan = "premium"

            from datetime import datetime, timezone
            user.subscription_expires_at = datetime.fromtimestamp(
                sub["current_period_end"], tz=timezone.utc
            )
        except Exception as e:
            logger.error(f"Erro ao buscar subscription: {e}")

    await db.commit()
    logger.info(f"Assinatura ativada para user {user_id}: {user.subscription_plan}")


async def _handle_subscription_updated(data: dict, db: AsyncSession):
    """Processa atualizacao de assinatura."""
    customer_id = data.get("customer")
    sub_status = data.get("status")  # "active", "past_due", "canceled", etc.

    result = await db.execute(
        select(User).where(User.stripe_customer_id == customer_id)
    )
    user = result.scalar_one_or_none()
    if not user:
        return

    user.subscription_status = sub_status
    user.stripe_subscription_id = data.get("id")

    from datetime import datetime, timezone
    period_end = data.get("current_period_end")
    if period_end:
        user.subscription_expires_at = datetime.fromtimestamp(period_end, tz=timezone.utc)

    await db.commit()
    logger.info(f"Assinatura atualizada para {user.email}: {sub_status}")


async def _handle_subscription_deleted(data: dict, db: AsyncSession):
    """Processa cancelamento de assinatura."""
    customer_id = data.get("customer")

    result = await db.execute(
        select(User).where(User.stripe_customer_id == customer_id)
    )
    user = result.scalar_one_or_none()
    if not user:
        return

    user.subscription_status = "canceled"
    user.subscription_plan = "free"
    user.stripe_subscription_id = None

    await db.commit()
    logger.info(f"Assinatura cancelada para {user.email}")


async def _handle_payment_failed(data: dict, db: AsyncSession):
    """Processa falha de pagamento."""
    customer_id = data.get("customer")

    result = await db.execute(
        select(User).where(User.stripe_customer_id == customer_id)
    )
    user = result.scalar_one_or_none()
    if not user:
        return

    user.subscription_status = "past_due"
    await db.commit()
    logger.warning(f"Pagamento falhou para {user.email}")
