"""Service wiring: builds VAD, speaker embedder, STT/LLM routers, translator, repo."""

from __future__ import annotations

import logging
from dataclasses import dataclass

from .audio.vad import Vad
from .auth import SupabaseUserVerifier, UserVerifier
from .config import Settings
from .llm.providers import GeminiLlm, GroqLlm, LlmRouter
from .pipeline import Pipeline
from .repo.base import Repo
from .speaker.embedder import Embedder, SherpaEmbedder
from .stt.providers import GeminiStt, GroqStt, SttRouter
from .translate.translator import Translator

log = logging.getLogger(__name__)


@dataclass
class Services:
    settings: Settings
    repo: Repo
    pipeline: Pipeline
    verify_user: UserVerifier


def build_vad(s: Settings) -> Vad:
    return Vad(s.models_dir / s.vad_model, threshold=s.vad_threshold, sr=s.sample_rate)


def build_embedder(s: Settings) -> Embedder | None:
    try:
        return SherpaEmbedder(s.models_dir / s.spk_model)
    except Exception as exc:
        log.warning("speaker embedder unavailable: %s", exc)
        return None


def build_stt(s: Settings) -> SttRouter:
    providers = []
    if s.groq_api_key:
        providers.append(GroqStt(s.groq_api_key, s.stt_model, s.request_timeout_s))
    if s.gemini_api_key:
        providers.append(GeminiStt(s.gemini_api_key, s.gemini_stt_model))
    return SttRouter(providers)


def build_llm(s: Settings) -> LlmRouter:
    providers = []
    if s.groq_api_key:
        providers.append(GroqLlm(s.groq_api_key, s.llm_model, s.request_timeout_s))
    if s.gemini_api_key:
        providers.append(GeminiLlm(s.gemini_api_key, s.gemini_llm_model))
    return LlmRouter(providers, allow_fallback=not s.eval_mode)


def build_translator(s: Settings, llm: LlmRouter) -> Translator:
    return Translator(llm, None, top_k=s.glossary_top_k, history_turns=s.history_turns,
                      token_budget=s.history_token_budget)


async def build_services(s: Settings) -> Services:
    from .repo.supabase_repo import SupabaseRepo

    if not (s.supabase_url and s.supabase_service_role_key):
        raise RuntimeError("SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are required")
    repo = await SupabaseRepo.create(s.supabase_url, s.supabase_service_role_key, s.audio_bucket)
    translator = build_translator(s, build_llm(s))
    pipeline = Pipeline(s, repo, build_vad(s), build_stt(s), translator, build_embedder(s))
    return Services(s, repo, pipeline, SupabaseUserVerifier(repo.c))
