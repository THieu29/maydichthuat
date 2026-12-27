"""Bounded media decoding and file-local speaker clustering."""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np
from fastapi import HTTPException

from .vad import FRAME
from .wav import SR, AudioError

MAX_BYTES = 64 * 1024**2
MAX_SECONDS = 1800


def decode_file(source, kind: str) -> np.ndarray:
    try:
        import av
    except ImportError as exc:
        raise HTTPException(503, "install media extra") from exc

    fmt = {"wav": "wav", "mp3": "mp3", "m4a": "mov"}.get(kind)
    if not fmt:
        raise AudioError("expected WAV, MP3 or M4A")
    chunks = []
    total = 0
    try:
        with av.open(source, format=fmt, options={"protocol_whitelist": "pipe"}) as media:
            if not media.streams.audio:
                raise AudioError("missing audio")
            resampler = av.AudioResampler(format="flt", layout="mono", rate=SR)
            for frame in media.decode(audio=0):
                for out in resampler.resample(frame):
                    total += out.samples
                    if total > MAX_SECONDS * SR:
                        raise HTTPException(413, "maximum 30 minutes")
                    chunks.append(out.to_ndarray().reshape(-1))
            chunks.extend(out.to_ndarray().reshape(-1) for out in resampler.resample(None))
    except (ValueError, OSError, av.FFmpegError) as exc:
        raise AudioError("invalid audio file") from exc
    if not chunks:
        raise AudioError("empty audio")
    audio = np.concatenate(chunks)
    if len(audio) > MAX_SECONDS * SR:
        raise HTTPException(413, "maximum 30 minutes")
    if not np.isfinite(audio).all():
        raise AudioError("invalid samples")
    return audio


@dataclass
class Segment:
    start: int
    end: int
    speaker: int | None


def diarize(audio, pipe):
    # Split at pauses, then inspect continuous speech in short windows.
    active = np.flatnonzero(pipe.vad.frame_probs(audio) >= pipe.vad.threshold)
    groups = np.split(active, np.where(np.diff(active) > 10)[0] + 1)
    centers = []
    segments = []
    for group in groups:
        if len(group) < 8:
            continue
        start = max(0, int(group[0]) * FRAME - SR // 8)
        end = min(len(audio), int(group[-1] + 1) * FRAME + SR // 8)
        count = max(1, round((end - start) / (3 * SR)))
        edges = np.linspace(start, end, count + 1, dtype=int).tolist()
        for left, right in zip(edges, edges[1:]):
            label = None
            emb = pipe._embed(audio[left:right]) if right - left >= SR else None
            if emb is not None and np.linalg.norm(emb) > 0:
                unit = emb / np.linalg.norm(emb)
                scores = [float(unit @ center) for center in centers]
                if scores and max(scores) >= pipe.s.spk_tau:
                    label = int(np.argmax(scores))
                    merged = centers[label] * 0.8 + unit * 0.2
                    centers[label] = merged / np.linalg.norm(merged)
                elif len(centers) < 32:
                    label = len(centers)
                    centers.append(unit)
            last = segments[-1] if segments else None
            if (last and last.speaker == label and left - last.end < SR
                    and right - last.start <= 45 * SR):
                last.end = right
            else:
                segments.append(Segment(left, right, label))
    # Keep a brief leading syllable with the immediately following speaker.
    merged = []
    for piece in segments:
        if (merged and merged[-1].speaker is None and merged[-1].end - merged[-1].start < SR
                and piece.start - merged[-1].end < SR // 5 and piece.speaker is not None
                and piece.end - merged[-1].start <= 45 * SR):
            piece.start = merged.pop().start
        merged.append(piece)
    return merged
