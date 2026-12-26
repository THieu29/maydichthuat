"""Chat LLM providers with fallback routing."""

from __future__ import annotations

import logging
from dataclasses import dataclass
from typing import Protocol

from tenacity import AsyncRetrying, retry_if_exception, stop_after_attempt, wait_exponential

log = logging.getLogger(__name__)


@dataclass
class LlmResult:
    text: str
    model: str


class LlmProvider(Protocol):
    name: str

    async def chat(self, messages: list[dict], max_tokens: int = 512) -> LlmResult: ...


class GroqLlm:
    def __init__(self, api_key: str, model: str, timeout: float = 30.0):
        from groq import AsyncGroq

        self._c = AsyncGroq(api_key=api_key, timeout=timeout, max_retries=0)
        self.model = model
        self.name = f"groq/{model}"

    async def chat(self, messages, max_tokens=512) -> LlmResult:
        r = await self._c.chat.completions.create(
            model=self.model, messages=messages, temperature=0.0, max_tokens=max_tokens)
        return LlmResult((r.choices[0].message.content or "").strip(), self.name)


class GeminiLlm:
    def __init__(self, api_key: str, model: str):
        from google import genai

        self._c = genai.Client(api_key=api_key)
        self.model = model
        self.name = f"gemini/{model}"

    async def chat(self, messages, max_tokens=512) -> LlmResult:
        from google.genai import types

        system = "\n\n".join(m["content"] for m in messages if m["role"] == "system")
        contents = [
            types.Content(role="model" if m["role"] == "assistant" else "user",
                          parts=[types.Part.from_text(text=m["content"])])
            for m in messages if m["role"] != "system"
        ]
        cfg_kw: dict = {"system_instruction": system or None, "temperature": 0.0,
                        "max_output_tokens": max_tokens}
        if "2.5" in self.model:
            cfg_kw["thinking_config"] = types.ThinkingConfig(thinking_budget=0)
        r = await self._c.aio.models.generate_content(
            model=self.model, contents=contents,
            config=types.GenerateContentConfig(**cfg_kw),
        )
        return LlmResult((r.text or "").strip(), self.name)


def _transient(exc: BaseException) -> bool:
    status = getattr(exc, "status_code", None) or getattr(exc, "code", None)
    if isinstance(status, int):
        return status == 429 or status >= 500
    name = type(exc).__name__.lower()
    return any(k in name for k in ("timeout", "connection", "ratelimit"))


class LlmRouter:
    """Primary provider with retries; fallbacks only when `allow_fallback`."""

    def __init__(self, providers: list[LlmProvider], allow_fallback: bool = True,
                 attempts: int = 3, max_wait: float = 20.0):
        if not providers:
            raise ValueError("no LLM providers configured")
        self.providers = providers
        self.allow_fallback = allow_fallback
        self.attempts = attempts
        self.max_wait = max_wait

    async def _call(self, p: LlmProvider, messages, max_tokens, attempts) -> LlmResult:
        async for attempt in AsyncRetrying(
            stop=stop_after_attempt(attempts),
            wait=wait_exponential(multiplier=1, min=1, max=self.max_wait),
            retry=retry_if_exception(_transient), reraise=True,
        ):
            with attempt:
                return await p.chat(messages, max_tokens=max_tokens)
        raise RuntimeError("unreachable")

    async def chat(self, messages: list[dict], max_tokens: int = 512) -> LlmResult:
        chain = self.providers if self.allow_fallback else self.providers[:1]
        errors = []
        for i, p in enumerate(chain):
            # primary gets full retries (essential in eval mode); fallbacks get one shot
            n = self.attempts if (i == 0 or not self.allow_fallback) else 1
            if self.allow_fallback and i == 0 and len(chain) > 1:
                n = min(n, 2)  # fail over quickly in live mode
            try:
                return await self._call(p, messages, max_tokens, n)
            except Exception as exc:
                log.warning("LLM provider %s failed: %s", p.name, exc)
                errors.append(f"{p.name}: {exc}")
        raise RuntimeError("all LLM providers failed: " + "; ".join(errors))
