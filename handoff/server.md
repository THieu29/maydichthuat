# Trạng thái Mảng Server — FastAPI & Supabase (`python/`)

- **Updated:** 2026-12-26 22:50 (+07)
- **Agent:** Antigravity
- **Commit:** `dd5430f` + local changes chưa commit
- **State:** READY

## Completed Since Last Sync
- **Migration Supabase `add_turn_speaker_snapshot` đã áp dụng lên remote `rahgtyduxampufklgbbf`** ([20261226000000_add_turn_speaker_snapshot.sql](file:///D:/hieu/python/supabase/migrations/20261226000000_add_turn_speaker_snapshot.sql)):
  - Thêm cột `speaker_name`, `speaker_role` trên `public.turns` + backfill từ `public.speakers`.
  - Tạo 2 trigger `SECURITY DEFINER SET search_path = ''`: `turns_fill_speaker_snapshot_trg` (`BEFORE INSERT OR UPDATE OF speaker_id`) và `speakers_preserve_turn_snapshot_trg` (`BEFORE DELETE` trên `public.speakers`).
  - `revoke execute` khỏi `public, anon`; `grant select/insert (speaker_name, speaker_role)` cho `authenticated`.
- **Cập nhật FastAPI (`python/src/vtrans/`):**
  - `models.py`: thêm `speaker_name`, `speaker_role` vào `Turn.DB_FIELDS`.
  - `repo/supabase_repo.py`: thêm `speaker_name,speaker_role` vào `_TURN_COLS`; `_turn()` fallback về snapshot khi `speakers` join là `None`.
  - `main.py`: mở rộng `turn_view()` trả thêm `device_id`, `speaker_name`, `speaker_role`, `spk_margin`, `audio_path`, `duration_s`, `mode`, `stt_model`, `llm_model`, `glossary_hits`, `t_vad_ms`, `t_spk_ms`, `t_stt_ms`, `t_mt_ms` (giữ nguyên toàn bộ khóa cũ cho ESP32-S3); bật `allow_private_network=True` trên `CORSMiddleware` kèm guard xóa `access-control-allow-private-network` khi origin bị chặn.
  - Tests: thêm test snapshot (`test_supabase_mapping.py`) và test PNA + `turn_view` (`test_vtrans.py`). Kiểm chứng: `uv run ruff check src/vtrans/main.py src/vtrans/models.py` → `All checks passed!`; `uv run pytest -v` → **`20 passed in 7.07s`**.
- **FastAPI LIVE đang chạy** trên `http://0.0.0.0:8000` (daemon, PID `13932`, `.env` đầy đủ khóa):
  - `GET /healthz` (`Origin: https://vetrans.vercel.app`) → `200`, `ACAO=https://vetrans.vercel.app`, `vad=silero`, `speaker_model=3dspeaker_speech_eres2net_base_sv_zh-cn_3dspeaker_16k`.
  - `OPTIONS /v1/sessions/test/turns` (`PNA=true`) → `vetrans.vercel.app`: `200`, `PNA=true`; `evil.example`: `400`, rỗng cả `ACAO` và `PNA`.
- **Supabase remote (`rahgtyduxampufklgbbf`):** `desk-01` (`VTrans Go 3`) đã gắn `owner` + `active_session_id=d1f3dae6-bbb0-4f82-bd98-602d8b83aed9` (`Test ket noi VTrans Go 3`).
- Đã bổ sung `POST /v1/device/sessions` khớp `phan cung/vtrans_esp32s3/vtrans_client.h`.

## Next Steps
1. **Test luồng audio thật end-to-end:** gửi 1 lượt audio WAV qua `POST /v1/sessions/d1f3dae6-bbb0-4f82-bd98-602d8b83aed9/turns` (từ App) hoặc `POST /v1/turns` (từ ESP32-S3) để xác nhận model Groq/Gemini thực tế trong `.env` và Realtime về App.
2. **Dọn 8 cảnh báo `ruff` E501 có sẵn** (ngoài phạm vi patch hiện tại) ở `minutes.py`, `supabase_repo.py`, `test_supabase_mapping.py`, `test_vtrans.py` nếu cần CI lint sạch 100%.
3. **Commit & push** thay đổi local `python/`, `app/`, `phan cung/`, `handoff/` khi người dùng sẵn sàng deploy bản `app/` mới lên Vercel.

## Blocker / Takeover Request
- Phía phần cứng vẫn chờ chọn cổng Serial (`COM10` hay nạp lại `COM9` với `CDCOnBoot=default`) và chuyển Wi-Fi sang 2.4 GHz (PC đang ở `CaPheOngBau` kênh 48 = 5 GHz).

## Cross-Stream Impact
- Contract `POST /v1/device/sessions`, snapshot `speaker_name`/`speaker_role`, và PNA cho `https://vetrans.vercel.app` → `http://127.0.0.1:8000` đã **khớp 100%** ở backend & database.
