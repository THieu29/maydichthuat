"""Domain objects shared across pipeline, repositories and evaluation."""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Literal

Lang = Literal["vi", "en"]
SpeakerLang = Literal["vi", "en", "auto"]
Mode = Literal["independent", "glossary", "glossary_history"]
MODES: tuple[Mode, ...] = ("independent", "glossary", "glossary_history")
LidMethod = Literal["speaker", "whisper", "heuristic", "lock"]


def other_lang(lang: Lang) -> Lang:
    return "en" if lang == "vi" else "vi"


@dataclass
class Session:
    id: str
    owner: str | None = None
    title: str = ""
    translate_mode: Mode = "glossary_history"
    history_turns: int = 6
    lang_lock: Lang | None = None
    summary: str | None = None
    minutes_md: str | None = None
    summarized_at: str | None = None


@dataclass
class Speaker:
    id: str
    name: str
    lang: SpeakerLang
    role: str = "other"
    owner: str | None = None
    emb_model: str | None = None
    emb_enrolled: list[float] | None = None
    emb_current: list[float] | None = None
    enroll_seconds: float = 0.0


@dataclass
class Device:
    id: str
    token_hash: str
    owner: str | None = None
    name: str | None = None
    active_session_id: str | None = None
    enroll_speaker_id: str | None = None


@dataclass
class GlossaryTerm:
    vi: str
    en: str
    aliases_vi: list[str] = field(default_factory=list)
    aliases_en: list[str] = field(default_factory=list)
    category: str | None = None
    note: str | None = None

    def source(self, lang: Lang) -> list[str]:
        return [self.vi, *self.aliases_vi] if lang == "vi" else [self.en, *self.aliases_en]

    def target(self, lang: Lang) -> str:
        return self.vi if lang == "vi" else self.en


@dataclass
class Turn:
    id: str
    session_id: str
    idx: int
    status: str = "processing"
    device_id: str | None = None
    speaker_id: str | None = None
    speaker_name: str | None = None
    speaker_role: str | None = None
    spk_score: float | None = None
    spk_margin: float | None = None
    src_lang: Lang | None = None
    tgt_lang: Lang | None = None
    lid_method: LidMethod | None = None
    audio_path: str | None = None
    duration_s: float | None = None
    asr_text: str | None = None
    translation: str | None = None
    mode: Mode | None = None
    stt_model: str | None = None
    llm_model: str | None = None
    glossary_hits: list[list[str]] | None = None
    t_vad_ms: int | None = None
    t_spk_ms: int | None = None
    t_stt_ms: int | None = None
    t_mt_ms: int | None = None
    t_total_ms: int | None = None
    error: str | None = None

    DB_FIELDS = (
        "session_id", "idx", "status", "device_id", "speaker_id", "speaker_name",
        "speaker_role", "spk_score", "spk_margin",
        "src_lang", "tgt_lang", "lid_method", "audio_path", "duration_s", "asr_text",
        "translation", "mode", "stt_model", "llm_model", "glossary_hits", "t_vad_ms",
        "t_spk_ms", "t_stt_ms", "t_mt_ms", "t_total_ms", "error",
    )

    def to_row(self, fields: tuple[str, ...] | None = None) -> dict:
        keys = fields or self.DB_FIELDS
        return {k: getattr(self, k) for k in keys}
