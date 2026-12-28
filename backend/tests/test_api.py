import os
import pytest
from httpx import ASGITransport, AsyncClient

os.environ["DATABASE_URL"] = "sqlite+aiosqlite:///./test_esam.db"
os.environ["LLM_API_KEY"] = ""
os.environ["VOICE_API_KEY"] = ""

from app.core.database import AsyncSessionLocal, Base, engine
from app.main import app
from app.services.seed_data import seed_database


@pytest.fixture(scope="module", autouse=True)
async def setup_db():
    if os.path.exists("test_esam.db"):
        os.remove("test_esam.db")
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    async with AsyncSessionLocal() as db:
        await seed_database(db)
    yield
    await engine.dispose()
    if os.path.exists("test_esam.db"):
        os.remove("test_esam.db")


@pytest.mark.asyncio
async def test_health_and_levels():
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as ac:
        r = await ac.get("/health")
        assert r.status_code == 200
        assert r.json()["service"] == "esam-backend"

        r_lvl = await ac.get("/api/v1/levels")
        assert r_lvl.status_code == 200
        codes = [x["code"] for x in r_lvl.json()]
        assert codes == ["A1", "A2", "B1", "B2", "C1", "C2"]


@pytest.mark.asyncio
async def test_auth_lifecycle_rbac_and_ownership():
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as ac:
        # Register User A
        r_reg = await ac.post(
            "/api/v1/auth/register",
            json={
                "email": "learner_a@esam.app",
                "password": "StrongPassword123!",
                "full_name": "Aarav Sharma",
                "explanation_language": "hi",
                "privacy_accepted": True,
                "voice_processing_accepted": True,
            },
        )
        assert r_reg.status_code == 201
        tokens = r_reg.json()
        headers_a = {"Authorization": f"Bearer {tokens['access_token']}"}

        # User me
        r_me = await ac.get("/api/v1/users/me", headers=headers_a)
        assert r_me.status_code == 200
        assert r_me.json()["explanation_language"] == "hi"
        assert r_me.json()["role"] == "learner"

        # Non-admin blocked from admin endpoints
        r_adm = await ac.get("/api/v1/admin/overview", headers=headers_a)
        assert r_adm.status_code == 403

        # Placement test updates CEFR level
        r_pt = await ac.post(
            "/api/v1/placement-test",
            headers=headers_a,
            json={
                "answers": [
                    {"question_id": "q1", "selected_option": 1},
                    {"question_id": "q2", "selected_option": 2},
                    {"question_id": "q3", "selected_option": 0},
                    {"question_id": "q4", "selected_option": 2},
                    {"question_id": "q5", "selected_option": 1},
                ]
            },
        )
        assert r_pt.status_code == 200
        assert r_pt.json()["assigned_level"] == "C1"

        # Refresh token rotation
        r_ref = await ac.post("/api/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]})
        assert r_ref.status_code == 200
        new_tokens = r_ref.json()
        assert new_tokens["access_token"] != tokens["access_token"]

        # Old refresh token must be rejected
        r_ref_old = await ac.post("/api/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]})
        assert r_ref_old.status_code == 401


@pytest.mark.asyncio
async def test_grammar_vocab_progress_and_honest_provider_errors():
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as ac:
        r_login = await ac.post(
            "/api/v1/auth/login",
            json={"email": "learner_a@esam.app", "password": "StrongPassword123!"},
        )
        assert r_login.status_code == 200
        headers = {"Authorization": f"Bearer {r_login.json()['access_token']}"}

        # Grammar topics (17 seeded)
        r_topics = await ac.get("/api/v1/grammar/topics")
        assert r_topics.status_code == 200
        assert len(r_topics.json()) == 17

        # Vocabulary list + save + SM-2 review
        r_vocab = await ac.get("/api/v1/vocabulary", headers=headers)
        assert r_vocab.status_code == 200
        word_id = r_vocab.json()[0]["id"]
        assert (await ac.post("/api/v1/vocabulary/save", headers=headers, json={"word_id": word_id})).status_code == 201
        r_rev = await ac.post(f"/api/v1/vocabulary/{word_id}/review", headers=headers, json={"quality": 5})
        assert r_rev.status_code == 200
        assert r_rev.json()["interval_days"] == 6

        # Progress complete & summary
        r_comp = await ac.post("/api/v1/progress/complete", headers=headers, json={"minutes_spent": 10, "xp_earned": 40})
        assert r_comp.status_code == 200
        assert r_comp.json()["current_streak"] == 1

        # Pronunciation returns honest capability without fabricating phoneme scores
        r_pron = await ac.post(
            "/api/v1/pronunciation/analyze",
            headers=headers,
            json={"target_text": "She remained resilient", "transcript": "she remained resilient"},
        )
        assert r_pron.status_code == 200
        assert r_pron.json()["phoneme_scoring_supported"] is False

        # Voice token defaults to esam_free built-in provider when VOICE_API_KEY is unset
        r_vs = await ac.post("/api/v1/voice/session", headers=headers, json={"mode": "job_interview", "feedback_mode": "balanced"})
        assert r_vs.status_code == 201
        conv_id = r_vs.json()["conversation_id"]
        r_vt = await ac.post("/api/v1/voice/token", headers=headers, json={"conversation_id": conv_id})
        assert r_vt.status_code == 200
        assert r_vt.json()["provider"] == "esam_free"
