"""Supabase (service_role) repository. Server-side only."""

from __future__ import annotations

import asyncio
import logging
from datetime import datetime, timezone

from ..models import Device, GlossaryTerm, Session, Speaker, Turn
from .base import Repo, hash_token, meeting_number

log = logging.getLogger(__name__)

_TURN_COLS = (
    "id,session_id,idx,status,device_id,speaker_id,speaker_name,speaker_role,"
    "spk_score,spk_margin,src_lang,tgt_lang,"
    "lid_method,audio_path,duration_s,asr_text,translation,mode,stt_model,llm_model,"
    "glossary_hits,speakers(name,role)"
)


def _turn(row: dict) -> Turn:
    sp = row.pop("speakers", None) or {}
    t = Turn(**{k: v for k, v in row.items() if k in Turn.__dataclass_fields__})
    t.speaker_name = sp.get("name") or t.speaker_name
    t.speaker_role = sp.get("role") or t.speaker_role
    return t


def _speaker(row: dict) -> Speaker:
    return Speaker(**{k: v for k, v in row.items() if k in Speaker.__dataclass_fields__})


def _device(row: dict) -> Device:
    return Device(**{k: v for k, v in row.items() if k in Device.__dataclass_fields__})


class SupabaseRepo(Repo):
    def __init__(self, client, bucket: str = "audio"):
        self.c = client  # supabase.AsyncClient
        self.bucket = bucket
        self._locks: dict[str, asyncio.Lock] = {}

    @classmethod
    async def create(cls, url: str, service_key: str, bucket: str = "audio") -> "SupabaseRepo":
        from supabase import create_async_client

        return cls(await create_async_client(url, service_key), bucket)

    # devices
    async def device_by_token(self, token):
        r = await (self.c.table("devices").select("*")
                   .eq("token_hash", hash_token(token)).limit(1).execute())
        return _device(r.data[0]) if r.data else None

    async def get_device(self, device_id):
        r = await self.c.table("devices").select("*").eq("id", device_id).limit(1).execute()
        return _device(r.data[0]) if r.data else None

    async def update_device(self, device_id, **fields):
        await self.c.table("devices").update(fields).eq("id", device_id).execute()

    async def touch_device(self, device_id: str) -> None:
        await self.update_device(device_id, last_seen=datetime.now(timezone.utc).isoformat())

    # sessions / speakers
    async def next_meeting_number(self, owner: str) -> int:
        highest = offset = 0
        page_size = 500
        while True:
            page = await (self.c.table("sessions").select("title").eq("owner", owner)
                          .like("title", "Cuộc họp %").order("id")
                          .range(offset, offset + page_size - 1).execute())
            for row in page.data:
                highest = max(highest, meeting_number(row["title"]))
            if len(page.data) < page_size:
                return highest + 1
            offset += len(page.data)

    async def create_session(self, owner: str, title: str) -> Session:
        r = await (self.c.table("sessions")
                   .insert({"owner": owner, "title": title})
                   .execute())
        row = r.data[0]
        return Session(**{k: v for k, v in row.items() if k in Session.__dataclass_fields__})

    async def get_session(self, session_id):
        r = await (self.c.table("sessions")
                   .select("id,owner,title,translate_mode,history_turns,lang_lock,summary,minutes_md,summarized_at")
                   .eq("id", session_id).limit(1).execute())
        return Session(**{k: v for k, v in r.data[0].items() if k in Session.__dataclass_fields__}) if r.data else None

    async def update_session(self, session_id, **fields):
        await self.c.table("sessions").update(fields).eq("id", session_id).execute()

    async def session_speakers(self, session_id):
        r = await (self.c.table("session_speakers").select("speakers(*)")
                   .eq("session_id", session_id).execute())
        return [_speaker(x["speakers"]) for x in r.data if x.get("speakers")]

    async def get_speaker(self, speaker_id):
        r = await self.c.table("speakers").select("*").eq("id", speaker_id).limit(1).execute()
        return _speaker(r.data[0]) if r.data else None

    async def update_speaker(self, speaker_id, **fields):
        await self.c.table("speakers").update(fields).eq("id", speaker_id).execute()

    # turns
    async def create_turn(self, session_id, device_id):
        lock = self._locks.setdefault(session_id, asyncio.Lock())
        async with lock:
            for _ in range(5):
                r = await (self.c.table("turns").select("idx").eq("session_id", session_id)
                           .order("idx", desc=True).limit(1).execute())
                idx = (r.data[0]["idx"] + 1) if r.data else 1
                try:
                    ins = await self.c.table("turns").insert(
                        {"session_id": session_id, "idx": idx, "device_id": device_id,
                         "status": "processing"}).execute()
                    return _turn(ins.data[0])
                except Exception as exc:  # unique violation from another instance -> retry
                    if "duplicate" not in str(exc).lower() and "23505" not in str(exc):
                        raise
            raise RuntimeError("could not allocate turn index")

    async def update_turn(self, turn, *fields):
        row = turn.to_row(tuple(fields) if fields else None)
        row.pop("session_id", None)
        row.pop("idx", None)
        await self.c.table("turns").update(row).eq("id", turn.id).execute()

    async def recent_turns(self, session_id, before_idx, limit):
        if limit <= 0:
            return []
        r = await (self.c.table("turns").select(_TURN_COLS).eq("session_id", session_id)
                   .lt("idx", before_idx).order("idx", desc=True).limit(limit).execute())
        return [_turn(x) for x in reversed(r.data)]

    async def all_turns(self, session_id):
        out: list[Turn] = []
        start, page = 0, 500
        while True:
            r = await (self.c.table("turns").select(_TURN_COLS).eq("session_id", session_id)
                       .order("idx", desc=False).range(start, start + page - 1).execute())
            out += [_turn(x) for x in r.data]
            if len(r.data) < page:
                return out
            start += page

    async def glossary(self):
        out, start, page = [], 0, 1000
        while True:
            r = await (self.c.table("glossary_terms")
                       .select("vi,en,aliases_vi,aliases_en,category,note")
                       .range(start, start + page - 1).execute())
            out += [GlossaryTerm(**x) for x in r.data]
            if len(r.data) < page:
                return out
            start += page

    async def upload_audio(self, path, data):
        await self.c.storage.from_(self.bucket).upload(
            path, data, {"content-type": "audio/wav", "upsert": "true"})
