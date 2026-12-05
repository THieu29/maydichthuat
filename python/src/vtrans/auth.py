"""Authentication: device tokens and Supabase user JWTs."""

from __future__ import annotations

import hashlib
import time
from typing import Awaitable, Callable

from fastapi import Header, HTTPException, Request, status

UserVerifier = Callable[[str], Awaitable[str | None]]  # token -> user id


class SupabaseUserVerifier:
    """Validates a user access token via Supabase Auth (works with any JWT signing key type)."""

    def __init__(self, client, ttl: float = 60.0):
        self.c = client
        self.ttl = ttl
        self._cache: dict[str, tuple[str, float]] = {}

    async def __call__(self, token: str) -> str | None:
        key = hashlib.sha256(token.encode()).hexdigest()
        hit = self._cache.get(key)
        if hit and hit[1] > time.monotonic():
            return hit[0]
        try:
            r = await self.c.auth.get_user(token)
        except Exception:
            return None
        uid = getattr(getattr(r, "user", None), "id", None)
        if uid:
            if len(self._cache) > 1000:
                self._cache.clear()
            self._cache[key] = (str(uid), time.monotonic() + self.ttl)
        return str(uid) if uid else None


async def current_user(request: Request, authorization: str = Header(default="")) -> str:
    if not authorization.lower().startswith("bearer "):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "missing bearer token")
    verifier: UserVerifier = request.app.state.services.verify_user
    uid = await verifier(authorization[7:].strip())
    if not uid:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "invalid token")
    return uid
