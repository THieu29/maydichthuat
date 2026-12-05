"""Speech-to-text providers with fallback routing."""

from __future__ import annotations

import json
import logging
import re
from dataclasses import dataclass
from typing import Protocol

from ..models import Lang

log = logging.getLogger(__name__)

_LANG_NAMES = {
    "vi": "vi", "vietnamese": "vi", "vie": "vi",
    "en": "en", "english": "en", "eng": "en",
}


def norm_lang(raw: str | None) -> str | None:
    """Map provider language labels to ISO-639-1 ('vi', 'en', or other code/None)."""
    if not raw:
        return None
    key = raw.strip().lower()
    return _LANG_NAMES.get(key, key)


@dataclass
class SttResult:
    text: str
    language: str | None  # normalized; may be a code other than vi/en
    model: str


class SttProvider(Protocol):
    name: str

    async def transcribe(self, wav: bytes, language: Lang | None = None,
                         prompt: str | None = None) -> SttResult: ...


class GroqStt:
    def __init__(self, api_key: str, model: str, timeout: float = 30.0):
        from groq import AsyncGroq

        self._c = AsyncGroq(api_key=api_key, timeout=timeout, max_retries=1)
        self.model = model
        self.name = f"groq/{model}"

    async def transcribe(self, wav, language=None, prompt=None) -> SttResult:
        kw = {"model": self.model, "file": ("turn.wav", wav), "temperature": 0.0,
              "response_format": "verbose_json"}
        if language:
            kw["language"] = language
        if prompt:
            kw["prompt"] = prompt
        r = await self._c.audio.transcriptions.create(**kw)
        lang = getattr(r, "language", None)
        if lang is None and isinstance(r, dict):
            lang = r.get("language")
        text = r.text if hasattr(r, "text") else r["text"]
        return SttResult(text=(text or "").strip(), language=norm_lang(lang) or language,
                         model=self.name)


_GEMINI_PROMPT = (
    "Transcribe this audio verbatim. The speaker uses Vietnamese or English "
    "(an academic electronics & telecommunications project discussion). {hint}"
    'Return JSON only: {{"language": "vi" or "en", "text": "<transcript>"}}.'
)


class GeminiStt:
    def __init__(self, api_key: str, model: str):
        from google import genai

        self._c = genai.Client(api_key=api_key)
        self.model = model
        self.name = f"gemini/{model}"

    async def transcribe(self, wav, language=None, prompt=None) -> SttResult:
        from google.genai import types

        hint = ""
        if language:
            hint += f"The language is {'Vietnamese' if language == 'vi' else 'English'}. "
        if prompt:
            hint += f"Domain terms that may appear: {prompt}. "
        r = await self._c.aio.models.generate_content(
            model=self.model,
            contents=[types.Part.from_bytes(data=wav, mime_type="audio/wav"),
                      _GEMINI_PROMPT.format(hint=hint)],
            config=types.GenerateContentConfig(temperature=0.0,
                                               response_mime_type="application/json"),
        )
        text, lang = parse_json_transcript(r.text or "")
        return SttResult(text=text, language=norm_lang(lang) or language, model=self.name)


def parse_json_transcript(raw: str) -> tuple[str, str | None]:
    raw = raw.strip()
    m = re.search(r"\{.*\}", raw, re.S)
    if m:
        try:
            obj = json.loads(m.group(0))
            return str(obj.get("text", "")).strip(), obj.get("language")
        except json.JSONDecodeError:
            pass
    return raw, None


class AllProvidersFailed(RuntimeError):
    pass


class SttRouter:
    """Try providers in order; first success wins."""

    def __init__(self, providers: list[SttProvider]):
        if not providers:
            raise ValueError("no STT providers configured")
        self.providers = providers

    async def transcribe(self, wav: bytes, language: Lang | None = None,
                         prompt: str | None = None) -> SttResult:
        errors = []
        for p in self.providers:
            try:
                return await p.transcribe(wav, language=language, prompt=prompt)
            except Exception as exc:  # provider SDKs raise heterogeneous errors
                log.warning("STT provider %s failed: %s", p.name, exc)
                errors.append(f"{p.name}: {exc}")
        raise AllProvidersFailed("; ".join(errors))
