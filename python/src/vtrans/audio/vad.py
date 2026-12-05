"""Voice activity detection: Silero VAD v5 (ONNX) with an energy-based fallback."""

from __future__ import annotations

import logging
from dataclasses import dataclass
from pathlib import Path

import numpy as np

log = logging.getLogger(__name__)

FRAME = 512  # 32 ms @ 16 kHz
CONTEXT = 64


@dataclass
class VadResult:
    audio: np.ndarray  # trimmed audio (start..end of speech, padded)
    speech_seconds: float
    start_s: float
    end_s: float

    @property
    def has_speech(self) -> bool:
        return self.speech_seconds > 0


class Vad:
    def __init__(self, model_path: Path | None = None, threshold: float = 0.5,
                 pad_ms: int = 150, sr: int = 16000):
        self.threshold = threshold
        self.pad = int(sr * pad_ms / 1000)
        self.sr = sr
        self._sess = None
        if model_path and Path(model_path).exists():
            import onnxruntime as ort

            opts = ort.SessionOptions()
            opts.intra_op_num_threads = 1
            opts.inter_op_num_threads = 1
            self._sess = ort.InferenceSession(str(model_path), sess_options=opts,
                                              providers=["CPUExecutionProvider"])
        else:
            log.warning("Silero VAD model not found (%s); using energy VAD", model_path)

    @property
    def backend(self) -> str:
        return "silero" if self._sess else "energy"

    def frame_probs(self, audio: np.ndarray) -> np.ndarray:
        n = int(np.ceil(audio.size / FRAME)) if audio.size else 0
        if n == 0:
            return np.zeros(0, dtype=np.float32)
        padded = np.zeros(n * FRAME, dtype=np.float32)
        padded[: audio.size] = audio
        if self._sess is None:
            return self._energy_probs(padded.reshape(n, FRAME))
        state = np.zeros((2, 1, 128), dtype=np.float32)
        context = np.zeros((1, CONTEXT), dtype=np.float32)
        sr = np.array(self.sr, dtype=np.int64)
        probs = np.empty(n, dtype=np.float32)
        for i in range(n):
            chunk = padded[i * FRAME:(i + 1) * FRAME][None, :]
            x = np.concatenate([context, chunk], axis=1)
            out, state = self._sess.run(None, {"input": x, "state": state, "sr": sr})
            probs[i] = float(np.asarray(out).reshape(-1)[0])
            context = chunk[:, -CONTEXT:]
        if float(np.mean(probs >= self.threshold)) < 0.25:
            e_probs = self._energy_probs(padded.reshape(n, FRAME))
            if float(np.mean(e_probs >= self.threshold)) >= 0.25:
                return np.maximum(probs, e_probs * 0.85)
        return probs

    @staticmethod
    def _energy_probs(frames: np.ndarray) -> np.ndarray:
        rms = np.sqrt(np.mean(frames ** 2, axis=1) + 1e-12)
        db = 20 * np.log10(rms + 1e-12)
        # map -50 dBFS -> 0, -30 dBFS -> 1
        return np.clip((db + 50.0) / 20.0, 0.0, 1.0).astype(np.float32)

    def process(self, audio: np.ndarray) -> VadResult:
        probs = self.frame_probs(audio)
        speech = probs >= self.threshold
        # smooth: remove isolated single speech frames
        if speech.size >= 3:
            iso = speech & ~np.roll(speech, 1) & ~np.roll(speech, -1)
            speech = speech & ~iso
        idx = np.flatnonzero(speech)
        if idx.size == 0:
            return VadResult(audio[:0], 0.0, 0.0, 0.0)
        start = max(0, idx[0] * FRAME - self.pad)
        end = min(audio.size, (idx[-1] + 1) * FRAME + self.pad)
        return VadResult(
            audio=audio[start:end],
            speech_seconds=idx.size * FRAME / self.sr,
            start_s=start / self.sr,
            end_s=end / self.sr,
        )
