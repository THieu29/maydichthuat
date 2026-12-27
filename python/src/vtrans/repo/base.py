"""Persistence interface + in-memory implementation (tests, evaluation)."""

from __future__ import annotations

import asyncio
import hashlib
import re
import uuid
from abc import ABC, abstractmethod
from dataclasses import replace

from ..models import Device, GlossaryTerm, Session, Speaker, Turn


def hash_token(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


def meeting_number(title: str) -> int:
    match = re.fullmatch(r"Cuộc họp ([0-9]+)", title)
    return int(match[1]) if match else 0


class Repo(ABC):
    # devices
    @abstractmethod
    async def device_by_token(self, token: str) -> Device | None: ...
    @abstractmethod
    async def get_device(self, device_id: str) -> Device | None: ...
    @abstractmethod
    async def update_device(self, device_id: str, **fields) -> None: ...

    # sessions / speakers
    @abstractmethod
    async def next_meeting_number(self, owner: str) -> int: ...

    @abstractmethod
    async def create_session(self, owner: str, title: str) -> Session: ...
    @abstractmethod
    async def get_session(self, session_id: str) -> Session | None: ...
    @abstractmethod
    async def update_session(self, session_id: str, **fields) -> None: ...
    @abstractmethod
    async def session_speakers(self, session_id: str) -> list[Speaker]: ...
    @abstractmethod
    async def get_speaker(self, speaker_id: str) -> Speaker | None: ...
    @abstractmethod
    async def update_speaker(self, speaker_id: str, **fields) -> None: ...

    # turns
    @abstractmethod
    async def create_turn(self, session_id: str, device_id: str | None) -> Turn: ...
    @abstractmethod
    async def update_turn(self, turn: Turn, *fields: str) -> None: ...
    @abstractmethod
    async def recent_turns(self, session_id: str, before_idx: int, limit: int) -> list[Turn]: ...
    @abstractmethod
    async def all_turns(self, session_id: str) -> list[Turn]: ...

    # misc
    @abstractmethod
    async def glossary(self) -> list[GlossaryTerm]: ...
    @abstractmethod
    async def upload_audio(self, path: str, data: bytes) -> None: ...


class MemoryRepo(Repo):
    def __init__(self, glossary: list[GlossaryTerm] | None = None):
        self.devices: dict[str, Device] = {}
        self.sessions: dict[str, Session] = {}
        self.speakers: dict[str, Speaker] = {}
        self.links: dict[str, list[str]] = {}
        self.turns: dict[str, list[Turn]] = {}
        self.audio: dict[str, bytes] = {}
        self._glossary = glossary or []
        self._lock = asyncio.Lock()

    # helpers for tests / eval
    def add_session(self, s: Session, speakers: list[Speaker] = ()) -> Session:
        self.sessions[s.id] = s
        for sp in speakers:
            self.speakers[sp.id] = sp
        self.links[s.id] = [sp.id for sp in speakers]
        return s

    def add_device(self, device_id: str, token: str, **kw) -> Device:
        d = Device(id=device_id, token_hash=hash_token(token), **kw)
        self.devices[device_id] = d
        return d

    async def device_by_token(self, token):
        h = hash_token(token)
        return next((d for d in self.devices.values() if d.token_hash == h), None)

    async def get_device(self, device_id):
        return self.devices.get(device_id)

    async def update_device(self, device_id, **fields):
        d = self.devices[device_id]
        self.devices[device_id] = replace(d, **{k: v for k, v in fields.items() if hasattr(d, k)})

    async def next_meeting_number(self, owner: str) -> int:
        numbers = (meeting_number(s.title) for s in self.sessions.values() if s.owner == owner)
        return max(numbers, default=0) + 1

    async def create_session(self, owner: str, title: str) -> Session:
        s = Session(id=str(uuid.uuid4()), owner=owner, title=title)
        self.sessions[s.id] = s
        self.links.setdefault(s.id, [])
        return s

    async def get_session(self, session_id):
        return self.sessions.get(session_id)

    async def update_session(self, session_id, **fields):
        s = self.sessions[session_id]
        self.sessions[session_id] = replace(s, **{k: v for k, v in fields.items() if hasattr(s, k)})

    async def session_speakers(self, session_id):
        return [self.speakers[i] for i in self.links.get(session_id, []) if i in self.speakers]

    async def get_speaker(self, speaker_id):
        return self.speakers.get(speaker_id)

    async def update_speaker(self, speaker_id, **fields):
        sp = self.speakers[speaker_id]
        self.speakers[speaker_id] = replace(sp, **fields)

    async def create_turn(self, session_id, device_id):
        async with self._lock:
            lst = self.turns.setdefault(session_id, [])
            t = Turn(id=str(uuid.uuid4()), session_id=session_id, idx=len(lst) + 1,
                     device_id=device_id)
            lst.append(t)
            return t

    async def update_turn(self, turn, *fields):
        lst = self.turns.setdefault(turn.session_id, [])
        for i, t in enumerate(lst):
            if t.id == turn.id:
                lst[i] = replace(turn)
                return
        lst.append(replace(turn))

    async def recent_turns(self, session_id, before_idx, limit):
        lst = [t for t in self.turns.get(session_id, []) if t.idx < before_idx]
        out = []
        for t in lst[-limit:] if limit > 0 else []:
            sp = self.speakers.get(t.speaker_id or "")
            out.append(replace(t, speaker_name=sp.name if sp else None,
                               speaker_role=sp.role if sp else t.speaker_role))
        return out

    async def all_turns(self, session_id):
        lst = sorted(self.turns.get(session_id, []), key=lambda t: t.idx)
        out = []
        for t in lst:
            sp = self.speakers.get(t.speaker_id or "")
            out.append(replace(t, speaker_name=sp.name if sp else t.speaker_name,
                               speaker_role=sp.role if sp else t.speaker_role))
        return out

    async def glossary(self):
        return list(self._glossary)

    async def upload_audio(self, path, data):
        self.audio[path] = data
