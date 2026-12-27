"""On-device synthesis. Never register or retain a reference voice."""
import io
import tempfile
import threading
import wave
from functools import lru_cache
from pathlib import Path

from fastapi import HTTPException

from .wav import AudioError

_lock = threading.Lock()


@lru_cache(maxsize=1)
def engine():
    from vieneu import Vieneu

    return Vieneu(mode="v3turbo")


def synthesize(data: bytes, text: str) -> bytes:
    try:
        with wave.open(io.BytesIO(data)) as ref:
            rate = ref.getframerate()
            frames = ref.getnframes()
            if not (3 * rate <= frames <= 8 * rate and ref.getsampwidth() == 2
                    and ref.getnchannels() in (1, 2) and 8000 <= rate <= 48000
                    and len(ref.readframes(frames)) == frames * 2 * ref.getnchannels()):
                raise AudioError("expected 3-8 seconds of PCM16")
    except (wave.Error, EOFError) as exc:
        raise AudioError("invalid reference") from exc
    with _lock, tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "reference.wav"
        path.write_bytes(data)
        try:
            model = engine()
            audio = model.infer(text=text, ref_audio=str(path), denoise=False)
            output = Path(tmp) / "speech.wav"
            model.save(audio, str(output))
            return output.read_bytes()
        except Exception as exc:
            raise HTTPException(503, "local voice engine unavailable") from exc
