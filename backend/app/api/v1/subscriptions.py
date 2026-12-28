from datetime import datetime, timedelta, timezone
import uuid

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.deps import get_current_user
from app.models.models import AuditLog, Notification, Subscription, User
from app.schemas.schemas import SubscriptionVerifyRequest, SupportReportRequest

router = APIRouter(tags=["Subscriptions, Notifications & Support"])


@router.get("/subscription")
async def get_subscription(current_user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    sub = (await db.execute(select(Subscription).where(Subscription.user_id == current_user.id))).scalar_one()
    return {
        "tier": sub.tier,
        "status": sub.status,
        "expires_at": sub.expires_at.isoformat() if sub.expires_at else None,
        "plans": [
            {"id": "free", "name": "Free", "price_monthly": 0, "features": ["30 AI messages/day", "10 voice mins/day", "A1-C2 Grammar"]},
            {"id": "pro_monthly", "name": "ESAM Pro Monthly", "price_monthly": 499, "currency": "INR", "features": ["Unlimited AI Voice & Chat", "Writing Lab", "All CEFR Assessments"]},
            {"id": "pro_yearly", "name": "ESAM Pro Yearly", "price_yearly": 3999, "currency": "INR", "features": ["Unlimited AI Voice & Chat", "Priority Realtime Voice", "Save 33%"]},
        ],
    }


@router.post("/subscription/verify")
async def verify_subscription(
    payload: SubscriptionVerifyRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    sub = (await db.execute(select(Subscription).where(Subscription.user_id == current_user.id))).scalar_one()
    sub.tier = payload.plan
    sub.status = "active"
    sub.provider_ref = payload.purchase_token
    days = 365 if payload.plan == "pro_yearly" else 30
    sub.expires_at = datetime.now(timezone.utc) + timedelta(days=days) if payload.plan != "free" else None
    await db.commit()
    return {
        "tier": sub.tier,
        "status": sub.status,
        "expires_at": sub.expires_at.isoformat() if sub.expires_at else None,
    }


@router.get("/notifications")
async def list_notifications(current_user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    rows = (
        await db.execute(
            select(Notification)
            .where(Notification.user_id == current_user.id)
            .order_by(Notification.created_at.desc())
            .limit(50)
        )
    ).scalars().all()
    return [
        {
            "id": str(n.id),
            "title": n.title,
            "body": n.body,
            "category": n.category,
            "is_read": n.is_read,
            "created_at": n.created_at.isoformat(),
        }
        for n in rows
    ]


@router.post("/notifications/{notification_id}/read")
async def mark_notification_read(
    notification_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    n = (
        await db.execute(
            select(Notification).where(
                Notification.id == notification_id,
                Notification.user_id == current_user.id,
            )
        )
    ).scalar_one_or_none()
    if n is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Notification not found")
    n.is_read = True
    await db.commit()
    return {"id": str(n.id), "is_read": True}


@router.post("/support/report", status_code=status.HTTP_201_CREATED)
async def submit_support_report(
    payload: SupportReportRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    log = AuditLog(
        user_id=current_user.id,
        action=f"support_{payload.category}",
        resource_type="support_ticket",
        resource_id=payload.subject[:64],
    )
    db.add(log)
    await db.commit()
    return {"ticket_id": str(log.id), "status": "received", "subject": payload.subject}
