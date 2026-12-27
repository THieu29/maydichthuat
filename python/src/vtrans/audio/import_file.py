"""Unbounded media decoding and file-local speaker clustering."""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np
from fastapi import HTTPException

from . import wav
from .vad import FRAME
from .wav import SR, AudioError

_FORMAT_MAP = {
    "wav": "wav",
    "mp3": "mp3",
    "m4a": "mov",
    "mp4": "mov",
    "mov": "mov",
    "ogg": "ogg",
    "opus": "ogg",
    "flac": "flac",
    "webm": "matroska",
    "aac": "aac",
}


def decode_file(source, kind: str) -> np.ndarray:
    kind = (kind or "").strip().lower()
    try:
        import av
    except ImportError as exc:
        if kind == "wav":
            raw = source.read()
            audio = wav.decode(raw, SR)
            if audio.size == 0:
                raise AudioError("empty audio")
            if not np.isfinite(audio).all():
                raise AudioError("invalid samples")
            return audio
        raise HTTPException(503, "install media extra") from exc

    fmt = _FORMAT_MAP.get(kind)
    # PyAV can report zero streams for SpooledTemporaryFile wrappers; use the backing IO object.
    stream_src = getattr(source, "_file", source)
    chunks = []
    try:
        open_kwargs = {"options": {"protocol_whitelist": "pipe"}}
        if fmt is not None:
            open_kwargs["format"] = fmt
        with av.open(stream_src, **open_kwargs) as media:
            if not media.streams.audio:
                raise AudioError("missing audio")
            resampler = av.AudioResampler(format="flt", layout="mono", rate=SR)
            for frame in media.decode(audio=0):
                for out in resampler.resample(frame):
                    chunks.append(out.to_ndarray().reshape(-1))
            chunks.extend(out.to_ndarray().reshape(-1) for out in resampler.resample(None))
    except AudioError:
        raise
    except (ValueError, OSError, av.FFmpegError) as exc:
        raise AudioError("invalid audio file") from exc
    if not chunks:
        raise AudioError("empty audio")
    audio = np.concatenate(chunks)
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
