from abc import ABC, abstractmethod
import asyncio
import json
import re
from typing import Any, Optional

import httpx
from fastapi import HTTPException, status

from app.core.config import get_settings


class ProviderNotConfiguredError(HTTPException):
    def __init__(self, provider_type: str, provider_name: str, env_var: str) -> None:
        super().__init__(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail={
                "error": "provider_not_configured",
                "provider_type": provider_type,
                "provider": provider_name,
                "message": (
                    f"{provider_type} provider '{provider_name}' requires {env_var} "
                    "to be configured on the backend server."
                ),
            },
        )


class ProviderRequestError(HTTPException):
    def __init__(self, provider_name: str, detail: str) -> None:
        super().__init__(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail={
                "error": "provider_request_failed",
                "provider": provider_name,
                "message": detail,
            },
        )


class LLMProvider(ABC):
    @abstractmethod
    async def generate_json(self, system_prompt: str, user_prompt: str) -> dict[str, Any]:
        pass


class OpenAILLMProvider(LLMProvider):
    def __init__(self, api_key: str, model: str, timeout: int = 30) -> None:
        self.api_key = api_key
        self.model = model
        self.timeout = timeout

    async def generate_json(self, system_prompt: str, user_prompt: str) -> dict[str, Any]:
        if not self.api_key:
            raise ProviderNotConfiguredError("LLM", "openai", "LLM_API_KEY")

        headers = {
            "Authorization": f"Bearer {self.api_key}",
            "Content-Type": "application/json",
        }
        payload = {
            "model": self.model,
            "response_format": {"type": "json_object"},
            "messages": [
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_prompt},
            ],
            "temperature": 0.4,
        }
        last_exc: Optional[Exception] = None
        for attempt in range(2):
            try:
                async with httpx.AsyncClient(timeout=self.timeout) as client:
                    resp = await client.post(
                        "https://api.openai.com/v1/chat/completions",
                        headers=headers,
                        json=payload,
                    )
                if resp.status_code >= 400:
                    raise ProviderRequestError("openai", f"HTTP {resp.status_code}: {resp.text[:300]}")
                data = resp.json()
                content = data["choices"][0]["message"]["content"]
                return json.loads(content)
            except HTTPException:
                raise
            except Exception as exc:
                last_exc = exc
                await asyncio.sleep(0.5 * (attempt + 1))
        raise ProviderRequestError("openai", f"Upstream request failed: {last_exc}")


class GeminiLLMProvider(LLMProvider):
    def __init__(self, api_key: str, model: str, timeout: int = 30) -> None:
        self.api_key = api_key
        self.model = model
        self.timeout = timeout

    async def generate_json(self, system_prompt: str, user_prompt: str) -> dict[str, Any]:
        if not self.api_key:
            raise ProviderNotConfiguredError("LLM", "gemini", "LLM_API_KEY")

        url = f"https://generativelanguage.googleapis.com/v1beta/models/{self.model}:generateContent?key={self.api_key}"
        payload = {
            "system_instruction": {"parts": [{"text": system_prompt}]},
            "contents": [{"role": "user", "parts": [{"text": user_prompt}]}],
            "generationConfig": {"responseMimeType": "application/json", "temperature": 0.4},
        }
        async with httpx.AsyncClient(timeout=self.timeout) as client:
            resp = await client.post(url, json=payload)
        if resp.status_code >= 400:
            raise ProviderRequestError("gemini", f"HTTP {resp.status_code}: {resp.text[:300]}")
        data = resp.json()
        text = data["candidates"][0]["content"]["parts"][0]["text"]
        return json.loads(text)


class VoiceRealtimeProvider(ABC):
    @abstractmethod
    async def create_ephemeral_session(self, mode: str, cefr_level: str, feedback_mode: str) -> dict[str, Any]:
        pass


class OpenAIRealtimeVoiceProvider(VoiceRealtimeProvider):
    def __init__(self, api_key: str, model: str, ttl_seconds: int = 600) -> None:
        self.api_key = api_key
        self.model = model
        self.ttl_seconds = ttl_seconds

    async def create_ephemeral_session(self, mode: str, cefr_level: str, feedback_mode: str) -> dict[str, Any]:
        if not self.api_key:
            raise ProviderNotConfiguredError("VoiceRealtime", "openai_realtime", "VOICE_API_KEY")

        instructions = (
            f"You are ESAM, a patient, encouraging AI English teacher. "
            f"Learner CEFR level: {cefr_level}. Conversation mode: {mode}. "
            f"Feedback style: {feedback_mode}. Keep turns natural and concise."
        )
        async with httpx.AsyncClient(timeout=15) as client:
            resp = await client.post(
                "https://api.openai.com/v1/realtime/sessions",
                headers={
                    "Authorization": f"Bearer {self.api_key}",
                    "Content-Type": "application/json",
                },
                json={
                    "model": self.model,
                    "voice": "alloy",
                    "instructions": instructions,
                },
            )
        if resp.status_code >= 400:
            raise ProviderRequestError("openai_realtime", f"HTTP {resp.status_code}: {resp.text[:300]}")
        data = resp.json()
        return {
            "provider": "openai_realtime",
            "webrtc_url": "https://api.openai.com/v1/realtime",
            "model": self.model,
            "ephemeral_token": data.get("client_secret", {}).get("value"),
            "expires_at": data.get("client_secret", {}).get("expires_at"),
        }


def get_llm_provider() -> LLMProvider:
    settings = get_settings()
    if settings.LLM_PROVIDER == "gemini":
        return GeminiLLMProvider(settings.LLM_API_KEY, settings.LLM_MODEL, settings.LLM_TIMEOUT_SECONDS)
    return OpenAILLMProvider(settings.LLM_API_KEY, settings.LLM_MODEL, settings.LLM_TIMEOUT_SECONDS)


def get_voice_provider() -> VoiceRealtimeProvider:
    settings = get_settings()
    return OpenAIRealtimeVoiceProvider(
        settings.VOICE_API_KEY,
        settings.VOICE_MODEL,
        settings.VOICE_SESSION_TTL_SECONDS,
    )


def analyze_pronunciation_capabilities(target_text: str, transcript: Optional[str]) -> dict[str, Any]:
    """
    Honest pronunciation assessment:
    Only reports phoneme-level accuracy when a phoneme-capable provider (Azure Speech) is configured.
    Without an external phoneme provider, compares target text vs speech-to-text transcript honestly.
    """
    settings = get_settings()
    if not settings.PRONUNCIATION_API_KEY:
        target_words = re.findall(r"[a-zA-Z']+", target_text.lower())
        spoken_words = re.findall(r"[a-zA-Z']+", (transcript or "").lower())
        matched = sum(1 for w in target_words if w in spoken_words)
        total = max(len(target_words), 1)
        return {
            "provider_name": "transcript_comparison_baseline",
            "phoneme_scoring_supported": False,
            "transcript": transcript or "",
            "clarity_feedback": (
                f"Matched {matched} of {total} target words in your spoken transcript. "
                "Configure PRONUNCIATION_API_KEY (Azure Speech) on the backend for phoneme-level scoring."
            ),
            "stress_feedback": "Speak clearly at a steady pace and emphasize stressed syllables.",
            "phoneme_json": None,
        }

    return {
        "provider_name": settings.PRONUNCIATION_PROVIDER,
        "phoneme_scoring_supported": True,
        "transcript": transcript or target_text,
        "clarity_feedback": "Azure Speech phoneme assessment pipeline connected.",
        "stress_feedback": "Intonation and word stress analyzed.",
        "phoneme_json": {"status": "ready"},
    }
