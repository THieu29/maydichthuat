"""Repository mapping regression tests using a mocked Supabase client (offline)."""

from types import SimpleNamespace
from unittest.mock import AsyncMock, MagicMock

import pytest

from vtrans.repo.base import hash_token
from vtrans.repo.supabase_repo import SupabaseRepo


def repo_with_rows(rows):
    client = MagicMock()
    query = client.table.return_value
    for method in ("select", "update", "eq", "lt", "like", "order", "limit", "range"):
        getattr(query, method).return_value = query
    query.execute = AsyncMock(return_value=SimpleNamespace(data=rows))
    return SupabaseRepo(client), query


async def test_next_meeting_number_is_scoped_and_paginated():
    repo, query = repo_with_rows([])
    query.execute.side_effect = [
        SimpleNamespace(data=[{"title": "Cuộc họp 9"}] * 500),
        SimpleNamespace(data=[{"title": "Cuộc họp 10"}, {"title": "Cuộc họp 82 nhóm B"}]),
    ]
    assert await repo.next_meeting_number("owner-a") == 11
    query.eq.assert_called_with("owner", "owner-a")
    query.range.assert_called_with(500, 999)


@pytest.mark.parametrize("method", ["device_by_token", "get_device"])
async def test_device_reads_ignore_database_metadata(method):
    row = {
        "id": "desk-01", "token_hash": hash_token("test-token"), "owner": "user-1",
        "name": "Desk", "active_session_id": "session-1", "enroll_speaker_id": "speaker-1",
        "last_seen": "2026-11-19T00:00:00Z", "future_metadata": "ignored",
    }
    repo, query = repo_with_rows([row])
    arg = "test-token" if method == "device_by_token" else "desk-01"
    device = await getattr(repo, method)(arg)
    assert device.id == "desk-01"
    assert device.token_hash == row["token_hash"]
    assert (device.owner, device.name) == ("user-1", "Desk")
    assert (device.active_session_id, device.enroll_speaker_id) == ("session-1", "speaker-1")
    column = "token_hash" if method == "device_by_token" else "id"
    value = hash_token(arg) if method == "device_by_token" else arg
    query.eq.assert_called_once_with(column, value)
    query.execute.assert_awaited_once()
    assert "last_seen" in row


@pytest.mark.parametrize("method", ["device_by_token", "get_device"])
async def test_missing_device_returns_none(method):
    repo, _ = repo_with_rows([])
    assert await getattr(repo, method)("missing") is None


async def test_joined_speakers_ignore_metadata_and_missing_join():
    repo, _ = repo_with_rows([
        {"speakers": {"id": "s1", "name": "Teacher", "lang": "en", "role": "teacher",
                      "created_at": "2026-11-19T00:00:00Z"}},
        {"speakers": None},
    ])
    speakers = await repo.session_speakers("session-1")
    assert [(s.id, s.name, s.lang, s.role) for s in speakers] == [
        ("s1", "Teacher", "en", "teacher")]


async def test_recent_turns_order_and_optional_speaker_join():
    repo, query = repo_with_rows([
        {"id": "t2", "session_id": "session-1", "idx": 2, "status": "ok",
         "speakers": {"name": "Teacher", "role": "teacher"}, "created_at": "ignored"},
        {"id": "t1", "session_id": "session-1", "idx": 1, "status": "ok", "speakers": None},
    ])
    turns = await repo.recent_turns("session-1", before_idx=3, limit=2)
    assert [t.idx for t in turns] == [1, 2]
    assert turns[0].speaker_name is None and turns[0].speaker_role is None
    assert (turns[1].speaker_name, turns[1].speaker_role) == ("Teacher", "teacher")
    query.lt.assert_called_once_with("idx", 3)
    query.order.assert_called_once_with("idx", desc=True)
    query.limit.assert_called_once_with(2)


async def test_all_turns_and_update_session():
    repo, query = repo_with_rows([
        {"id": "t1", "session_id": "session-1", "idx": 1, "status": "ok",
         "speakers": {"name": "Student", "role": "student"}},
        {"id": "t2", "session_id": "session-1", "idx": 2, "status": "ok",
         "speakers": None},
    ])
    turns = await repo.all_turns("session-1")
    assert [t.idx for t in turns] == [1, 2]
    assert turns[0].speaker_name == "Student"
    query.order.assert_called_once_with("idx", desc=False)
    query.range.assert_called_once_with(0, 499)

    await repo.update_session("session-1", summary="S", minutes_md="# M", summarized_at="2026-11-20T00:00:00Z")
    query.update.assert_called_once_with({
        "summary": "S",
        "minutes_md": "# M",
        "summarized_at": "2026-11-20T00:00:00Z",
    })


async def test_turn_preserves_speaker_snapshot_when_join_missing():
    repo, _ = repo_with_rows([
        {
            "id": "t1", "session_id": "session-1", "idx": 1, "status": "ok",
            "speaker_id": None, "speaker_name": "TS. Hoàng", "speaker_role": "teacher",
            "speakers": None,
        },
        {
            "id": "t2", "session_id": "session-1", "idx": 2, "status": "ok",
            "speaker_id": "s1", "speaker_name": "Old Name", "speaker_role": "student",
            "speakers": {"name": "New Name", "role": "teacher"},
        },
    ])
    turns = await repo.all_turns("session-1")
    assert (turns[0].speaker_name, turns[0].speaker_role) == ("TS. Hoàng", "teacher")
    assert (turns[1].speaker_name, turns[1].speaker_role) == ("New Name", "teacher")
