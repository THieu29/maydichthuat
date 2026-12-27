import io
from types import SimpleNamespace

import numpy as np
import pytest
from fastapi.testclient import TestClient

from vtrans.audio import import_file, voice, wav
from vtrans.audio.vad import Vad
from vtrans.config import Settings
from vtrans.main import create_app
from vtrans.models import Session, Turn
from vtrans.services import Services

av = pytest.importorskip("av")


@pytest.mark.parametrize(("fmt", "codec", "ext"), [("mp3", "libmp3lame", "mp3"), ("mp4", "aac", "m4a")])
def test_decode_compressed(fmt, codec, ext):
    f = io.BytesIO()
    with av.open(f, "w", format=fmt) as output:
        stream = output.add_stream(codec, rate=16000)
        stream.cctx.layout = "mono"
        audio = np.sin(np.arange(32000) * 0.08).astype("float32")
        frame = av.AudioFrame.from_ndarray(audio[None, :], format="flt", layout="mono")
        frame.sample_rate = 16000
        for packet in [*stream.encode(frame), *stream.encode(None)]:
            output.mux(packet)
    f.seek(0)
    result = import_file.decode_file(f, ext)
    assert 31000 < len(result) < 34000 and result.max() > 0.1


class FakePipe:
    vad = Vad()
    s = Settings()

    def _embed(self, samples):
        return np.array([1., 0.]) if samples.mean() > 0 else np.array([0., 1.])

    async def process(self, session, data):
        return Turn(id="abc", session_id=session.id, idx=1, status="ok", translation="Hello")

    async def drain(self):
        pass


def test_switch_and_long_recording():
    sound = np.ones(3 * wav.SR, dtype="float32") * 0.2
    gap = np.zeros(wav.SR)
    pieces = import_file.diarize(np.concatenate([sound, gap, -sound, gap, sound]), FakePipe())
    assert [p.speaker for p in pieces] == [0, 1, 0]
    pieces = import_file.diarize(np.tile(sound, 34), FakePipe())
    assert len(pieces) >= 3 and all(p.end - p.start <= wav.SR * 45 for p in pieces)
    assert pieces[0].start == 0 and pieces[-1].end == 102 * wav.SR


def test_demo_speakers_return_to_first():
    from vtrans.config import ROOT
    from vtrans.services import build_embedder, build_vad

    settings = Settings()
    embedder = build_embedder(settings)
    assert embedder is not None
    pipe = SimpleNamespace(s=settings, vad=build_vad(settings),
                           _embed=lambda x: embedder.embed(x, wav.SR))
    folder = ROOT / "data" / "dialogues" / "demo_01"
    a, b = [wav.decode((folder / name).read_bytes()) for name in ("01.wav", "02.wav")]
    gap = np.zeros(wav.SR, dtype="float32")
    result = import_file.diarize(np.concatenate([a, gap, b, gap, a]), pipe)
    assert [p.speaker for p in result] == [0, 1, 0]


def test_endpoints(monkeypatch):
    async def session(_):
        return Session(id="s", owner="me", title="Test")

    async def verify(_):
        return "me"

    async def update(turn, field):
        assert field == "speaker_name"

    async def turns(_):
        return [Turn(id="abc", session_id="s", idx=1, status="ok", translation="Hello")]

    repo = SimpleNamespace(get_session=session, update_turn=update, all_turns=turns)
    app = create_app(Services(Settings(), repo, FakePipe(), verify))
    path = "/v1/sessions/s/"
    files = {"file": ("a.wav", wav.encode(np.ones(64000, dtype="float32") * 0.2))}
    with TestClient(app, base_url="http://127.0.0.1", client=("127.0.0.1", 5000)) as c:
        assert c.post(path + "audio-files", files=files).status_code == 401
        c.headers["Authorization"] = "Bearer test"
        result = c.post(path + "audio-files", files=files)
        assert result.status_code == 200
        payload = result.json()
        assert payload["segments"][0]["speaker_name"] == "Speaker 1"
        assert "Test" in payload["summary"]
        assert "BIÊN BẢN CUỘC HỌP" in payload["minutes_md"]

        # Ephemeral endpoint works without Authorization and without size/duration cap
        ephemeral = c.post(
            "/v1/audio-files/translate",
            files=files,
            headers={"Authorization": ""},
        )
        assert ephemeral.status_code == 200
        ep_payload = ephemeral.json()
        assert ep_payload["segments"][0]["speaker_name"] == "Speaker 1"
        assert "summary" in ep_payload and "minutes_md" in ep_payload

        # Empty upload returns 400
        empty = c.post(
            "/v1/audio-files/translate",
            files={"file": ("empty.wav", b"")},
            headers={"Authorization": ""},
        )
        assert empty.status_code == 400

        body = {"turn_id": "abc"}
        assert c.post(path + "voice", data=body, files=files).status_code == 422
        monkeypatch.setattr(voice, "synthesize", lambda data, text: text.encode())
        body["consent"] = "true"
        assert c.post(path + "voice", data=body, files=files).content == b"Hello"
        c.headers["Host"] = "remote.example"
        assert c.post(path + "audio-files", files=files).status_code == 200
        assert c.post(path + "voice", data=body, files=files).status_code == 403
