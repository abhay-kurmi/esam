# ESAM — AI-Powered English Learning Application

**Tagline:** *Your AI English Learning Companion*

ESAM is a production-ready, Android-first AI English learning platform built with **Flutter**, **FastAPI**, **PostgreSQL**, and **Redis**, supporting CEFR levels A1–C2, real-time WebRTC voice tutoring, bilingual English/Hindi grammar explanations, AI writing analysis, SM-2 spaced-repetition vocabulary, and RBAC administration.

## Repository Structure
```
esam/
├── app/                  # Flutter Android-first application (25+ screens)
├── backend/              # FastAPI backend (/api/v1), SQLAlchemy 2.0, Alembic, pytest
├── docs/                 # Architecture, UI/UX Design System, DB/API Spec, OpenAPI JSON
├── docker-compose.yml    # PostgreSQL 16 + Redis 7 + FastAPI backend
└── .env.example          # Environment variable template
```

## Quick Start

### 1. Backend & Databases
```bash
cp .env.example .env
docker compose up -d
```
Or run locally:
```bash
cd backend
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/uvicorn app.main:app --reload --port 8000
```

### 2. Run Backend Tests
```bash
cd backend
.venv/bin/pytest -v
```

### 3. Flutter App & Android Release Build
```bash
cd app
flutter pub get
flutter test
flutter build apk --release
flutter build appbundle --release
```

## Direct APK Download
Download the signed release APK from the [GitHub Releases](https://github.com/abhay-kurmi/esam/releases) page.
