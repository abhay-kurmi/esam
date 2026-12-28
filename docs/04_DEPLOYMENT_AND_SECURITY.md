# ESAM — Security, Testing & Deployment Guide

## 1. Security Controls
- **Password Hashing**: Argon2id (`argon2-cffi`) with per-user salts.
- **Tokens**: Short-lived JWT access tokens (30m) + rotating refresh tokens (14d) with revocation tracking.
- **RBAC & Ownership**: Every user-scoped resource enforces `user_id == current_user.id`; Admin endpoints require `role == "admin"`.
- **Brute-Force & Rate Limiting**: Redis-backed sliding window rate limiter (with in-memory fallback for single-node/tests).
- **Privacy & Consent**: Explicit `user_consents` table; `DELETE /users/me` performs full user data deletion.
- **No Secret Leakage**: AI/Voice API keys stay strictly on the backend; Android app receives only short-lived ephemeral WebRTC session tokens.

## 2. Environments
- **Development**: SQLite/local Postgres + `.env`
- **Staging**: Managed PostgreSQL + Redis + HTTPS reverse proxy
- **Production**: Managed PostgreSQL (automated encrypted backups), Redis Cluster, FastAPI behind TLS/Gunicorn+Uvicorn workers.

## 3. Database Migrations (Alembic)
```bash
cd backend
alembic upgrade head
```

## 4. Backup & Recovery
```bash
# Encrypted PostgreSQL backup
pg_dump "$SYNC_DATABASE_URL" | gpg --symmetric --cipher-algo AES256 -o esam_backup_$(date +%F).sql.gpg
```

## 5. Android Release Build
```bash
cd app
flutter build apk --release
flutter build appbundle --release
```
