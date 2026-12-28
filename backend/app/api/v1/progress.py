from datetime import date, timedelta

from fastapi import APIRouter, Depends
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.deps import get_current_user
from app.models.models import (
    AssessmentResult,
    Conversation,
    DailyStreak,
    LearningGoal,
    LessonProgress,
    User,
    UserProfile,
    UserVocabulary,
    WritingSubmission,
)
from app.schemas.schemas import ProgressCompleteRequest

router = APIRouter(prefix="/progress", tags=["Progress & Analytics"])


@router.get("/summary")
async def progress_summary(current_user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    profile = (await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))).scalar_one()
    streak = (await db.execute(select(DailyStreak).where(DailyStreak.user_id == current_user.id))).scalar_one()

    lessons_done = (
        await db.execute(
            select(func.count(LessonProgress.id)).where(
                LessonProgress.user_id == current_user.id,
                LessonProgress.status == "completed",
            )
        )
    ).scalar() or 0
    conversations_count = (
        await db.execute(select(func.count(Conversation.id)).where(Conversation.user_id == current_user.id))
    ).scalar() or 0
    writing_count = (
        await db.execute(select(func.count(WritingSubmission.id)).where(WritingSubmission.user_id == current_user.id))
    ).scalar() or 0
    saved_words = (
        await db.execute(select(func.count(UserVocabulary.id)).where(UserVocabulary.user_id == current_user.id))
    ).scalar() or 0

    today = date.today()
    goal = (
        await db.execute(
            select(LearningGoal).where(LearningGoal.user_id == current_user.id, LearningGoal.goal_date == today)
        )
    ).scalar_one_or_none()

    return {
        "cefr_level": profile.cefr_level,
        "xp_points": profile.xp_points,
        "current_streak": streak.current_streak,
        "longest_streak": streak.longest_streak,
        "lessons_completed": lessons_done,
        "conversations_count": conversations_count,
        "writing_submissions": writing_count,
        "saved_words": saved_words,
        "today_minutes": goal.completed_minutes if goal else 0,
        "daily_target_minutes": goal.target_minutes if goal else 15,
    }


@router.get("/weekly")
async def progress_weekly(current_user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    today = date.today()
    start_day = today - timedelta(days=6)
    goals = (
        await db.execute(
            select(LearningGoal).where(
                LearningGoal.user_id == current_user.id,
                LearningGoal.goal_date >= start_day,
            )
        )
    ).scalars().all()
    by_date = {g.goal_date: g for g in goals}
    days = []
    for i in range(7):
        d = start_day + timedelta(days=i)
        g = by_date.get(d)
        days.append(
            {
                "date": d.isoformat(),
                "minutes": g.completed_minutes if g else 0,
                "xp": g.xp_earned if g else 0,
            }
        )
    return {"days": days}


@router.get("/skills")
async def progress_skills(current_user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    assessments = (
        await db.execute(select(AssessmentResult).where(AssessmentResult.user_id == current_user.id))
    ).scalars().all()
    skills = {s: 0 for s in ["speaking", "listening", "reading", "writing", "grammar", "vocabulary", "pronunciation"]}
    for a in assessments:
        skills[a.skill_type] = max(skills.get(a.skill_type, 0), a.score)
    return {"skills": skills}


@router.post("/complete")
async def complete_progress(
    payload: ProgressCompleteRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    today = date.today()
    goal = (
        await db.execute(
            select(LearningGoal).where(LearningGoal.user_id == current_user.id, LearningGoal.goal_date == today)
        )
    ).scalar_one_or_none()
    if goal is None:
        goal = LearningGoal(
            user_id=current_user.id,
            goal_date=today,
            completed_minutes=payload.minutes_spent,
            xp_earned=payload.xp_earned,
        )
        db.add(goal)
    else:
        goal.completed_minutes += payload.minutes_spent
        goal.xp_earned += payload.xp_earned

    streak = (await db.execute(select(DailyStreak).where(DailyStreak.user_id == current_user.id))).scalar_one()
    if streak.last_activity_date != today:
        if streak.last_activity_date == today - timedelta(days=1):
            streak.current_streak += 1
        else:
            streak.current_streak = 1
        streak.longest_streak = max(streak.longest_streak, streak.current_streak)
        streak.last_activity_date = today

    profile = (await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))).scalar_one()
    profile.xp_points += payload.xp_earned
    await db.commit()

    return {
        "today_minutes": goal.completed_minutes,
        "current_streak": streak.current_streak,
        "xp_points": profile.xp_points,
    }
