"""Speaker embedding extraction (sherpa-onnx) and matching."""

from __future__ import annotations

import logging
from dataclasses import dataclass
from pathlib import Path
from typing import Protocol

import numpy as np

from ..models import Speaker

log = logging.getLogger(__name__)


class Embedder(Protocol):
    name: str

    def embed(self, audio: np.ndarray, sr: int = 16000) -> np.ndarray: ...


class SherpaEmbedder:
    def __init__(self, model_path: Path, num_threads: int = 1):
        import sherpa_onnx

        if not Path(model_path).exists():
            raise FileNotFoundError(model_path)
        cfg = sherpa_onnx.SpeakerEmbeddingExtractorConfig(
            model=str(model_path), num_threads=num_threads, provider="cpu")
        if not cfg.validate():
            raise ValueError(f"invalid speaker model config: {model_path}")
        self._ex = sherpa_onnx.SpeakerEmbeddingExtractor(cfg)
        self.name = Path(model_path).stem
        self.dim = self._ex.dim

    def embed(self, audio: np.ndarray, sr: int = 16000) -> np.ndarray:
        stream = self._ex.create_stream()
        stream.accept_waveform(sample_rate=sr, waveform=np.ascontiguousarray(audio, dtype=np.float32))
        stream.input_finished()
        if not self._ex.is_ready(stream):
            raise ValueError("audio too short for speaker embedding")
        return l2norm(np.asarray(self._ex.compute(stream), dtype=np.float32))


def l2norm(v: np.ndarray | list[float]) -> np.ndarray:
    arr = np.asarray(v, dtype=np.float32)
    n = float(np.linalg.norm(arr))
    return arr / n if n > 0 else arr


def cosine(a: np.ndarray, b: np.ndarray) -> float:
    return float(np.dot(l2norm(a), l2norm(b)))


@dataclass
class Match:
    speaker: Speaker | None
    score: float
    margin: float
    scores: dict[str, float]


def speaker_vector(sp: Speaker, model: str | None = None) -> np.ndarray | None:
    if model and sp.emb_model and sp.emb_model != model:
        return None  # enrolled with a different model
    v = sp.emb_current or sp.emb_enrolled
    return np.asarray(v, dtype=np.float32) if v else None


def match(emb: np.ndarray, speakers: list[Speaker], model: str | None = None) -> Match:
    scores: dict[str, float] = {}
    for sp in speakers:
        v = speaker_vector(sp, model)
        if v is not None and v.shape == emb.shape:
            s = cosine(emb, v)
            if sp.emb_current and sp.emb_enrolled:  # be robust to drift: take the max
                s = max(s, cosine(emb, np.asarray(sp.emb_enrolled, dtype=np.float32)))
            scores[sp.id] = s
    if not scores:
        return Match(None, 0.0, 0.0, scores)
    ranked = sorted(scores.items(), key=lambda kv: kv[1], reverse=True)
    best_id, best = ranked[0]
    second = ranked[1][1] if len(ranked) > 1 else -1.0
    sp = next(s for s in speakers if s.id == best_id)
    return Match(sp, best, best - second, scores)


def ema_update(sp: Speaker, emb: np.ndarray, alpha: float, max_drift: float) -> list[float] | None:
    """Return the new emb_current, or None if the update would drift too far from enrollment."""
    base = speaker_vector(sp)
    if base is None:
        return None
    new = l2norm((1 - alpha) * base + alpha * emb)
    if sp.emb_enrolled is not None:
        if 1.0 - cosine(new, np.asarray(sp.emb_enrolled, dtype=np.float32)) > max_drift:
            return None
    return new.astype(float).tolist()


def merge_enrollment(sp: Speaker, emb: np.ndarray, seconds: float) -> list[float]:
    """Duration-weighted average of an existing enrollment with a new sample."""
    if sp.emb_enrolled is None or sp.enroll_seconds <= 0:
        return l2norm(emb).astype(float).tolist()
    old = np.asarray(sp.emb_enrolled, dtype=np.float32)
    w = sp.enroll_seconds
    return l2norm((old * w + emb * seconds) / (w + seconds)).astype(float).tolist()
