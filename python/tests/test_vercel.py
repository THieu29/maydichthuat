"""Exercise the deployed ASGI entry point without remote credentials."""

from types import SimpleNamespace
from unittest.mock import AsyncMock

import pytest
from fastapi.testclient import TestClient

from app import app
from src.vtrans.repo.supabase_repo import SupabaseRepo


@pytest.mark.asyncio
async def test_async_supabase_client_import():
    # Client construction does not make a network request.
    repo = await SupabaseRepo.create("https://example.supabase.co", "offline-test")
    assert repo.c is not None


def test_vercel_turn_drains_before_response(monkeypatch):
    pipeline = SimpleNamespace(drain=AsyncMock())
    services = SimpleNamespace(pipeline=pipeline, repo=SimpleNamespace(device_by_token=AsyncMock()))
    services.repo.device_by_token.return_value = SimpleNamespace(
        id="test", enroll_speaker_id=None, active_session_id="test"
    )
    services.repo.get_session = AsyncMock(return_value=SimpleNamespace(id="test"))
    from src.vtrans.models import Turn

    pipeline.process = AsyncMock(return_value=Turn(id="t", session_id="test", idx=1))
    monkeypatch.setattr("src.vtrans.main.build_services", AsyncMock(return_value=services))
    with TestClient(app) as client:
        assert client.get("/smoke").status_code == 404
        pipeline.drain.assert_not_awaited()
        response = client.post("/v1/turns", headers={"X-Device-Token": "offline-test"})
        assert response.status_code == 200
        pipeline.drain.assert_awaited_once()
