"""Turn-processing pipeline: VAD -> speaker ID -> language decision -> STT -> translation."""

from __future__ import annotations

import asyncio
import logging
import time
from dataclasses import dataclass, field

import numpy as np

from .audio import wav as wavio
from .audio.vad import Vad
from .config import Settings
from .models import Lang, LidMethod, Session, Speaker, Turn, other_lang
from .repo.base import Repo
from .speaker.embedder import Embedder, Match, ema_update, match, merge_enrollment
from .stt.lid import guess_lang
from .stt.providers import SttRouter
from .translate.glossary import GlossaryIndex
from .translate.translator import TranslationRequest, Translator

log = logging.getLogger(__name__)


class TurnRejected(ValueError):
    pass


@dataclass
class LangDecision:
    lang: Lang | None  # None -> needs Whisper LID
    method: LidMethod | None
    speaker: Speaker | None
    confident: bool = False


def decide(lock: Lang | None, m: Match | None, speech_s: float, s: Settings) -> LangDecision:
    """Pure decision rule (before STT). See plan: speaker -> language, else Whisper LID."""
    confident = bool(
        m and m.speaker and m.score >= s.spk_tau and m.margin >= s.spk_margin
        and speech_s >= s.spk_min_seconds)
    sp = m.speaker if confident else None
    if lock:
        return LangDecision(lock, "lock", sp, confident)
    if sp and sp.lang in ("vi", "en"):
        return LangDecision(sp.lang, "speaker", sp, True)  # type: ignore[arg-type]
    return LangDecision(None, None, sp, confident)


def fallback_speaker(m: Match | None, speakers: list[Speaker], lang: Lang,
                     tau_low: float) -> Speaker | None:
    """After LID: best-scoring speaker compatible with the detected language."""
    if not m or not m.scores:
        return None
    for sid, score in sorted(m.scores.items(), key=lambda kv: kv[1], reverse=True):
        if score < tau_low:
            break
        sp = next((x for x in speakers if x.id == sid), None)
        if sp and sp.lang in (lang, "auto"):
            return sp
    return None


@dataclass
class Timer:
    t0: float = field(default_factory=time.perf_counter)
    marks: dict[str, int] = field(default_factory=dict)

    def lap(self, name: str, since: float) -> float:
        now = time.perf_counter()
        self.marks[name] = int((now - since) * 1000)
        return now

    def total(self) -> int:
        return int((time.perf_counter() - self.t0) * 1000)


class GlossaryCache:
    def __init__(self, repo: Repo, ttl: float = 60.0):
        self.repo, self.ttl = repo, ttl
        self._index: GlossaryIndex | None = None
        self._at = 0.0

    async def get(self) -> GlossaryIndex:
        if self._index is None or time.monotonic() - self._at > self.ttl:
            try:
                self._index = GlossaryIndex(await self.repo.glossary())
                self._at = time.monotonic()
            except Exception:
                log.exception("glossary refresh failed")
                if self._index is None:
                    self._index = GlossaryIndex([])
        return self._index


def stt_prompt(index: GlossaryIndex, lang: Lang, history: list[Turn], max_terms: int) -> str:
    """Whisper prompt: domain terms in the source language (session terms first)."""
    out: list[str] = []
    seen: set[str] = set()
    for t in reversed(history):
        for vi, en in t.glossary_hits or []:
            w = vi if lang == "vi" else en
            if w not in seen:
                seen.add(w)
                out.append(w)
    for term in index.terms:
        if len(out) >= max_terms:
            break
        w = term.target(lang)
        if w not in seen:
            seen.add(w)
            out.append(w)
    return ", ".join(out[:max_terms])


class Pipeline:
    def __init__(self, settings: Settings, repo: Repo, vad: Vad, stt: SttRouter,
                 translator: Translator, embedder: Embedder | None = None,
                 stt_second_pass: bool = True):
        self.s = settings
        self.repo = repo
        self.vad = vad
        self.stt = stt
        self.translator = translator
        self.embedder = embedder
        self.stt_second_pass = stt_second_pass
        self.glossary = GlossaryCache(repo)
        self._bg: set[asyncio.Task] = set()

    # ------------------------------------------------------------- helpers
    def _spawn(self, coro) -> None:
        task = asyncio.create_task(coro)
        self._bg.add(task)
        task.add_done_callback(self._bg.discard)

    async def drain(self) -> None:
        if self._bg:
            await asyncio.gather(*list(self._bg), return_exceptions=True)

    def _decode(self, data: bytes) -> np.ndarray:
        audio = wavio.decode(data, self.s.sample_rate)
        if wavio.duration(audio) > self.s.max_turn_seconds:
            raise TurnRejected(f"turn longer than {self.s.max_turn_seconds}s")
        return audio

    def _embed(self, audio: np.ndarray) -> np.ndarray | None:
        if self.embedder is None:
            return None
        try:
            return self.embedder.embed(audio, self.s.sample_rate)
        except Exception as exc:
            log.warning("speaker embedding failed: %s", exc)
            return None

    # ------------------------------------------------------------- enrollment
    async def enroll(self, speaker_id: str, data: bytes, min_speech_s: float = 3.0) -> dict:
        if self.embedder is None:
            raise TurnRejected("speaker embedding model not available")
        sp = await self.repo.get_speaker(speaker_id)
        if sp is None:
            raise TurnRejected("unknown speaker")
        audio = self._decode(data)
        v = await asyncio.to_thread(self.vad.process, audio)
        if v.speech_seconds < min_speech_s:
            msg = f"need at least {min_speech_s:.0f}s of speech, got {v.speech_seconds:.1f}s"
            raise TurnRejected(msg)
        emb = await asyncio.to_thread(self.embedder.embed, v.audio, self.s.sample_rate)
        if sp.emb_model and sp.emb_model != self.embedder.name:
            sp.emb_enrolled, sp.enroll_seconds = None, 0.0  # model changed: start over
        merged = merge_enrollment(sp, emb, v.speech_seconds)
        total = (sp.enroll_seconds if sp.emb_enrolled else 0.0) + v.speech_seconds
        await self.repo.update_speaker(speaker_id, emb_model=self.embedder.name,
                                       emb_enrolled=merged, emb_current=merged,
                                       enroll_seconds=round(total, 2))
        return {"speaker_id": speaker_id, "speech_seconds": round(v.speech_seconds, 2),
                "enroll_seconds": round(total, 2)}

    # ------------------------------------------------------------- main
    async def process(self, session: Session, data: bytes, device_id: str | None = None,
                      store_audio: bool = True) -> Turn:
        timer = Timer()
        audio = self._decode(data)
        turn = await self.repo.create_turn(session.id, device_id)
        turn.duration_s = round(wavio.duration(audio), 2)
        turn.mode = session.translate_mode
        try:
            await self._run(session, turn, audio, timer, store_audio)
        except Exception as exc:
            log.exception("turn %s failed", turn.id)
            turn.status, turn.error = "error", str(exc)[:500]
        turn.t_total_ms = timer.total()
        await self.repo.update_turn(turn)
        return turn

    async def _run(self, session: Session, turn: Turn, audio: np.ndarray, timer: Timer,
                   store_audio: bool) -> None:
        s = self.s
        t = time.perf_counter()
        v = await asyncio.to_thread(self.vad.process, audio)
        t = timer.lap("vad", t)
        turn.t_vad_ms = timer.marks["vad"]
        if v.speech_seconds < s.min_speech_seconds:
            turn.status = "no_speech"
            return

        if store_audio:
            turn.audio_path = f"{session.id}/{turn.id}.wav"
            self._spawn(self._upload(turn.audio_path, wavio.encode(audio, s.sample_rate)))

        # speaker identification
        speakers = await self.repo.session_speakers(session.id)
        emb, m = None, None
        if speakers and self.embedder is not None:
            emb = await asyncio.to_thread(self._embed, v.audio)
            if emb is not None:
                m = match(emb, speakers, self.embedder.name)
                turn.spk_score, turn.spk_margin = round(m.score, 4), round(m.margin, 4)
        t = timer.lap("spk", t)
        turn.t_spk_ms = timer.marks["spk"]
        d = decide(session.lang_lock, m, v.speech_seconds, s)

        history = await self.repo.recent_turns(session.id, turn.idx, max(session.history_turns, 1))
        index = await self.glossary.get()
        self.translator.glossary = index
        wav_bytes = wavio.encode(v.audio, s.sample_rate)

        # STT (+ LID when needed)
        lang, method, speaker = d.lang, d.method, d.speaker
        text = None
        if lang is None:
            r1 = await self.stt.transcribe(wav_bytes, language=None, prompt=None)
            prev = history[-1].src_lang if history else None
            if r1.language in ("vi", "en"):
                lang, method = r1.language, "whisper"  # type: ignore[assignment]
            else:
                g = guess_lang(r1.text, prev)
                lang = g or (other_lang(prev) if prev else "vi")
                method = "heuristic"
            if speaker is None:
                speaker = fallback_speaker(m, speakers, lang, s.spk_tau_low)
            turn.stt_model = r1.model
            if not self.stt_second_pass and method == "whisper":
                text = r1.text
        if text is None:
            prompt = stt_prompt(index, lang, history, s.stt_prompt_max_terms)
            r = await self.stt.transcribe(wav_bytes, language=lang, prompt=prompt or None)
            text, turn.stt_model = r.text, r.model
        t = timer.lap("stt", t)
        turn.t_stt_ms = timer.marks["stt"]

        turn.src_lang, turn.tgt_lang, turn.lid_method = lang, other_lang(lang), method
        if speaker:
            turn.speaker_id = speaker.id
            turn.speaker_name, turn.speaker_role = speaker.name, speaker.role
        turn.asr_text = (text or "").strip()
        if not turn.asr_text:
            turn.status = "no_speech"
            return
        await self.repo.update_turn(turn)  # realtime: transcript visible before translation

        res = await self.translator.translate(
            TranslationRequest(text=turn.asr_text, src=lang, tgt=turn.tgt_lang,
                               mode=session.translate_mode,
                               speaker_role=speaker.role if speaker else None, history=history),
            history_turns=session.history_turns)
        timer.lap("mt", t)
        turn.t_mt_ms = timer.marks["mt"]
        turn.translation, turn.llm_model = res.text, res.model
        turn.glossary_hits = [[h.vi, h.en] for h in res.hits]
        turn.status = "ok"

        # online adaptation of the speaker profile
        if (d.confident and speaker is not None and emb is not None
                and v.speech_seconds >= s.spk_ema_min_seconds):
            new = ema_update(speaker, emb, s.spk_ema_alpha, s.spk_enroll_max_drift)
            if new is not None:
                self._spawn(self.repo.update_speaker(speaker.id, emb_current=new))

    async def _upload(self, path: str, data: bytes) -> None:
        try:
            await self.repo.upload_audio(path, data)
        except Exception:
            log.exception("audio upload failed: %s", path)
