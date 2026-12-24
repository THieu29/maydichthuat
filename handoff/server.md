# Trạng thái Mảng Server — FastAPI & Supabase (`python/`)

- **Updated:** 2026-12-24 21:35 (+07)
- **Agent:** Antigravity
- **Commit:** `0ea53ed` (commit gần nhất chạm `python/`: `d3babf9`)
- **State:** READY

## Completed Since Last Sync
- CORS FastAPI đã bật (`d3babf9`) tại `python/src/vtrans/config.py`, `python/src/vtrans/main.py`, `python/.env.example`, kèm test tại `python/tests/test_vtrans.py`.
- Endpoint hiện có tại `python/src/vtrans/main.py`: `GET /healthz`, `POST /v1/turns`, `POST /v1/devices/{device_id}/session`, `POST /v1/devices/{device_id}/enroll`, `POST /v1/speakers/{speaker_id}/enroll`, `POST /v1/sessions/{session_id}/turns`, `POST /v1/sessions/{session_id}/minutes`.
- Migrations hiện có (`python/supabase/migrations/`): `20261115000000_init.sql`, `20261118214613_add_session_minutes.sql`.
- Giao thức bàn giao 2 agent đã thiết lập (`handoff/PROTOCOL.md`, `handoff/SHARED.md`).

## Next Steps
1. **Bổ sung `POST /v1/device/sessions`** trong `python/src/vtrans/main.py`: xác thực `X-Device-Token`, body `{"title": "..."}`, tạo session thuộc `device.owner`, tự gắn `active_session_id` cho thiết bị, trả `{"session_id": ..., "id": ...}` để khớp `phan cung/vtrans_esp32s3/vtrans_client.h`; thêm test vào `python/tests/test_vtrans.py`.
2. **Migration Supabase snapshot người nói cho bảng `turns`**: thêm cột `speaker_name`, `speaker_role` (+ trigger/backfill PostgreSQL) để xóa speaker (`ON DELETE SET NULL`) không làm mất tên/vai trò lượt cũ sau F5 ở chế độ Live; cập nhật `src/vtrans/models.py` / `src/vtrans/repo/`.
3. **Kiểm thử & đối chiếu Supabase remote**: chạy `uv run pytest`, kiểm tra migration trên `https://rahgtyduxampufklgbbf.supabase.co`, và kiểm chứng end-to-end với Flutter Web + ESP32-S3.

## Blocker / Takeover Request
- None. (Nếu ChatGPT/Codex không chạy được `uv run pytest` cục bộ hoặc Supabase MCP thì đặt `BLOCKED_NEED_OTHER_AGENT` để Antigravity chạy kiểm chứng.)

## Cross-Stream Impact
- Hạng mục 1 gỡ lỗi nút `MEET` ở `hardware` (`vtrans_client.h`).
- Hạng mục 2 hoàn tất giữ tên người nói khi F5 ở `app` (Live mode).
