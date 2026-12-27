"""FastAPI application."""

from __future__ import annotations

import asyncio
import io
import logging
from contextlib import asynccontextmanager
from typing import Literal

from fastapi import (
    Depends,
    FastAPI,
    File,
    Form,
    Header,
    HTTPException,
    Request,
    Response,
    UploadFile,
    status,
)
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

from .audio import import_file, voice, wav
from .audio.wav import AudioError
from .auth import current_user
from .config import get_settings
from .minutes import generate_meeting_minutes
from .models import Turn
from .pipeline import TurnRejected
from .services import Services, build_services

log = logging.getLogger("vtrans")
MAX_UPLOAD = 2_621_440  # 2.5 MB (~80 s PCM16 @16 kHz)


def turn_view(t: Turn) -> dict:
    return {
        "type": "turn", "turn_id": t.id, "session_id": t.session_id, "idx": t.idx,
        "status": t.status, "device_id": t.device_id, "speaker_id": t.speaker_id,
        "speaker": t.speaker_name, "speaker_name": t.speaker_name,
        "role": t.speaker_role, "speaker_role": t.speaker_role,
        "src_lang": t.src_lang, "tgt_lang": t.tgt_lang, "lid_method": t.lid_method,
        "spk_score": t.spk_score, "spk_margin": t.spk_margin, "audio_path": t.audio_path,
        "duration_s": t.duration_s, "asr_text": t.asr_text, "translation": t.translation,
        "mode": t.mode, "stt_model": t.stt_model, "llm_model": t.llm_model,
        "glossary_hits": t.glossary_hits, "t_vad_ms": t.t_vad_ms, "t_spk_ms": t.t_spk_ms,
        "t_stt_ms": t.t_stt_ms, "t_mt_ms": t.t_mt_ms, "t_total_ms": t.t_total_ms,
        "error": t.error,
    }


class SessionBody(BaseModel):
    session_id: str | None


class DeviceSessionCreateBody(BaseModel):
    title: str = ""


class EnrollBody(BaseModel):
    speaker_id: str | None


class MinutesBody(BaseModel):
    locale: Literal["vi", "en"] = "vi"


def create_app(services: Services | None = None) -> FastAPI:
    @asynccontextmanager
    async def lifespan(app: FastAPI):
        if services is None:
            app.state.services = await build_services(get_settings())
        else:
            app.state.services = services
        yield
        await app.state.services.pipeline.drain()

    app = FastAPI(title="vtrans", version="0.1.0", lifespan=lifespan)
    cors_cfg = services.settings if services is not None else get_settings()
    allow_origins = [o.strip() for o in cors_cfg.cors_origins.split(",") if o.strip()]
    allow_origin_regex = cors_cfg.cors_origin_regex.strip() or None
    app.add_middleware(
        CORSMiddleware,
        allow_origins=allow_origins,
        allow_origin_regex=allow_origin_regex,
        allow_methods=["GET", "POST", "PATCH", "DELETE", "OPTIONS"],
        allow_headers=["Authorization", "Content-Type", "Accept", "X-Device-Token"],
        allow_private_network=True,
    )

    @app.middleware("http")
    async def _strip_pna_for_disallowed_origin(request: Request, call_next):
        response = await call_next(request)
        if (
            "access-control-allow-origin" not in response.headers
            and "access-control-allow-private-network" in response.headers
        ):
            del response.headers["access-control-allow-private-network"]
        return response

    def svc(request: Request) -> Services:
        return request.app.state.services

    async def read_limited(request: Request) -> bytes:
        body = bytearray()
        async for chunk in request.stream():
            body += chunk
            if len(body) > MAX_UPLOAD:
                raise HTTPException(status.HTTP_413_REQUEST_ENTITY_TOO_LARGE, "audio too large")
        return bytes(body)

    async def read_upload(f: UploadFile) -> bytes:
        data = await f.read(MAX_UPLOAD + 1)
        if len(data) > MAX_UPLOAD:
            raise HTTPException(status.HTTP_413_REQUEST_ENTITY_TOO_LARGE, "audio too large")
        return data

    @app.exception_handler(TurnRejected)
    async def _rejected(_, exc: TurnRejected):
        from fastapi.responses import JSONResponse
        return JSONResponse({"detail": str(exc)}, status_code=422)

    @app.exception_handler(AudioError)
    async def _bad_audio(_, exc: AudioError):
        from fastapi.responses import JSONResponse
        return JSONResponse({"detail": str(exc)}, status_code=400)

    @app.get("/healthz")
    async def healthz(request: Request):
        s = svc(request)
        p = s.pipeline
        return {"ok": True, "vad": p.vad.backend,
                "speaker_model": p.embedder.name if p.embedder else None,
                "stt": [x.name for x in p.stt.providers],
                "llm": [x.name for x in p.translator.llm.providers],
                "eval_mode": s.settings.eval_mode}

    # ------------------------------------------------------------ device API
    meeting_lock = asyncio.Lock()

    @app.post("/v1/device/sessions", status_code=status.HTTP_201_CREATED)
    async def device_create_session(
        request: Request,
        body: DeviceSessionCreateBody | None = None,
        x_device_token: str = Header(default=""),
    ):
        s = svc(request)
        if not x_device_token:
            raise HTTPException(status.HTTP_401_UNAUTHORIZED, "missing device token")
        dev = await s.repo.device_by_token(x_device_token)
        if dev is None:
            raise HTTPException(status.HTTP_401_UNAUTHORIZED, "invalid device token")
        if not dev.owner:
            raise HTTPException(status.HTTP_409_CONFLICT, "device has no owner")
        raw_title = (body.title if body is not None else "").strip()
        # The existing ESP32 firmware sends this placeholder on every MEET press.
        async with meeting_lock:
            if raw_title in ("", "Cuoc hop VTrans"):
                number = await s.repo.next_meeting_number(dev.owner)
                raw_title = f"Cuộc họp {number}"
            session = await s.repo.create_session(dev.owner, raw_title[:200])
            await s.repo.update_device(dev.id, active_session_id=session.id)
        if hasattr(s.repo, "touch_device"):
            await s.repo.touch_device(dev.id)
        return {
            "session_id": session.id,
            "id": session.id,
            "device_id": dev.id,
            "title": session.title,
        }

    @app.post("/v1/turns")
    async def device_turn(request: Request, x_device_token: str = Header(default="")):
        s = svc(request)
        if not x_device_token:
            raise HTTPException(status.HTTP_401_UNAUTHORIZED, "missing device token")
        dev = await s.repo.device_by_token(x_device_token)
        if dev is None:
            raise HTTPException(status.HTTP_401_UNAUTHORIZED, "invalid device token")
        data = await read_limited(request)
        if hasattr(s.repo, "touch_device"):
            await s.repo.touch_device(dev.id)
        if dev.enroll_speaker_id:
            res = await s.pipeline.enroll(dev.enroll_speaker_id, data)
            await s.repo.update_device(dev.id, enroll_speaker_id=None)
            return {"type": "enroll", "status": "ok", **res}
        if not dev.active_session_id:
            raise HTTPException(status.HTTP_409_CONFLICT, "device has no active session")
        session = await s.repo.get_session(dev.active_session_id)
        if session is None:
            raise HTTPException(status.HTTP_409_CONFLICT, "active session not found")
        turn = await s.pipeline.process(session, data, device_id=dev.id)
        return turn_view(turn)

    # ------------------------------------------------------------ app API
    async def own_device(s: Services, device_id: str, uid: str):
        dev = await s.repo.get_device(device_id)
        if dev is None or dev.owner != uid:
            raise HTTPException(status.HTTP_404_NOT_FOUND, "device not found")
        return dev

    async def own_session(s: Services, session_id: str, uid: str):
        sess = await s.repo.get_session(session_id)
        if sess is None or sess.owner != uid:
            raise HTTPException(status.HTTP_404_NOT_FOUND, "session not found")
        return sess

    async def own_speaker(s: Services, speaker_id: str, uid: str):
        sp = await s.repo.get_speaker(speaker_id)
        if sp is None or sp.owner != uid:
            raise HTTPException(status.HTTP_404_NOT_FOUND, "speaker not found")
        return sp

    @app.post("/v1/devices/{device_id}/session")
    async def bind_session(device_id: str, body: SessionBody, request: Request,
                           uid: str = Depends(current_user)):
        s = svc(request)
        await own_device(s, device_id, uid)
        if body.session_id:
            await own_session(s, body.session_id, uid)
        await s.repo.update_device(device_id, active_session_id=body.session_id)
        return {"device_id": device_id, "active_session_id": body.session_id}

    @app.post("/v1/devices/{device_id}/enroll")
    async def arm_enroll(device_id: str, body: EnrollBody, request: Request,
                         uid: str = Depends(current_user)):
        s = svc(request)
        await own_device(s, device_id, uid)
        if body.speaker_id:
            await own_speaker(s, body.speaker_id, uid)
        await s.repo.update_device(device_id, enroll_speaker_id=body.speaker_id)
        return {"device_id": device_id, "enroll_speaker_id": body.speaker_id}

    @app.post("/v1/speakers/{speaker_id}/enroll")
    async def enroll_upload(speaker_id: str, request: Request, file: UploadFile = File(...),
                            uid: str = Depends(current_user)):
        s = svc(request)
        await own_speaker(s, speaker_id, uid)
        return await s.pipeline.enroll(speaker_id, await read_upload(file))

    @app.post("/v1/sessions/{session_id}/turns")
    async def upload_turn(session_id: str, request: Request, file: UploadFile = File(...),
                          uid: str = Depends(current_user)):
        s = svc(request)
        session = await own_session(s, session_id, uid)
        turn = await s.pipeline.process(session, await read_upload(file))
        return turn_view(turn)

    def require_local(request: Request):
        if (request.url.hostname not in ("127.0.0.1", "::1", "localhost")
                or not request.client or request.client.host not in ("127.0.0.1", "::1")):
            raise HTTPException(403, "local backend required")

    # Bound concurrent decoding and avoid unbounded queued inference.
    import_slot = asyncio.Lock()

    @app.post("/v1/sessions/{session_id}/audio-files", dependencies=[Depends(require_local)])
    async def import_audio(session_id: str, request: Request, file: UploadFile = File(...),
                           uid: str = Depends(current_user)):
        s = svc(request)
        session = await own_session(s, session_id, uid)
        if not file.size or file.size > import_file.MAX_BYTES:
            raise HTTPException(413, "expected a file up to 64 MiB")
        kind = (file.filename or "").rsplit(".", 1)[-1].lower()
        if import_slot.locked():
            raise HTTPException(429, "another import is running")
        async with import_slot:
            source = io.BytesIO(await file.read(import_file.MAX_BYTES + 1))
            audio = await asyncio.to_thread(import_file.decode_file, source, kind)
            source.close()
            pieces = await asyncio.to_thread(import_file.diarize, audio, s.pipeline)
            results = []
            for piece in pieces:
                if await request.is_disconnected():
                    break
                data = wav.encode(audio[piece.start:piece.end])
                turn = await s.pipeline.process(session, data)
                if not turn.speaker_id and piece.speaker is not None:
                    turn.speaker_name = f"Speaker {piece.speaker + 1}"
                    await s.repo.update_turn(turn, "speaker_name")
                results.append({**turn_view(turn), "id": turn.id,
                                "start_ms": piece.start * 1000 // wav.SR,
                                "end_ms": piece.end * 1000 // wav.SR})
            return {"segments": results}

    @app.post("/v1/sessions/{session_id}/voice", dependencies=[Depends(require_local)])
    async def translated_voice(session_id: str, request: Request, turn_id: str = Form(...),
                               consent: bool = Form(False), file: UploadFile = File(...),
                               uid: str = Depends(current_user)):
        s = svc(request)
        await own_session(s, session_id, uid)
        if not consent:
            raise HTTPException(422, "permission required")
        turns = await s.repo.all_turns(session_id)
        text = next((t.translation for t in turns if t.id == turn_id and t.status == "ok"), None)
        if not text or len(text) > 3000:
            raise HTTPException(422, "translation unavailable")
        data = await read_upload(file)
        speech = await asyncio.to_thread(voice.synthesize, data, text)
        return Response(speech, media_type="audio/wav", headers={"Cache-Control": "no-store"})

    @app.post("/v1/sessions/{session_id}/minutes")
    async def generate_minutes(session_id: str, request: Request,
                               body: MinutesBody | None = None,
                               uid: str = Depends(current_user)):
        s = svc(request)
        session = await own_session(s, session_id, uid)
        locale = body.locale if body is not None else "vi"
        turns = await s.repo.all_turns(session_id)
        speakers = await s.repo.session_speakers(session_id)
        result = await generate_meeting_minutes(
            s.pipeline.translator.llm, session, turns, speakers, locale=locale
        )
        await s.repo.update_session(
            session_id,
            summary=result.summary,
            minutes_md=result.minutes_md,
            summarized_at=result.summarized_at,
        )
        return {
            "session_id": session_id,
            "summary": result.summary,
            "minutes_md": result.minutes_md,
            "summarized_at": result.summarized_at,
            "model": result.model,
        }

    return app


def app_factory() -> FastAPI:
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")
    return create_app()
