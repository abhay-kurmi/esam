import uuid
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.deps import get_current_user
from app.models.models import Course, GrammarCorrection, Lesson, LessonProgress, User, UserProfile
from app.schemas.schemas import GrammarCheckRequest, GrammarPracticeRequest
from app.services.ai_providers import get_llm_provider

router = APIRouter(prefix="/grammar", tags=["Grammar"])


@router.get("/topics")
async def list_grammar_topics(db: AsyncSession = Depends(get_db)):
    course = (await db.execute(select(Course).where(Course.skill_type == "grammar"))).scalar_one_or_none()
    if course is None:
        return []
    lessons = (
        await db.execute(select(Lesson).where(Lesson.course_id == course.id).order_by(Lesson.order_index))
    ).scalars().all()
    return [
        {
            "id": str(l.id),
            "title": l.title,
            "slug": l.topic_slug,
            "summary": l.content_json.get("summary", ""),
            "hindi_explanation": l.hindi_explanation,
            "order_index": l.order_index,
        }
        for l in lessons
    ]


@router.get("/topics/{topic_id}")
async def get_grammar_topic(topic_id: uuid.UUID, db: AsyncSession = Depends(get_db)):
    lesson = (await db.execute(select(Lesson).where(Lesson.id == topic_id))).scalar_one_or_none()
    if lesson is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Grammar topic not found")
    return {
        "id": str(lesson.id),
        "title": lesson.title,
        "slug": lesson.topic_slug,
        "hindi_explanation": lesson.hindi_explanation,
        "content": lesson.content_json,
    }


@router.post("/check")
async def check_grammar(
    payload: GrammarCheckRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    system_prompt = (
        "You are an expert English grammar teacher. "
        f"Explain in '{payload.explanation_language}' ('en' or 'hi' Hindi). "
        "Return strict JSON with keys: original_sentence, corrected_sentence, error_category, "
        "explanation, better_expression, example_sentence."
    )
    llm = get_llm_provider()
    result = await llm.generate_json(system_prompt=system_prompt, user_prompt=payload.text)

    db.add(
        GrammarCorrection(
            user_id=current_user.id,
            source_type="grammar_checker",
            original_text=payload.text,
            corrected_text=result.get("corrected_sentence", payload.text),
            error_category=result.get("error_category", "grammar"),
            explanation=result.get("explanation", ""),
            better_expression=result.get("better_expression", ""),
            example_sentence=result.get("example_sentence", ""),
        )
    )
    await db.commit()
    return result


@router.post("/practice")
async def submit_grammar_practice(
    payload: GrammarPracticeRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    lesson = (await db.execute(select(Lesson).where(Lesson.id == payload.topic_id))).scalar_one_or_none()
    if lesson is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Grammar topic not found")

    quiz = lesson.content_json.get("quiz", [])
    if not quiz:
        score = 100
    else:
        correct = sum(
            1
            for idx, q in enumerate(quiz)
            if idx < len(payload.answers) and payload.answers[idx] == q.get("correct_index", 0)
        )
        score = round((correct / len(quiz)) * 100)

    prog = (
        await db.execute(
            select(LessonProgress).where(
                LessonProgress.user_id == current_user.id,
                LessonProgress.lesson_id == lesson.id,
            )
        )
    ).scalar_one_or_none()
    if prog is None:
        prog = LessonProgress(user_id=current_user.id, lesson_id=lesson.id, status="completed", score=score)
        db.add(prog)
    else:
        prog.status = "completed"
        prog.score = max(prog.score, score)

    profile = (await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))).scalar_one()
    profile.xp_points += 25
    await db.commit()
    return {"topic_id": str(lesson.id), "score": score, "passed": score >= 70}
