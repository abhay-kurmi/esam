# ESAM — Technical Specification & System Architecture

## 1. Product Identity
- **Name**: ESAM
- **Tagline**: *Your AI English Learning Companion*
- **Mission**: Help learners progress from CEFR A1 (Beginner) to C2 (Proficient) via real-time AI voice conversations, structured grammar lessons (English + Hindi explanations), AI writing laboratory, spaced-repetition vocabulary, and pronunciation training.
- **Primary Platform**: Android (Flutter/Dart), architected for iOS and Web expansion.

## 2. System Architecture
```
+-------------------------------------------------------------+
|                   Flutter Mobile App (Android)              |
|  Riverpod + GoRouter + Dio + SecureStorage + WebRTC/Audio   |
+------------------------------+------------------------------+
                               | HTTPS / WSS (JWT + TLS)
                               v
+-------------------------------------------------------------+
|                FastAPI Backend (/api/v1)                    |
|  Auth (Argon2id + JWT) | CEFR Engine | AI Orchestrator      |
|  Voice Token Broker    | Grammar/Writing/Vocab | Admin RBAC |
+---------+--------------------+--------------------+---------+
          |                    |                    |
          v                    v                    v
+------------------+  +-----------------+  +------------------+
|   PostgreSQL 16  |  |     Redis 7     |  | AI/Voice Layer   |
|  21+ Core Tables |  | Rate Limit/Cache|  | OpenAI/Gemini/   |
|  Alembic Migr.   |  | Voice Sessions  |  | Azure Speech     |
+------------------+  +-----------------+  +------------------+
```

## 3. Provider-Independent AI & Voice Abstraction
- `LLMProvider` interface (`OpenAIProvider`, `GeminiProvider`, `OpenRouterProvider`):
  - Enforces timeouts, exponential-backoff retries, structured JSON schema validation, token accounting, and cost tracking.
  - Never returns fabricated success when a provider key is missing or a request fails; returns explicit `503 ProviderUnavailable` with actionable setup guidance.
- `VoiceRealtimeProvider` interface (`OpenAIRealtimeProvider`, `GeminiLiveProvider`):
  - Generates short-lived ephemeral session tokens server-side (`POST /api/v1/voice/session`, `POST /api/v1/voice/token`).
  - Permanent API keys never leave the backend.
- `PronunciationProvider` interface (`AzureSpeechPronunciationProvider`, `BasicAudioDiagnosticsProvider`):
  - Only reports phoneme-level accuracy scores when backed by a phoneme-capable provider (e.g., Azure Speech); otherwise returns honest audio clarity/duration/pace diagnostics without inventing scores.

## 4. CEFR Learning Engine (A1–C2)
- Placement test evaluates grammar, vocabulary, and comprehension across A1–C2.
- Level advancement requires demonstrated ability (assessment pass >= 75% + skill thresholds), not merely opening lessons.
- Supports English and Hindi explanation languages with extensible i18n keys.
