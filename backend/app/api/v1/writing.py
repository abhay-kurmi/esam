from fastapi import APIRouter, Depends, Query
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.deps import get_current_user
from app.models.models import User, UserProfile, WritingSubmission
from app.schemas.schemas import WritingAnalyzeRequest
from app.services.ai_providers import get_llm_provider

router = APIRouter(prefix="/writing", tags=["Writing Laboratory"])


@router.post("/analyze")
async def analyze_writing(
    payload: WritingAnalyzeRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    system_prompt = (
        "You are an expert English writing coach. Analyze grammar, spelling, vocabulary, sentence structure, "
        "clarity, punctuation, tone, and coherence while preserving the writer's original meaning. "
        f"Provide explanations in '{payload.explanation_language}' ('en' or 'hi'). "
        "Return strict JSON with keys: corrected_text (string), score (int 0-100), "
        "strengths (list[str]), improvements (list[str]), detailed_notes (object)."
    )
    llm = get_llm_provider()
    ai_res = await llm.generate_json(
        system_prompt=system_prompt,
        user_prompt=f"Activity: {payload.activity_type}\n\nText:\n{payload.text}",
    )

    score = int(ai_res.get("score", 80))
    corrected = ai_res.get("corrected_text", payload.text)

    sub = WritingSubmission(
        user_id=current_user.id,
        activity_type=payload.activity_type,
        original_text=payload.text,
        corrected_text=corrected,
        analysis_json=ai_res,
        score=score,
    )
    db.add(sub)
    profile = (await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))).scalar_one()
    profile.xp_points += 30
    await db.commit()

    return {
        "id": str(sub.id),
        "activity_type": sub.activity_type,
        "original_text": sub.original_text,
        "corrected_text": sub.corrected_text,
        "score": sub.score,
        "analysis": sub.analysis_json,
    }


@router.get("/history")
async def writing_history(
    limit: int = Query(default=20, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    rows = (
        await db.execute(
            select(WritingSubmission)
            .where(WritingSubmission.user_id == current_user.id)
            .order_by(WritingSubmission.created_at.desc())
            .offset(offset)
            .limit(limit)
        )
    ).scalars().all()
    return [
        {
            "id": str(r.id),
            "activity_type": r.activity_type,
            "original_text": r.original_text,
            "corrected_text": r.corrected_text,
            "score": r.score,
            "analysis": r.analysis_json,
            "created_at": r.created_at.isoformat(),
        }
        for r in rows
    ]
