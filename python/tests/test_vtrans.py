"""Comprehensive unit & integration test suite for vtrans (offline, deterministic)."""

from __future__ import annotations

import numpy as np
import pytest
from fastapi.testclient import TestClient

from eval.metrics import bleu_chrf, compute_eer, evaluate_terms, wer_cer
from tools.validate_dataset import validate
from vtrans.audio import wav as wavio
from vtrans.audio.vad import Vad
from vtrans.config import ROOT, Settings
from vtrans.llm.providers import LlmResult, LlmRouter
from vtrans.main import create_app
from vtrans.minutes import generate_meeting_minutes, parse_minutes_response
from vtrans.models import GlossaryTerm, Session, Speaker, Turn
from vtrans.pipeline import Pipeline, decide, fallback_speaker
from vtrans.repo.base import MemoryRepo
from vtrans.services import Services
from vtrans.speaker.embedder import Match, SherpaEmbedder, cosine, ema_update, l2norm, match
from vtrans.stt.lid import guess_lang, vi_score
from vtrans.stt.providers import AllProvidersFailed, SttResult, SttRouter
from vtrans.translate.glossary import GlossaryIndex, load_csv
from vtrans.translate.translator import TranslationRequest, Translator, build_messages, select_history


# ------------------------------------------------------------------ glossary & context
def test_glossary_longest_match_and_aliases():
    terms = load_csv(ROOT / "data" / "glossary_dtvt.csv")
    assert len(terms) >= 130
    idx = GlossaryIndex(terms)

    hits_vi = idx.find("Em dùng mạch lọc thông thấp và biến đổi FFT trước bộ biến đổi ADC.", "vi")
    found_en = {h.term.en for h in hits_vi}
    assert "low-pass filter" in found_en
    assert "fast Fourier transform" in found_en
    assert "analog-to-digital converter" in found_en

    # unaccented Vietnamese multi-syllable matching
    hits_no_acc = idx.find("thiet ke bo loc thong thap bac hai", "vi")
    assert any(h.term.en == "low-pass filter" for h in hits_no_acc)

    # English plural / alias matching
    hits_en = idx.find("We cascade two LPF stages before the ADCs and measure S-parameters.", "en")
    found_vi = {h.term.vi for h in hits_en}
    assert "bộ lọc thông thấp" in found_vi
    assert "bộ chuyển đổi tương tự sang số" in found_vi
    assert "tham số tán xạ" in found_vi

    # 2-letter acronyms must not false-match common lowercase words (am, pm, via, ...)
    assert idx.find("I am designing a filter at 2 pm via trial and error.", "en") == []

    # code-switched acronyms inside Vietnamese utterances
    hits_cs = idx.find("Em đo S11 trên VNA rồi đọc dữ liệu qua I2S dùng DMA.", "vi")
    found_cs = {h.term.vi for h in hits_cs}
    assert {
        "suy hao phản xạ", "máy phân tích mạng véc-tơ", "giao tiếp I2S", "truy cập bộ nhớ trực tiếp"
    } <= found_cs


def test_full_dataset_integrity():
    errors, rows = validate(ROOT / "data" / "glossary_dtvt.csv", ROOT / "data" / "dialogues")
    assert errors == []
    assert len(rows) == 6
    assert sum(r["turns"] for r in rows) == 80


def test_history_budget_and_three_prompt_modes():
    terms = [GlossaryTerm(vi="bộ lọc thông thấp", en="low-pass filter")]
    h1 = Turn(id="1", session_id="s", idx=1, status="ok", speaker_role="teacher",
              src_lang="en", tgt_lang="vi", asr_text="Check the low-pass filter.",
              translation="Kiểm tra bộ lọc thông thấp.",
              glossary_hits=[["bộ lọc thông thấp", "low-pass filter"]])
    h2 = Turn(id="2", session_id="s", idx=2, status="no_speech")
    h3 = Turn(id="3", session_id="s", idx=3, status="ok", speaker_role="student",
              src_lang="vi", tgt_lang="en", asr_text="Dạ tần số cắt là 2 kHz.",
              translation="The cutoff frequency is 2 kHz.")

    kept = select_history([h1, h2, h3], n=6, budget=1000)
    assert [t.id for t in kept] == ["1", "3"]  # no_speech filtered

    tight = select_history([h1, h3], n=6, budget=20)
    assert [t.id for t in tight] == ["3"]  # oldest dropped first

    req_ind = TranslationRequest(text="Nó bị suy hao.", src="vi", tgt="en",
                                 mode="independent", speaker_role="student", history=kept)
    msgs_ind = build_messages(req_ind, [], [])
    assert len(msgs_ind) == 2
    assert "Terminology" not in msgs_ind[0]["content"]

    req_gh = TranslationRequest(text="Em đã đo lại mạch lọc thông thấp.", src="vi", tgt="en",
                                mode="glossary_history", speaker_role="student", history=kept)
    msgs_gh = build_messages(req_gh, terms, kept)
    assert len(msgs_gh) == 4
    assert "bộ lọc thông thấp => low-pass filter" in msgs_gh[0]["content"]
    assert "Conversation so far" in msgs_gh[1]["content"]


# ------------------------------------------------------------------ speaker ID & LID
def test_speaker_matching_and_ema_drift_guard():
    v1 = l2norm([1.0, 0.0, 0.0]).tolist()
    v2 = l2norm([0.0, 1.0, 0.0]).tolist()
    s1 = Speaker(id="gv", name="GV", lang="en", role="teacher", emb_model="m",
                 emb_enrolled=v1, emb_current=v1)
    s2 = Speaker(id="sv", name="SV", lang="vi", role="student", emb_model="m",
                 emb_enrolled=v2, emb_current=v2)

    q = l2norm([0.95, 0.1, 0.0])
    m = match(q, [s1, s2], "m")
    assert m.speaker and m.speaker.id == "gv"
    assert m.score > 0.9 and m.margin > 0.7

    # EMA update accepted when close to enrolled, rejected when drifting too far
    ok_new = ema_update(s1, q, alpha=0.2, max_drift=0.2)
    assert ok_new is not None
    far = l2norm([-1.0, 0.0, 0.0])
    assert ema_update(s1, far, alpha=0.9, max_drift=0.2) is None


def test_language_decision_tree_and_heuristics():
    s = Settings()
    sp_vi = Speaker(id="sv", name="SV", lang="vi", role="student")
    sp_auto = Speaker(id="bi", name="Bi", lang="auto", role="teacher")

    # confident speaker with fixed lang -> direct lang="vi", method="speaker"
    d1 = decide(None, Match(sp_vi, 0.75, 0.25, {"sv": 0.75}), speech_s=2.0, s=s)
    assert (d1.lang, d1.method, d1.confident) == ("vi", "speaker", True)

    # confident speaker with lang="auto" -> speaker identified, lang deferred to Whisper
    d2 = decide(None, Match(sp_auto, 0.80, 0.30, {"bi": 0.80}), speech_s=2.0, s=s)
    assert d2.lang is None and d2.speaker == sp_auto and d2.confident

    # low margin or short utterance -> fallback to Whisper LID
    d3 = decide(None, Match(sp_vi, 0.75, 0.02, {"sv": 0.75}), speech_s=2.0, s=s)
    assert d3.lang is None and not d3.confident

    # session language lock overrides
    d4 = decide("en", Match(sp_vi, 0.8, 0.3, {"sv": 0.8}), speech_s=2.0, s=s)
    assert (d4.lang, d4.method) == ("en", "lock")

    # text heuristic for unexpected Whisper language code
    assert vi_score("Em thiết kế bộ lọc thông thấp bậc bốn") > 0.5
    assert guess_lang("Em thiết kế bộ lọc thông thấp") == "vi"
    assert guess_lang("We measured the return loss with a VNA") == "en"

    # fallback speaker compatible with detected language
    fb = fallback_speaker(Match(sp_vi, 0.48, 0.05, {"sv": 0.48}), [sp_vi], "vi", tau_low=0.40)
    assert fb == sp_vi


# ------------------------------------------------------------------ routers & fallback
class _FailStt:
    name = "fail-stt"

    async def transcribe(self, wav, language=None, prompt=None):
        raise RuntimeError("429 rate limit")


class _OkStt:
    name = "mock-stt"

    async def transcribe(self, wav, language=None, prompt=None):
        lang = language or "vi"
        txt = "Em dùng bộ lọc thông thấp." if lang == "vi" else "Use a low-pass filter."
        return SttResult(text=txt, language=lang, model=self.name)


class _FailLlm:
    name = "fail-llm"

    async def chat(self, messages, max_tokens=512):
        exc = RuntimeError("overloaded")
        exc.status_code = 503  # type: ignore[attr-defined]
        raise exc


class _OkLlm:
    name = "mock-llm"

    async def chat(self, messages, max_tokens=512):
        sys_txt = messages[0]["content"]
        has_gloss = "Terminology" in sys_txt
        has_hist = any("Conversation so far" in m["content"] for m in messages)
        tag = "GH" if (has_gloss and has_hist) else ("G" if has_gloss else "I")
        return LlmResult(text=f"[{tag}] I use a low-pass filter.", model=self.name)


async def test_routers_fallback_and_eval_lock():
    stt = SttRouter([_FailStt(), _OkStt()])
    r = await stt.transcribe(b"RIFF", language="vi")
    assert r.model == "mock-stt"

    with pytest.raises(AllProvidersFailed):
        await SttRouter([_FailStt()]).transcribe(b"RIFF")

    # live mode falls back to second provider
    llm_live = LlmRouter([_FailLlm(), _OkLlm()], allow_fallback=True, attempts=1)
    assert (await llm_live.chat([{"role": "user", "content": "hi"}])).model == "mock-llm"

    # eval mode forbids fallback so all 3 modes share the exact same model
    llm_eval = LlmRouter([_FailLlm(), _OkLlm()], allow_fallback=False, attempts=1)
    with pytest.raises(RuntimeError):
        await llm_eval.chat([{"role": "user", "content": "hi"}])


# ------------------------------------------------------------------ VAD, pipeline & API
def test_vad_and_sherpa_embedder_on_demo_audio():
    s = Settings()
    vad = Vad(s.models_dir / s.vad_model)
    assert vad.backend == "silero"

    # pure silence -> no speech
    silence = np.zeros(16000, dtype=np.float32)
    assert not vad.process(silence).has_speech

    # demo speech -> detected & speaker embeddings separate teacher vs student
    emb = SherpaEmbedder(s.models_dir / s.spk_model)
    d_dir = ROOT / "data" / "dialogues" / "demo_01"
    e_teacher = emb.embed(wavio.decode((d_dir / "enroll" / "spk_teacher.wav").read_bytes()))
    e_student = emb.embed(wavio.decode((d_dir / "enroll" / "spk_student.wav").read_bytes()))
    u_teacher = emb.embed(wavio.decode((d_dir / "01.wav").read_bytes()))
    assert cosine(u_teacher, e_teacher) > cosine(u_teacher, e_student) + 0.15


def test_full_api_and_pipeline_flow():
    s = Settings()
    terms = load_csv(ROOT / "data" / "glossary_dtvt.csv")
    repo = MemoryRepo(glossary=terms)
    sp_t = Speaker(id="spk_teacher", name="Prof", role="teacher", lang="en", owner="u1")
    sp_s = Speaker(id="spk_student", name="Minh", role="student", lang="vi", owner="u1")
    sess = Session(id="sess1", owner="u1", title="Đồ án", translate_mode="glossary_history")
    repo.add_session(sess, [sp_t, sp_s])
    repo.add_device("desk-01", "secret-tok", owner="u1")

    vad = Vad(s.models_dir / s.vad_model)
    emb = SherpaEmbedder(s.models_dir / s.spk_model)
    translator = Translator(LlmRouter([_OkLlm()]), GlossaryIndex(terms))
    pipe = Pipeline(s, repo, vad, SttRouter([_OkStt()]), translator, emb)

    async def fake_verify(token: str) -> str | None:
        return "u1" if token == "user-jwt" else None

    app = create_app(Services(s, repo, pipe, fake_verify))
    d_dir = ROOT / "data" / "dialogues" / "demo_01"
    auth = {"Authorization": "Bearer user-jwt"}
    dev_hdr = {"X-Device-Token": "secret-tok"}

    with TestClient(app) as c:
        assert c.get("/healthz").json()["ok"] is True
        assert c.post("/v1/turns", content=b"x").status_code == 401

        # before binding a session -> 409 Conflict
        w01 = (d_dir / "01.wav").read_bytes()
        assert c.post("/v1/turns", content=w01, headers=dev_hdr).status_code == 409

        # arm enrollment for both speakers via the desk device
        for sid in ("spk_teacher", "spk_student"):
            c.post("/v1/devices/desk-01/enroll", json={"speaker_id": sid}, headers=auth)
            wav_e = (d_dir / "enroll" / f"{sid}.wav").read_bytes()
            r = c.post("/v1/turns", content=wav_e, headers=dev_hdr)
            assert r.status_code == 200 and r.json()["type"] == "enroll"

        # bind active session and stream two turns (EN teacher -> VI student)
        c.post("/v1/devices/desk-01/session", json={"session_id": "sess1"}, headers=auth)
        r1 = c.post("/v1/turns", content=w01, headers=dev_hdr).json()
        assert (r1["status"], r1["speaker_id"], r1["src_lang"], r1["lid_method"]) == (
            "ok", "spk_teacher", "en", "speaker")

        w02 = (d_dir / "02.wav").read_bytes()
        r2 = c.post("/v1/turns", content=w02, headers=dev_hdr).json()
        assert (r2["status"], r2["speaker_id"], r2["src_lang"], r2["lid_method"]) == (
            "ok", "spk_student", "vi", "speaker")
        assert r2["translation"].startswith("[GH]")  # both glossary and history active

        # generate meeting summary & minutes via API (falls back deterministically when mock LLM returns non-JSON)
        rm = c.post("/v1/sessions/sess1/minutes", json={"locale": "vi"}, headers=auth)
        assert rm.status_code == 200
        body = rm.json()
        assert body["session_id"] == "sess1"
        assert "Đồ án" in body["summary"]
        assert "# BIÊN BẢN CUỘC HỌP" in body["minutes_md"]
        assert repo.sessions["sess1"].minutes_md == body["minutes_md"]
        assert c.post("/v1/sessions/missing/minutes", json={"locale": "vi"}, headers=auth).status_code == 404


class _JsonMinutesLlm:
    name = "mock-minutes-llm"

    async def chat(self, messages, max_tokens=512):
        return LlmResult(
            text='```json\n{"summary": "Tóm tắt AI ngắn gọn.", "minutes_md": "# BIÊN BẢN CUỘC HỌP\\n## 1. Thông tin chung\\n- OK"}\n```',
            model=self.name,
        )


async def test_generate_meeting_minutes_llm_and_fallback():
    sess = Session(id="s1", owner="u1", title="Họp RF")
    sp = Speaker(id="sp1", name="TS. An", lang="vi", role="teacher")
    t1 = Turn(id="t1", session_id="s1", idx=1, status="ok", speaker_id="sp1",
              src_lang="vi", tgt_lang="en", asr_text="Cần đo lại S11 tuần sau.",
              translation="Need to re-measure S11 next week.",
              glossary_hits=[["suy hao phản xạ", "return loss"]])

    res = await generate_meeting_minutes(LlmRouter([_JsonMinutesLlm()]), sess, [t1], [sp], locale="vi")
    assert res.model == "mock-minutes-llm"
    assert res.summary == "Tóm tắt AI ngắn gọn."
    assert "# BIÊN BẢN CUỘC HỌP" in res.minutes_md

    fb = await generate_meeting_minutes(LlmRouter([_FailLlm()], attempts=1), sess, [t1], [sp], locale="en")
    assert fb.model is None
    assert "Họp RF" in fb.summary
    assert "# MEETING MINUTES" in fb.minutes_md
    assert parse_minutes_response("not-json") is None


# ------------------------------------------------------------------ metrics
def test_evaluation_metrics():
    wer, cer = wer_cer(["bộ lọc thông thấp bậc hai"], ["bộ lọc thông thấp bậc bốn"])
    assert 0.1 < wer < 0.35 and cer > 0.0

    bleu, chrf = bleu_chrf(["I used a low-pass filter."], ["I used a low-pass filter."])
    assert bleu > 99.0 and chrf > 99.0

    terms = [GlossaryTerm(vi="bộ lọc thông thấp", en="low-pass filter", aliases_en=["LPF"])]
    turns = [
        {"dialogue_id": "d1", "src_lang": "vi", "translation": "We use a low-pass filter.",
         "terms": [["bộ lọc thông thấp", "low-pass filter"]]},
        {"dialogue_id": "d1", "src_lang": "vi", "translation": "The low-pass filter works.",
         "terms": [["bộ lọc thông thấp", "low-pass filter"]]},
    ]
    st = evaluate_terms(turns, terms)
    assert st.accuracy == 1.0 and st.consistency == 1.0

    eer, _ = compute_eer([0.8, 0.9, 0.85], [0.1, 0.2, 0.15])
    assert eer == 0.0


def test_cors_allows_vercel_and_localhost_origins():
    from vtrans.main import turn_view

    s = Settings()
    repo = MemoryRepo()
    vad = Vad(s.models_dir / s.vad_model)
    pipe = Pipeline(
        s,
        repo,
        vad,
        SttRouter([_OkStt()]),
        Translator(LlmRouter([_OkLlm()]), GlossaryIndex([])),
        None,
    )
    app = create_app(Services(s, repo, pipe, lambda _: None))
    with TestClient(app) as c:
        for origin in ("https://vetrans.vercel.app", "http://127.0.0.1:8765"):
            pre = c.options(
                "/v1/sessions/s1/turns",
                headers={
                    "Origin": origin,
                    "Access-Control-Request-Method": "POST",
                    "Access-Control-Request-Headers": "Authorization,Content-Type",
                    "Access-Control-Request-Private-Network": "true",
                },
            )
            assert pre.status_code == 200
            assert pre.headers.get("access-control-allow-origin") == origin
            assert pre.headers.get("access-control-allow-private-network") == "true"

            r = c.get("/healthz", headers={"Origin": origin})
            assert r.status_code == 200
            assert r.headers.get("access-control-allow-origin") == origin

        blocked_pre = c.options(
            "/v1/sessions/s1/turns",
            headers={
                "Origin": "https://evil.example",
                "Access-Control-Request-Method": "POST",
                "Access-Control-Request-Private-Network": "true",
            },
        )
        assert blocked_pre.headers.get("access-control-allow-origin") is None
        assert blocked_pre.headers.get("access-control-allow-private-network") is None

        blocked = c.get("/healthz", headers={"Origin": "https://evil.example"})
        assert blocked.status_code == 200
        assert blocked.headers.get("access-control-allow-origin") is None

    view = turn_view(
        Turn(
            id="t1",
            session_id="s1",
            idx=1,
            status="ok",
            speaker_id="sp1",
            speaker_name="TS. Hoàng",
            speaker_role="teacher",
            audio_path="s1/t1.wav",
            glossary_hits=[["bộ lọc thông thấp", "low-pass filter"]],
        )
    )
    assert view["speaker"] == "TS. Hoàng"
    assert view["speaker_name"] == "TS. Hoàng"
    assert view["role"] == "teacher"
    assert view["speaker_role"] == "teacher"
    assert view["audio_path"] == "s1/t1.wav"
    assert view["glossary_hits"] == [["bộ lọc thông thấp", "low-pass filter"]]


def test_device_create_session_endpoint():
    s = Settings()
    repo = MemoryRepo()
    repo.add_device("desk-01", "tok-owned", owner="u1")
    repo.add_device("desk-orphan", "tok-orphan", owner=None)

    vad = Vad(s.models_dir / s.vad_model)
    emb = SherpaEmbedder(s.models_dir / s.spk_model)
    pipe = Pipeline(
        s,
        repo,
        vad,
        SttRouter([_OkStt()]),
        Translator(LlmRouter([_OkLlm()]), GlossaryIndex([])),
        emb,
    )
    app = create_app(Services(s, repo, pipe, lambda _: None))
    w01 = (ROOT / "data" / "dialogues" / "demo_01" / "01.wav").read_bytes()

    with TestClient(app) as c:
        assert c.post("/v1/device/sessions", json={"title": "Test"}).status_code == 401
        assert c.post(
            "/v1/device/sessions",
            json={"title": "Test"},
            headers={"X-Device-Token": "wrong"},
        ).status_code == 401
        assert c.post(
            "/v1/device/sessions",
            json={"title": "Test"},
            headers={"X-Device-Token": "tok-orphan"},
        ).status_code == 409

        r = c.post(
            "/v1/device/sessions",
            json={"title": "  Họp hội đồng  "},
            headers={"X-Device-Token": "tok-owned"},
        )
        assert r.status_code == 201
        data = r.json()
        assert data["session_id"] == data["id"]
        assert data["device_id"] == "desk-01"
        assert data["title"] == "Họp hội đồng"
        assert repo.devices["desk-01"].active_session_id == data["session_id"]
        assert repo.sessions[data["session_id"]].owner == "u1"

        rt = c.post("/v1/turns", content=w01, headers={"X-Device-Token": "tok-owned"})
        assert rt.status_code == 200
        assert rt.json()["session_id"] == data["session_id"]

        repo.add_session(Session(id="other", owner="u2", title="Cuộc họp 99"))
        headers = {"X-Device-Token": "tok-owned"}
        for i in range(1, 4):
            response = c.post("/v1/device/sessions", json={"title": "Cuoc hop VTrans"}, headers=headers)
            assert response.status_code == 201
            assert response.json()["title"] == f"Cuộc họp {i}"
            assert repo.devices["desk-01"].active_session_id == response.json()["id"]
        repo.add_session(Session(id="gap", owner="u1", title="Cuộc họp 12"))
        repo.add_session(Session(id="named", owner="u1", title="Cuộc họp 70 nhóm A"))
        assert c.post("/v1/device/sessions", headers=headers).json()["title"] == "Cuộc họp 13"
        assert repo.sessions[data["id"]].title == "Họp hội đồng"
