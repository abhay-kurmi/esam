from functools import lru_cache
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    APP_NAME: str = "ESAM"
    APP_ENV: str = "development"
    DEBUG: bool = False
    API_V1_PREFIX: str = "/api/v1"
    CORS_ORIGINS: str = "http://localhost:3000,http://localhost:8080"

    # Security
    JWT_SECRET_KEY: str = "esam-dev-secret-change-in-production-64-chars-minimum-0123456789abcdef"
    JWT_ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 30
    REFRESH_TOKEN_EXPIRE_DAYS: int = 14
    ADMIN_EMAIL: str = "admin@esam.app"
    ADMIN_PASSWORD: str = "EsamAdmin!2026"

    # Database & Redis
    DATABASE_URL: str = "sqlite+aiosqlite:///./esam.db"
    REDIS_URL: str = ""

    # AI Providers
    LLM_PROVIDER: str = "openai"
    LLM_API_KEY: str = ""
    LLM_MODEL: str = "gpt-4o-mini"
    LLM_TIMEOUT_SECONDS: int = 30

    VOICE_PROVIDER: str = "openai_realtime"
    VOICE_API_KEY: str = ""
    VOICE_MODEL: str = "gpt-4o-realtime-preview"
    VOICE_SESSION_TTL_SECONDS: int = 600

    SPEECH_PROVIDER: str = "openai"
    SPEECH_API_KEY: str = ""
    PRONUNCIATION_PROVIDER: str = "azure_speech"
    PRONUNCIATION_API_KEY: str = ""
    PRONUNCIATION_REGION: str = "eastus"

    # Rate limits & Quotas
    RATE_LIMIT_PER_MINUTE: int = 120
    AUTH_RATE_LIMIT_PER_MINUTE: int = 20
    FREE_DAILY_AI_MESSAGES: int = 30
    FREE_DAILY_VOICE_MINUTES: int = 10


@lru_cache
def get_settings() -> Settings:
    return Settings()
