import time
from collections import defaultdict
from typing import Optional

from fastapi import HTTPException, Request, status

from app.core.config import get_settings

try:
    import redis.asyncio as aioredis
except ImportError:
    aioredis = None


class RateLimiter:
    def __init__(self) -> None:
        self._memory_windows: dict[str, list[float]] = defaultdict(list)
        self._redis: Optional[object] = None

    async def _get_redis(self):
        settings = get_settings()
        if not settings.REDIS_URL or aioredis is None:
            return None
        if self._redis is None:
            try:
                self._redis = aioredis.from_url(settings.REDIS_URL, decode_responses=True)
            except Exception:
                return None
        return self._redis

    async def check(self, key: str, limit: int, window_seconds: int = 60) -> None:
        now = time.time()
        redis_client = await self._get_redis()
        if redis_client is not None:
            try:
                pipe = redis_client.pipeline()
                redis_key = f"rl:{key}"
                pipe.zremrangebyscore(redis_key, 0, now - window_seconds)
                pipe.zadd(redis_key, {str(now): now})
                pipe.zcard(redis_key)
                pipe.expire(redis_key, window_seconds)
                _, _, count, _ = await pipe.execute()
                if count > limit:
                    raise HTTPException(
                        status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                        detail="Rate limit exceeded. Please wait before retrying.",
                    )
                return
            except HTTPException:
                raise
            except Exception:
                pass

        # In-memory fallback when Redis is unavailable
        entries = self._memory_windows[key]
        cutoff = now - window_seconds
        entries[:] = [t for t in entries if t > cutoff]
        if len(entries) >= limit:
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Rate limit exceeded. Please wait before retrying.",
            )
        entries.append(now)


rate_limiter = RateLimiter()


async def enforce_rate_limit(request: Request, scope: str = "api", limit: Optional[int] = None) -> None:
    settings = get_settings()
    client_ip = request.client.host if request.client else "unknown"
    max_requests = limit or settings.RATE_LIMIT_PER_MINUTE
    await rate_limiter.check(f"{scope}:{client_ip}", max_requests, 60)
