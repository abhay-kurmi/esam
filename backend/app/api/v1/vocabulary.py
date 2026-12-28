from datetime import datetime, timedelta, timezone
import uuid

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.deps import get_current_user
from app.models.models import PronunciationResult, User, UserVocabulary, VocabularyWord
from app.schemas.schemas import (
    PronunciationAnalyzeRequest,
    VocabularyReviewRequest,
    VocabularySaveRequest,
)
from app.services.ai_providers import analyze_pronunciation_capabilities

router = APIRouter(tags=["Vocabulary & Pronunciation"])


@router.get("/vocabulary")
async def list_vocabulary(
    cefr_level: str | None = Query(default=None),
    saved_only: bool = Query(default=False),
    limit: int = Query(default=50, ge=1, le=100),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    saved_rows = (
        await db.execute(select(UserVocabulary).where(UserVocabulary.user_id == current_user.id))
    ).scalars().all()
    saved_map = {uv.word_id: uv for uv in saved_rows}

    stmt = select(VocabularyWord).limit(limit)
    if cefr_level:
        stmt = stmt.where(VocabularyWord.cefr_level == cefr_level.upper())
    words = (await db.execute(stmt)).scalars().all()

    result = []
    for w in words:
        uv = saved_map.get(w.id)
        is_saved = uv is not None and uv.is_saved
        if saved_only and not is_saved:
            continue
        result.append(
            {
                "id": str(w.id),
                "word": w.word,
                "cefr_level": w.cefr_level,
                "part_of_speech": w.part_of_speech,
                "meaning_en": w.meaning_en,
                "meaning_hi": w.meaning_hi,
                "synonyms": w.synonyms_json,
                "antonyms": w.antonyms_json,
                "example_sentence": w.example_sentence,
                "is_word_of_day": w.is_word_of_day,
                "is_saved": is_saved,
                "mastery_level": uv.mastery_level if uv else 0,
                "next_review_at": uv.next_review_at.isoformat() if uv else None,
            }
        )
    return result


@router.post("/vocabulary/save", status_code=status.HTTP_201_CREATED)
async def save_vocabulary_word(
    payload: VocabularySaveRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    word = (await db.execute(select(VocabularyWord).where(VocabularyWord.id == payload.word_id))).scalar_one_or_none()
    if word is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Vocabulary word not found")

    uv = (
        await db.execute(
            select(UserVocabulary).where(
                UserVocabulary.user_id == current_user.id,
                UserVocabulary.word_id == payload.word_id,
            )
        )
    ).scalar_one_or_none()
    if uv is None:
        uv = UserVocabulary(user_id=current_user.id, word_id=payload.word_id, is_saved=True)
        db.add(uv)
    else:
        uv.is_saved = True
    await db.commit()
    return {"word_id": str(payload.word_id), "is_saved": True}


@router.delete("/vocabulary/{word_id}", status_code=status.HTTP_200_OK)
async def remove_vocabulary_word(
    word_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    uv = (
        await db.execute(
            select(UserVocabulary).where(
                UserVocabulary.user_id == current_user.id,
                UserVocabulary.word_id == word_id,
            )
        )
    ).scalar_one_or_none()
    if uv:
        await db.delete(uv)
        await db.commit()
    return {"word_id": str(word_id), "is_saved": False}


@router.post("/vocabulary/{word_id}/review")
async def review_vocabulary_sm2(
    word_id: uuid.UUID,
    payload: VocabularyReviewRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """SM-2 Spaced Repetition scheduler."""
    uv = (
        await db.execute(
            select(UserVocabulary).where(
                UserVocabulary.user_id == current_user.id,
                UserVocabulary.word_id == word_id,
            )
        )
    ).scalar_one_or_none()
    if uv is None:
        uv = UserVocabulary(user_id=current_user.id, word_id=word_id, is_saved=True)
        db.add(uv)

    q = payload.quality
    if q < 3:
        uv.interval_days = 1
        uv.mastery_level = max(0, uv.mastery_level - 1)
    else:
        uv.mastery_level = min(5, uv.mastery_level + 1)
        if uv.interval_days <= 1:
            uv.interval_days = 6
        else:
            uv.interval_days = round(uv.interval_days * uv.ease_factor)

    uv.ease_factor = max(1.3, uv.ease_factor + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02)))
    uv.next_review_at = datetime.now(timezone.utc) + timedelta(days=uv.interval_days)
    await db.commit()
    return {
        "word_id": str(word_id),
        "mastery_level": uv.mastery_level,
        "interval_days": uv.interval_days,
        "next_review_at": uv.next_review_at.isoformat(),
    }


@router.post("/pronunciation/analyze")
async def analyze_pronunciation(
    payload: PronunciationAnalyzeRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    analysis = analyze_pronunciation_capabilities(payload.target_text, payload.transcript)
    rec = PronunciationResult(
        user_id=current_user.id,
        target_text=payload.target_text,
        transcript=analysis["transcript"],
        clarity_feedback=analysis["clarity_feedback"],
        stress_feedback=analysis["stress_feedback"],
        phoneme_json=analysis["phoneme_json"],
        provider_name=analysis["provider_name"],
    )
    db.add(rec)
    await db.commit()
    return {"id": str(rec.id), **analysis}
