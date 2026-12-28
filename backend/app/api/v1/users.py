from fastapi import APIRouter, Depends, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.deps import get_current_user
from app.models.models import (
    DailyStreak,
    Subscription,
    User,
    UserConsent,
    UserPreference,
    UserProfile,
)
from app.schemas.schemas import UserMeResponse, UserUpdateRequest

router = APIRouter(prefix="/users", tags=["Users"])


@router.get("/me", response_model=UserMeResponse)
async def get_me(current_user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    profile = (await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))).scalar_one()
    pref = (await db.execute(select(UserPreference).where(UserPreference.user_id == current_user.id))).scalar_one()
    streak = (await db.execute(select(DailyStreak).where(DailyStreak.user_id == current_user.id))).scalar_one()
    sub = (await db.execute(select(Subscription).where(Subscription.user_id == current_user.id))).scalar_one()

    return UserMeResponse(
        id=current_user.id,
        email=current_user.email,
        role=current_user.role,
        full_name=profile.full_name,
        cefr_level=profile.cefr_level,
        xp_points=profile.xp_points,
        explanation_language=pref.explanation_language,
        feedback_mode=pref.feedback_mode,
        theme_mode=pref.theme_mode,
        daily_goal_minutes=pref.daily_goal_minutes,
        current_streak=streak.current_streak,
        longest_streak=streak.longest_streak,
        subscription_tier=sub.tier,
    )


@router.patch("/me", response_model=UserMeResponse)
async def update_me(
    payload: UserUpdateRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    profile = (await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))).scalar_one()
    pref = (await db.execute(select(UserPreference).where(UserPreference.user_id == current_user.id))).scalar_one()

    if payload.full_name is not None:
        profile.full_name = payload.full_name.strip()
    if payload.explanation_language is not None:
        pref.explanation_language = payload.explanation_language
    if payload.feedback_mode is not None:
        pref.feedback_mode = payload.feedback_mode
    if payload.theme_mode is not None:
        pref.theme_mode = payload.theme_mode
    if payload.daily_goal_minutes is not None:
        pref.daily_goal_minutes = payload.daily_goal_minutes
    if payload.voice_processing_accepted is not None:
        consent = (await db.execute(select(UserConsent).where(UserConsent.user_id == current_user.id))).scalar_one()
        consent.voice_processing_accepted = payload.voice_processing_accepted

    await db.commit()
    return await get_me(current_user=current_user, db=db)


@router.delete("/me", status_code=status.HTTP_204_NO_CONTENT)
async def delete_me(current_user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    await db.delete(current_user)
    await db.commit()
    return None
