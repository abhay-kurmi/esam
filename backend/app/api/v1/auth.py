from datetime import datetime, timezone
import uuid

from fastapi import APIRouter, Depends, HTTPException, Request, status
import jwt
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.database import get_db
from app.core.rate_limit import enforce_rate_limit
from app.core.security import (
    create_access_token,
    create_refresh_token,
    decode_token,
    hash_password,
    verify_password,
)
from app.models.models import (
    AuditLog,
    DailyStreak,
    Notification,
    RefreshToken,
    Subscription,
    User,
    UserConsent,
    UserPreference,
    UserProfile,
)
from app.schemas.schemas import LoginRequest, RefreshRequest, RegisterRequest, TokenResponse

router = APIRouter(prefix="/auth", tags=["Authentication"])


@router.post("/register", response_model=TokenResponse, status_code=status.HTTP_201_CREATED)
async def register(payload: RegisterRequest, request: Request, db: AsyncSession = Depends(get_db)):
    settings = get_settings()
    await enforce_rate_limit(request, scope="auth_register", limit=settings.AUTH_RATE_LIMIT_PER_MINUTE)

    if not payload.privacy_accepted:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Privacy consent is required.")

    existing = await db.execute(select(User).where(User.email == payload.email.lower()))
    if existing.scalar_one_or_none() is not None:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="An account with this email already exists.")

    user = User(
        email=payload.email.lower(),
        password_hash=hash_password(payload.password),
        role="learner",
        is_active=True,
    )
    db.add(user)
    await db.flush()

    db.add(UserProfile(user_id=user.id, full_name=payload.full_name.strip(), cefr_level="A1", xp_points=0))
    db.add(
        UserPreference(
            user_id=user.id,
            explanation_language=payload.explanation_language,
            feedback_mode="balanced",
            theme_mode="dark",
            daily_goal_minutes=15,
        )
    )
    db.add(DailyStreak(user_id=user.id, current_streak=0, longest_streak=0))
    db.add(Subscription(user_id=user.id, tier="free", status="active"))
    db.add(
        UserConsent(
            user_id=user.id,
            privacy_accepted=payload.privacy_accepted,
            voice_processing_accepted=payload.voice_processing_accepted,
        )
    )
    db.add(
        Notification(
            user_id=user.id,
            title="Welcome to ESAM!",
            body="Take your CEFR placement test to personalize your English learning path.",
            category="onboarding",
        )
    )

    access_token = create_access_token(str(user.id), user.role)
    refresh_token, jti, exp = create_refresh_token(str(user.id), user.role)
    db.add(RefreshToken(user_id=user.id, jti=jti, expires_at=exp))
    db.add(
        AuditLog(
            user_id=user.id,
            action="user_registered",
            resource_type="user",
            resource_id=str(user.id),
            ip_address=request.client.host if request.client else None,
        )
    )
    await db.commit()

    return TokenResponse(
        access_token=access_token,
        refresh_token=refresh_token,
        expires_in=settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60,
    )


@router.post("/login", response_model=TokenResponse)
async def login(payload: LoginRequest, request: Request, db: AsyncSession = Depends(get_db)):
    settings = get_settings()
    await enforce_rate_limit(request, scope="auth_login", limit=settings.AUTH_RATE_LIMIT_PER_MINUTE)

    res = await db.execute(select(User).where(User.email == payload.email.lower()))
    user = res.scalar_one_or_none()
    if user is None or not verify_password(payload.password, user.password_hash):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid email or password.")
    if not user.is_active:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Account is deactivated.")

    access_token = create_access_token(str(user.id), user.role)
    refresh_token, jti, exp = create_refresh_token(str(user.id), user.role)
    db.add(RefreshToken(user_id=user.id, jti=jti, expires_at=exp))
    db.add(
        AuditLog(
            user_id=user.id,
            action="user_login",
            resource_type="user",
            resource_id=str(user.id),
            ip_address=request.client.host if request.client else None,
        )
    )
    await db.commit()

    return TokenResponse(
        access_token=access_token,
        refresh_token=refresh_token,
        expires_in=settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60,
    )


@router.post("/refresh", response_model=TokenResponse)
async def refresh_tokens(payload: RefreshRequest, db: AsyncSession = Depends(get_db)):
    settings = get_settings()
    try:
        decoded = decode_token(payload.refresh_token)
    except jwt.PyJWTError:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid or expired refresh token.")

    if decoded.get("type") != "refresh":
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token type.")

    jti = decoded.get("jti")
    sub = decoded.get("sub")
    res = await db.execute(select(RefreshToken).where(RefreshToken.jti == jti, RefreshToken.revoked == False))
    stored = res.scalar_one_or_none()
    if stored is None or stored.expires_at.replace(tzinfo=timezone.utc) < datetime.now(timezone.utc):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Refresh token revoked or expired.")

    stored.revoked = True
    user_res = await db.execute(select(User).where(User.id == uuid.UUID(sub)))
    user = user_res.scalar_one_or_none()
    if user is None or not user.is_active:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User unavailable.")

    new_access = create_access_token(str(user.id), user.role)
    new_refresh, new_jti, new_exp = create_refresh_token(str(user.id), user.role)
    db.add(RefreshToken(user_id=user.id, jti=new_jti, expires_at=new_exp))
    await db.commit()

    return TokenResponse(
        access_token=new_access,
        refresh_token=new_refresh,
        expires_in=settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60,
    )


@router.post("/logout", status_code=status.HTTP_200_OK)
async def logout(payload: RefreshRequest, db: AsyncSession = Depends(get_db)):
    try:
        decoded = decode_token(payload.refresh_token)
        jti = decoded.get("jti")
        if jti:
            res = await db.execute(select(RefreshToken).where(RefreshToken.jti == jti))
            stored = res.scalar_one_or_none()
            if stored:
                stored.revoked = True
                await db.commit()
    except jwt.PyJWTError:
        pass
    return {"message": "Logged out successfully"}
