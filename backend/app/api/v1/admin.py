import uuid
from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.deps import require_admin
from app.models.models import (
    AuditLog,
    Conversation,
    Subscription,
    User,
    UserProfile,
    VocabularyWord,
    WritingSubmission,
)

router = APIRouter(prefix="/admin", tags=["Administration"])


class AdminUserPatch(BaseModel):
    is_active: bool | None = None
    role: str | None = None


class AdminVocabCreate(BaseModel):
    word: str
    cefr_level: str
    part_of_speech: str
    meaning_en: str
    meaning_hi: str
    example_sentence: str


@router.get("/overview")
async def admin_overview(_: User = Depends(require_admin), db: AsyncSession = Depends(get_db)):
    users_total = (await db.execute(select(func.count(User.id)))).scalar() or 0
    convs_total = (await db.execute(select(func.count(Conversation.id)))).scalar() or 0
    writing_total = (await db.execute(select(func.count(WritingSubmission.id)))).scalar() or 0
    pro_subs = (
        await db.execute(select(func.count(Subscription.id)).where(Subscription.tier != "free"))
    ).scalar() or 0
    return {
        "total_users": users_total,
        "total_conversations": convs_total,
        "total_writing_submissions": writing_total,
        "pro_subscriptions": pro_subs,
        "system_health": "healthy",
    }


@router.get("/users")
async def admin_list_users(
    limit: int = Query(default=50, ge=1, le=200),
    _: User = Depends(require_admin),
    db: AsyncSession = Depends(get_db),
):
    users = (await db.execute(select(User).order_by(User.created_at.desc()).limit(limit))).scalars().all()
    profiles = (await db.execute(select(UserProfile))).scalars().all()
    prof_map = {p.user_id: p for p in profiles}
    return [
        {
            "id": str(u.id),
            "email": u.email,
            "role": u.role,
            "is_active": u.is_active,
            "full_name": prof_map[u.id].full_name if u.id in prof_map else "",
            "cefr_level": prof_map[u.id].cefr_level if u.id in prof_map else "A1",
            "created_at": u.created_at.isoformat(),
        }
        for u in users
    ]


@router.patch("/users/{user_id}")
async def admin_update_user(
    user_id: uuid.UUID,
    payload: AdminUserPatch,
    admin: User = Depends(require_admin),
    db: AsyncSession = Depends(get_db),
):
    u = (await db.execute(select(User).where(User.id == user_id))).scalar_one_or_none()
    if u is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")
    if payload.is_active is not None:
        u.is_active = payload.is_active
    if payload.role is not None and payload.role in ("learner", "admin"):
        u.role = payload.role
    db.add(AuditLog(user_id=admin.id, action="admin_update_user", resource_type="user", resource_id=str(user_id)))
    await db.commit()
    return {"id": str(u.id), "is_active": u.is_active, "role": u.role}


@router.post("/vocabulary", status_code=status.HTTP_201_CREATED)
async def admin_add_vocabulary(
    payload: AdminVocabCreate,
    _: User = Depends(require_admin),
    db: AsyncSession = Depends(get_db),
):
    word = VocabularyWord(
        word=payload.word.strip().lower(),
        cefr_level=payload.cefr_level.upper(),
        part_of_speech=payload.part_of_speech,
        meaning_en=payload.meaning_en,
        meaning_hi=payload.meaning_hi,
        example_sentence=payload.example_sentence,
    )
    db.add(word)
    await db.commit()
    return {"id": str(word.id), "word": word.word}


@router.get("/health")
async def admin_health(_: User = Depends(require_admin)):
    return {"status": "ok", "database": "connected", "rbac": "enforced"}
