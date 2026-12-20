"""Runtime configuration (env vars / .env)."""

from __future__ import annotations

from functools import lru_cache
from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict

ROOT = Path(__file__).resolve().parents[2]


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=ROOT / ".env", extra="ignore")

    # Supabase
    supabase_url: str = ""
    supabase_service_role_key: str = ""
    audio_bucket: str = "audio"

    # Providers
    groq_api_key: str = ""
    gemini_api_key: str = ""
    stt_model: str = "whisper-large-v3"
    gemini_stt_model: str = "gemini-2.5-flash"
    llm_model: str = "llama-3.3-70b-versatile"
    gemini_llm_model: str = "gemini-2.5-flash"
    eval_mode: bool = False  # disables LLM fallback for fair comparison
    request_timeout_s: float = 30.0

    # Audio / VAD
    sample_rate: int = 16000
    max_turn_seconds: float = 60.0
    min_speech_seconds: float = 0.3
    vad_threshold: float = 0.5
    models_dir: Path = ROOT / "models"
    vad_model: str = "silero_vad.onnx"

    # Speaker ID
    spk_model: str = "3dspeaker_speech_eres2net_base_sv_zh-cn_3dspeaker_16k.onnx"
    spk_tau: float = 0.55
    spk_margin: float = 0.08
    spk_tau_low: float = 0.40
    spk_min_seconds: float = 1.0
    spk_ema_alpha: float = 0.1
    spk_ema_min_seconds: float = 2.0
    spk_enroll_max_drift: float = 0.35  # keep emb_current within this cosine distance of enrolled

    # Translation context
    glossary_top_k: int = 25
    history_turns: int = 6
    history_token_budget: int = 1500
    stt_prompt_max_terms: int = 40

    # Cache (eval)
    cache_dir: Path = ROOT / ".cache"

    # CORS (browser clients such as Vercel / localhost)
    cors_origins: str = ""
    cors_origin_regex: str = (
        r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$"
        r"|^https://[a-z0-9-]+\.vercel\.app$"
        r"|^https://[a-z0-9-]+\.workers\.dev$"
    )


@lru_cache
def get_settings() -> Settings:
    return Settings()
