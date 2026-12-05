"""WAV decode/encode helpers. Internal format: float32 mono numpy array @ 16 kHz."""

from __future__ import annotations

import io

import numpy as np
import soundfile as sf

SR = 16000


class AudioError(ValueError):
    pass


def decode(data: bytes, target_sr: int = SR) -> np.ndarray:
    try:
        audio, sr = sf.read(io.BytesIO(data), dtype="float32", always_2d=True)
    except Exception as exc:  # soundfile raises various errors
        raise AudioError(f"invalid audio: {exc}") from exc
    audio = audio.mean(axis=1)
    if sr != target_sr:
        audio = resample(audio, sr, target_sr)
    return np.ascontiguousarray(audio, dtype=np.float32)


def decode_pcm16(data: bytes) -> np.ndarray:
    """Raw little-endian PCM16 mono @16 kHz (device fallback format)."""
    if len(data) % 2:
        raise AudioError("odd PCM length")
    return (np.frombuffer(data, dtype="<i2").astype(np.float32) / 32768.0).copy()


def resample(audio: np.ndarray, sr: int, target_sr: int) -> np.ndarray:
    if audio.size == 0:
        return audio
    n = int(round(audio.size * target_sr / sr))
    x_old = np.linspace(0.0, 1.0, audio.size, endpoint=False)
    x_new = np.linspace(0.0, 1.0, n, endpoint=False)
    return np.interp(x_new, x_old, audio).astype(np.float32)


def encode(audio: np.ndarray, sr: int = SR) -> bytes:
    buf = io.BytesIO()
    sf.write(buf, audio, sr, format="WAV", subtype="PCM_16")
    return buf.getvalue()


def duration(audio: np.ndarray, sr: int = SR) -> float:
    return audio.size / sr


def normalize(audio: np.ndarray, peak: float = 0.9) -> np.ndarray:
    m = float(np.max(np.abs(audio))) if audio.size else 0.0
    if m < 1e-4:
        return audio
    return (audio * (peak / m)).astype(np.float32)
