import uuid
from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.deps import get_current_user
from app.models.models import (
    AssessmentResult,
    Course,
    LearningLevel,
    Lesson,
    PlacementTest,
    User,
    UserProfile,
)
from app.schemas.schemas import (
    AssessmentRequest,
    AssessmentResponse,
    PlacementTestRequest,
    PlacementTestResponse,
)

router = APIRouter(tags=["Learning Engine"])

PLACEMENT_ANSWER_KEY = {
    "q1": 1,  # A1
    "q2": 2,  # A2
    "q3": 0,  # B1
    "q4": 2,  # B2
    "q5": 1,  # C1
    "q6": 0,  # C2
}

LEVEL_ORDER = ["A1", "A2", "B1", "B2", "C1", "C2"]


@router.get("/levels")
async def list_levels(db: AsyncSession = Depends(get_db)):
    res = await db.execute(select(LearningLevel).order_by(LearningLevel.order_index))
    levels = res.scalars().all()
    return [
        {
            "id": str(lvl.id),
            "code": lvl.code,
            "title": lvl.title,
            "description": lvl.description,
            "order_index": lvl.order_index,
            "required_score": lvl.required_score,
        }
        for lvl in levels
    ]


@router.get("/courses")
async def list_courses(
    level_code: str | None = Query(default=None),
    skill_type: str | None = Query(default=None),
    db: AsyncSession = Depends(get_db),
):
    stmt = select(Course).order_by(Course.order_index)
    if level_code:
        lvl_res = await db.execute(select(LearningLevel).where(LearningLevel.code == level_code.upper()))
        lvl = lvl_res.scalar_one_or_none()
        if lvl:
            stmt = stmt.where(Course.level_id == lvl.id)
    if skill_type:
        stmt = stmt.where(Course.skill_type == skill_type)
    courses = (await db.execute(stmt)).scalars().all()
    return [
        {
            "id": str(c.id),
            "level_id": str(c.level_id),
            "title": c.title,
            "skill_type": c.skill_type,
            "description": c.description,
            "order_index": c.order_index,
        }
        for c in courses
    ]


@router.get("/lessons")
async def list_lessons(
    course_id: uuid.UUID | None = Query(default=None),
    limit: int = Query(default=50, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    db: AsyncSession = Depends(get_db),
):
    stmt = select(Lesson).order_by(Lesson.order_index).offset(offset).limit(limit)
    if course_id:
        stmt = stmt.where(Lesson.course_id == course_id)
    lessons = (await db.execute(stmt)).scalars().all()
    return [
        {
            "id": str(l.id),
            "course_id": str(l.course_id),
            "title": l.title,
            "topic_slug": l.topic_slug,
            "hindi_explanation": l.hindi_explanation,
            "order_index": l.order_index,
        }
        for l in lessons
    ]


@router.get("/lessons/{lesson_id}")
async def get_lesson(lesson_id: uuid.UUID, db: AsyncSession = Depends(get_db)):
    res = await db.execute(select(Lesson).where(Lesson.id == lesson_id))
    lesson = res.scalar_one_or_none()
    if lesson is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Lesson not found")
    return {
        "id": str(lesson.id),
        "course_id": str(lesson.course_id),
        "title": lesson.title,
        "topic_slug": lesson.topic_slug,
        "hindi_explanation": lesson.hindi_explanation,
        "content": lesson.content_json,
        "order_index": lesson.order_index,
    }


@router.post("/placement-test", response_model=PlacementTestResponse)
async def submit_placement_test(
    payload: PlacementTestRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    correct = 0
    total = len(payload.answers)
    for ans in payload.answers:
        expected = PLACEMENT_ANSWER_KEY.get(ans.question_id)
        if expected is not None and ans.selected_option == expected:
            correct += 1
        elif expected is None and ans.selected_option == 0:
            correct += 1

    score = round((correct / max(total, 1)) * 100)
    if score >= 90:
        level = "C1"
    elif score >= 75:
        level = "B2"
    elif score >= 55:
        level = "B1"
    elif score >= 35:
        level = "A2"
    else:
        level = "A1"

    test_row = PlacementTest(
        user_id=current_user.id,
        answers_json={"answers": [a.model_dump() for a in payload.answers]},
        score=score,
        assigned_level=level,
    )
    db.add(test_row)

    profile = (await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))).scalar_one()
    profile.cefr_level = level
    profile.xp_points += 50
    await db.commit()

    return PlacementTestResponse(
        score=score,
        assigned_level=level,
        summary=f"Placed at CEFR {level} based on {correct}/{total} demonstrated items.",
    )


@router.post("/assessments", response_model=AssessmentResponse)
async def submit_assessment(
    payload: AssessmentRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    lvl_res = await db.execute(select(LearningLevel).where(LearningLevel.code == payload.level_code))
    lvl = lvl_res.scalar_one_or_none()
    required = lvl.required_score if lvl else 75
    passed = payload.score >= required

    result = AssessmentResult(
        user_id=current_user.id,
        level_code=payload.level_code,
        skill_type=payload.skill_type,
        score=payload.score,
        passed=passed,
        feedback_json={"required_score": required, "demonstrated_ability": passed},
    )
    db.add(result)

    promoted_to = None
    profile = (await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))).scalar_one()
    if passed and profile.cefr_level == payload.level_code:
        idx = LEVEL_ORDER.index(payload.level_code)
        if idx + 1 < len(LEVEL_ORDER):
            promoted_to = LEVEL_ORDER[idx + 1]
            profile.cefr_level = promoted_to
            profile.xp_points += 100

    await db.commit()
    return AssessmentResponse(
        id=result.id,
        level_code=result.level_code,
        skill_type=result.skill_type,
        score=result.score,
        passed=result.passed,
        promoted_to_level=promoted_to,
    )
