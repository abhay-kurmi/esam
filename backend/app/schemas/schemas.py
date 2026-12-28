from datetime import date, datetime
from typing import Any, Literal, Optional
import uuid

from pydantic import BaseModel, EmailStr, Field


# --- Auth ---
class RegisterRequest(BaseModel):
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)
    full_name: str = Field(min_length=2, max_length=120)
    explanation_language: Literal["en", "hi"] = "en"
    privacy_accepted: bool = True
    voice_processing_accepted: bool = False


class LoginRequest(BaseModel):
    email: EmailStr
    password: str = Field(min_length=1, max_length=128)


class RefreshRequest(BaseModel):
    refresh_token: str


class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: int


# --- Users ---
class UserMeResponse(BaseModel):
    id: uuid.UUID
    email: EmailStr
    role: str
    full_name: str
    cefr_level: str
    xp_points: int
    explanation_language: str
    feedback_mode: str
    theme_mode: str
    daily_goal_minutes: int
    current_streak: int
    longest_streak: int
    subscription_tier: str


class UserUpdateRequest(BaseModel):
    full_name: Optional[str] = Field(default=None, min_length=2, max_length=120)
    explanation_language: Optional[Literal["en", "hi"]] = None
    feedback_mode: Optional[Literal["gentle", "balanced", "strict"]] = None
    theme_mode: Optional[Literal["dark", "light"]] = None
    daily_goal_minutes: Optional[int] = Field(default=None, ge=5, le=180)
    voice_processing_accepted: Optional[bool] = None


# --- Learning & Placement ---
class PlacementAnswer(BaseModel):
    question_id: str
    selected_option: int


class PlacementTestRequest(BaseModel):
    answers: list[PlacementAnswer] = Field(min_length=5, max_length=20)


class PlacementTestResponse(BaseModel):
    score: int
    assigned_level: str
    summary: str


class AssessmentRequest(BaseModel):
    level_code: Literal["A1", "A2", "B1", "B2", "C1", "C2"]
    skill_type: Literal["speaking", "listening", "reading", "writing", "grammar", "vocabulary", "pronunciation"]
    score: int = Field(ge=0, le=100)


class AssessmentResponse(BaseModel):
    id: uuid.UUID
    level_code: str
    skill_type: str
    score: int
    passed: bool
    promoted_to_level: Optional[str] = None


# --- Speaking & Chat ---
class VoiceSessionRequest(BaseModel):
    mode: str = "free_conversation"
    feedback_mode: Literal["gentle", "balanced", "strict"] = "balanced"


class VoiceTokenRequest(BaseModel):
    conversation_id: uuid.UUID


class CreateConversationRequest(BaseModel):
    mode: str = "free_conversation"
    feedback_mode: Literal["gentle", "balanced", "strict"] = "balanced"
    is_voice: bool = False


class SendMessageRequest(BaseModel):
    content: str = Field(min_length=1, max_length=4000)


class CorrectionFeedback(BaseModel):
    original_sentence: str
    corrected_sentence: str
    error_category: str
    explanation: str
    better_expression: str = ""
    example_sentence: str = ""


class ConversationFeedbackRequest(BaseModel):
    duration_seconds: int = Field(ge=0, le=7200)
    transcript_summary: Optional[str] = None


# --- Grammar ---
class GrammarCheckRequest(BaseModel):
    text: str = Field(min_length=1, max_length=2000)
    explanation_language: Literal["en", "hi"] = "en"


class GrammarPracticeRequest(BaseModel):
    topic_id: uuid.UUID
    answers: list[int] = Field(min_length=1, max_length=20)


# --- Writing ---
class WritingAnalyzeRequest(BaseModel):
    activity_type: str = Field(min_length=2, max_length=48)
    text: str = Field(min_length=10, max_length=10000)
    explanation_language: Literal["en", "hi"] = "en"


# --- Vocabulary & Pronunciation ---
class VocabularySaveRequest(BaseModel):
    word_id: uuid.UUID


class VocabularyReviewRequest(BaseModel):
    quality: int = Field(ge=0, le=5)


class PronunciationAnalyzeRequest(BaseModel):
    target_text: str = Field(min_length=1, max_length=1000)
    transcript: Optional[str] = None
    audio_base64: Optional[str] = None


# --- Progress & Subscriptions ---
class ProgressCompleteRequest(BaseModel):
    lesson_id: Optional[uuid.UUID] = None
    minutes_spent: int = Field(default=5, ge=1, le=240)
    xp_earned: int = Field(default=20, ge=0, le=500)


class SubscriptionVerifyRequest(BaseModel):
    plan: Literal["free", "pro_monthly", "pro_yearly"]
    purchase_token: str = Field(min_length=6, max_length=512)


class SupportReportRequest(BaseModel):
    category: Literal["bug", "abuse", "billing", "feedback"]
    subject: str = Field(min_length=3, max_length=120)
    description: str = Field(min_length=10, max_length=2000)
