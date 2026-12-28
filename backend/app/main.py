from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.v1 import (
    admin,
    auth,
    grammar,
    learning,
    progress,
    speaking,
    subscriptions,
    users,
    vocabulary,
    writing,
)
from app.core.config import get_settings
from app.core.database import AsyncSessionLocal, Base, engine
from app.services.seed_data import seed_database


@asynccontextmanager
async def lifespan(_: FastAPI):
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    async with AsyncSessionLocal() as db:
        await seed_database(db)
    yield


def create_app() -> FastAPI:
    settings = get_settings()
    app = FastAPI(
        title="ESAM API",
        description="ESAM — AI-Powered English Learning Application Backend",
        version="1.0.0",
        lifespan=lifespan,
    )

    origins = [o.strip() for o in settings.CORS_ORIGINS.split(",") if o.strip()]
    app.add_middleware(
        CORSMiddleware,
        allow_origins=origins or ["*"],
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    prefix = settings.API_V1_PREFIX
    app.include_router(auth.router, prefix=prefix)
    app.include_router(users.router, prefix=prefix)
    app.include_router(learning.router, prefix=prefix)
    app.include_router(speaking.router, prefix=prefix)
    app.include_router(grammar.router, prefix=prefix)
    app.include_router(writing.router, prefix=prefix)
    app.include_router(vocabulary.router, prefix=prefix)
    app.include_router(progress.router, prefix=prefix)
    app.include_router(subscriptions.router, prefix=prefix)
    app.include_router(admin.router, prefix=prefix)

    @app.get("/health", tags=["System"])
    async def health():
        return {"status": "healthy", "service": "esam-backend", "version": "1.0.0"}

    return app


app = create_app()
