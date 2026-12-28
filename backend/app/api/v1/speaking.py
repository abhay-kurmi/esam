import uuid
from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.deps import get_current_user
from app.models.models import (
    Conversation,
    ConversationMessage,
    GrammarCorrection,
    User,
    UserPreference,
    UserProfile,
)
from app.schemas.schemas import (
    ConversationFeedbackRequest,
    CreateConversationRequest,
    SendMessageRequest,
    VoiceSessionRequest,
    VoiceTokenRequest,
)
from app.services.ai_providers import get_llm_provider, get_voice_provider

router = APIRouter(tags=["Speaking & Conversations"])


@router.post("/voice/session", status_code=status.HTTP_201_CREATED)
async def create_voice_session(
    payload: VoiceSessionRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    conv = Conversation(
        user_id=current_user.id,
        mode=payload.mode,
        feedback_mode=payload.feedback_mode,
        is_voice=True,
        status="active",
    )
    db.add(conv)
    await db.commit()
    return {
        "conversation_id": str(conv.id),
        "mode": conv.mode,
        "feedback_mode": conv.feedback_mode,
        "status": conv.status,
    }


@router.post("/voice/token")
async def issue_voice_token(
    payload: VoiceTokenRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    conv = (
        await db.execute(
            select(Conversation).where(
                Conversation.id == payload.conversation_id,
                Conversation.user_id == current_user.id,
            )
        )
    ).scalar_one_or_none()
    if conv is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Conversation not found")

    profile = (await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))).scalar_one()
    voice_provider = get_voice_provider()
    return await voice_provider.create_ephemeral_session(
        mode=conv.mode,
        cefr_level=profile.cefr_level,
        feedback_mode=conv.feedback_mode,
    )


@router.get("/conversations")
async def list_conversations(
    limit: int = Query(default=20, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    stmt = (
        select(Conversation)
        .where(Conversation.user_id == current_user.id)
        .order_by(Conversation.created_at.desc())
        .offset(offset)
        .limit(limit)
    )
    convs = (await db.execute(stmt)).scalars().all()
    return [
        {
            "id": str(c.id),
            "mode": c.mode,
            "feedback_mode": c.feedback_mode,
            "is_voice": c.is_voice,
            "duration_seconds": c.duration_seconds,
            "status": c.status,
            "created_at": c.created_at.isoformat(),
        }
        for c in convs
    ]


@router.post("/conversations", status_code=status.HTTP_201_CREATED)
async def create_conversation(
    payload: CreateConversationRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    conv = Conversation(
        user_id=current_user.id,
        mode=payload.mode,
        feedback_mode=payload.feedback_mode,
        is_voice=payload.is_voice,
        status="active",
    )
    db.add(conv)
    await db.flush()
    welcome = ConversationMessage(
        conversation_id=conv.id,
        sender="ai",
        content=f"Hello! I am ESAM, your AI English tutor. Let's practice {payload.mode.replace('_', ' ')}. How are you doing today?",
    )
    db.add(welcome)
    await db.commit()
    return {
        "id": str(conv.id),
        "mode": conv.mode,
        "feedback_mode": conv.feedback_mode,
        "welcome_message": welcome.content,
    }


@router.get("/conversations/{conversation_id}")
async def get_conversation(
    conversation_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    conv = (
        await db.execute(
            select(Conversation).where(
                Conversation.id == conversation_id,
                Conversation.user_id == current_user.id,
            )
        )
    ).scalar_one_or_none()
    if conv is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Conversation not found")

    msgs = (
        await db.execute(
            select(ConversationMessage)
            .where(ConversationMessage.conversation_id == conv.id)
            .order_by(ConversationMessage.created_at)
        )
    ).scalars().all()

    return {
        "id": str(conv.id),
        "mode": conv.mode,
        "feedback_mode": conv.feedback_mode,
        "is_voice": conv.is_voice,
        "duration_seconds": conv.duration_seconds,
        "status": conv.status,
        "messages": [
            {
                "id": str(m.id),
                "sender": m.sender,
                "content": m.content,
                "correction": m.correction_json,
                "created_at": m.created_at.isoformat(),
            }
            for m in msgs
        ],
    }


@router.post("/conversations/{conversation_id}/messages")
async def send_conversation_message(
    conversation_id: uuid.UUID,
    payload: SendMessageRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    conv = (
        await db.execute(
            select(Conversation).where(
                Conversation.id == conversation_id,
                Conversation.user_id == current_user.id,
            )
        )
    ).scalar_one_or_none()
    if conv is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Conversation not found")

    profile = (await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))).scalar_one()
    pref = (await db.execute(select(UserPreference).where(UserPreference.user_id == current_user.id))).scalar_one()

    user_msg = ConversationMessage(conversation_id=conv.id, sender="user", content=payload.content)
    db.add(user_msg)
    await db.flush()

    system_prompt = (
        "You are ESAM, a patient, encouraging AI English teacher. "
        f"Learner CEFR level: {profile.cefr_level}. Mode: {conv.mode}. Feedback: {conv.feedback_mode}. "
        f"Explanation language: {pref.explanation_language}. "
        "Return strict JSON with keys: reply (string), correction (null or object with "
        "original_sentence, corrected_sentence, error_category, explanation, better_expression, example_sentence)."
    )
    llm = get_llm_provider()
    ai_json = await llm.generate_json(system_prompt=system_prompt, user_prompt=payload.content)

    correction = ai_json.get("correction")
    if isinstance(correction, dict) and correction.get("corrected_sentence"):
        db.add(
            GrammarCorrection(
                user_id=current_user.id,
                source_type="chat",
                original_text=correction.get("original_sentence", payload.content),
                corrected_text=correction["corrected_sentence"],
                error_category=correction.get("error_category", "grammar"),
                explanation=correction.get("explanation", ""),
                better_expression=correction.get("better_expression", ""),
                example_sentence=correction.get("example_sentence", ""),
            )
        )

    ai_msg = ConversationMessage(
        conversation_id=conv.id,
        sender="ai",
        content=ai_json.get("reply", "Let's continue practicing!"),
        correction_json=correction,
    )
    db.add(ai_msg)
    await db.commit()

    return {
        "user_message_id": str(user_msg.id),
        "ai_message_id": str(ai_msg.id),
        "reply": ai_msg.content,
        "correction": correction,
    }


@router.post("/conversations/{conversation_id}/feedback")
async def finalize_conversation_feedback(
    conversation_id: uuid.UUID,
    payload: ConversationFeedbackRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    conv = (
        await db.execute(
            select(Conversation).where(
                Conversation.id == conversation_id,
                Conversation.user_id == current_user.id,
            )
        )
    ).scalar_one_or_none()
    if conv is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Conversation not found")

    conv.duration_seconds = payload.duration_seconds
    conv.status = "completed"
    profile = (await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))).scalar_one()
    profile.xp_points += max(10, payload.duration_seconds // 15)
    await db.commit()
    return {"status": "completed", "duration_seconds": conv.duration_seconds}
