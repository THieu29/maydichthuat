# Trạng thái Mảng Server — FastAPI & Supabase (`python/`)

- **Updated:** 2027-01-02 22:47 (+07)
- **Agent:** ChatGPT/Codex
- **Commit:** `9e50d0b` (base) + bổ sung hướng dẫn theo mảng trong commit này
- **State:** READY

## Completed Since Last Sync
- Đã dẫn chiếu Rule 6 trong `AGENTS.md` và `GEMINI.md` của `python/` và `phan cung/`. Kiểm tra đủ 8 tệp hướng dẫn của dự án và ba mảng, mỗi tệp có một mục tổng kết khi còn 5%.

## Next Steps
- Khi nhận tín hiệu còn 5% hoặc ít hơn, cập nhật tổng kết theo ngày UTC+7 và gửi cho người dùng trước khi làm việc mới.

## Blocker / Takeover Request
- Không có. Nếu không xem được hạn mức, áp dụng Rule 6 khi có cảnh báo hoặc thông báo từ người dùng.

## Cross-Stream Impact
- Codex và Antigravity cùng áp dụng cho cả ba mảng. Chỉ thay đổi tài liệu.

## Lịch sử bàn giao trước (2026-12-28)

- **Updated:** 2026-12-28 01:19 (+07)
- **Agent:** Antigravity
- **Commit:** `a588419` (base) + bỏ giới hạn upload audio & endpoint dịch tệp tự do trong commit này
- **State:** READY

## Completed Since Last Sync
- `python/src/vtrans/audio/import_file.py`: bỏ giới hạn `MAX_BYTES` (64 MiB) và `MAX_SECONDS` (30 phút); mở rộng hỗ trợ `wav`, `mp3`, `m4a`, `mp4`, `mov`, `ogg`, `opus`, `flac`, `webm`, `aac` (kèm tự nhận dạng định dạng PyAV, fallback `wav.decode` khi thiếu `av`); sửa lỗi PyAV trả 0 luồng cho `SpooledTemporaryFile` bằng backing IO `getattr(source, "_file", source)` và không nuốt `AudioError`.
- `python/src/vtrans/main.py`: stream upload không giới hạn qua `SpooledTemporaryFile`; bỏ `require_local` trên `POST /v1/sessions/{session_id}/audio-files` (giữ `require_local` cho `/voice`); thêm `POST /v1/audio-files/translate` (optional auth, `MemoryRepo` tạm thời, không lưu storage) trả về `{segments, summary, minutes_md, summarized_at, model}`.
- Kiểm chứng: `ruff check` sạch ở các file sửa, `pytest -q` → `28 passed in 11.56s`. Đã khởi động lại `VTrans-Uvicorn` (`healthz ok: true`, OpenAPI đã có `/v1/audio-files/translate`).

### Mốc trước
- MEET gửi tên mặc định từ vtrans_client.h. FastAPI local đặt Cuộc họp 1, 2, 3… theo chủ thiết bị. Giữ tên tùy chỉnh và các phiên cũ. Không cần nạp firmware.
- pytest 28/28, Flutter analyze sạch và test 119/119. VTrans-Uvicorn đã nạp bản mới, healthz 200. Ruff còn 6 cảnh báo E501 có từ trước.

### Mốc trước
- FastAPI cục bộ giải mã với PyAV, dùng VAD và embedding nhóm người nói, xử lý từng lượt tối đa 45 giây. VieNeu v3 Turbo tạo WAV từ bản dịch thuộc phiên đã xác thực, không đăng ký mẫu lâu dài.
- Đã cài uv sync --locked --extra media --extra voice. Giữ cả hai extra khi sync local. VTrans-Uvicorn đã nạp lại, healthz 200, OpenAPI có cả hai route.
- pytest đạt 27/27 (MP3, M4A, WAV, hai giọng demo A–B–A, quyền truy cập), ruff sạch ở các file sửa. Đã tạo thử WAV tiếng Anh bằng mẫu tổng hợp cục bộ.

### Mốc trước
- Vercel Production `vtrans-api` tại https://vtrans-api.vercel.app, deployment `dpl_9C93iNvrAfRzd98JaNQmXL8RXxx7` READY. Đã triển khai từ tệp backend qua Vercel API, chưa liên kết tự deploy từ Git. Thư mục gốc cho lần deploy tiếp theo là `python/`. Dùng riêng project backend, giữ nguyên project Flutter.
- `python/app.py`, `vercel.json`, `.vercelignore`: ASGI, tải hai model khi build, chờ ghi nền trước khi trả lượt. `src/vtrans/repo/supabase_repo.py` chuyển sang `create_async_client`, cố định Supabase Python 2.34.1 sau lỗi import trên cloud.
- Bản mô phỏng dùng WAV tổng hợp: im lặng → no_speech, tín hiệu → ok, embedding 512 chiều. Production đã loại bỏ `/smoke` (404).
- Kiểm thử cloud với thiết bị tạm: tạo và gắn phiên 201, WAV im lặng → 200 no_speech, giọng máy EN → VI 200 ok (8,07 giây, Groq Whisper large v3 và Qwen 3.8 27B). Đã đối chiếu Postgres và WAV Storage, dọn dữ liệu thử. Xác thực thiết bị sai → 401. CORS preflight của Flutter production → 200, origin ngoài danh sách → 400.
- Một lần /healthz timeout 50 giây lúc chuyển deployment. Bốn lần đo lại đều HTTP 200 (0,30–2,25 giây). Local /healthz vẫn 200.
- `uv lock --check`, `uv run --locked ruff check app.py tests/test_vercel.py` đạt. `uv run --locked pytest -q tests/test_vercel.py tests/test_vtrans.py tests/test_supabase_mapping.py` → 22 passed.

## Previous Sync (Windows, 2026-12-27)
- Windows local: đã bật Task Scheduler `VTrans-Uvicorn` với quyền người dùng khi đăng nhập, lặp mỗi phút nếu đã dừng, `IgnoreNew`, không giới hạn thời gian chạy, cho phép chạy bằng pin. Cần máy thức và phiên đăng nhập còn hoạt động.
- Thư mục `D:\hieu\python`, lệnh `.venv\Scripts\pythonw.exe -m uvicorn vtrans.main:app_factory --factory --host 0.0.0.0 --port 8000 --no-use-colors --no-access-log`. Tác vụ chỉ cài trên máy này.
- Thử `Stop-ScheduledTask VTrans-Uvicorn` lúc 22:37:13 → Windows tự chạy lại lúc 22:37:37 (PID 16904 → 20372). `GET http://127.0.0.1:8000/healthz` → 200, Silero + 3D-Speaker, CORS đúng origin Vercel.
- `uv run --frozen --offline pytest -q tests/test_vtrans.py tests/test_supabase_mapping.py` → 20 passed.

## Previous Sync (2026-12-26)
- **Migration Supabase `add_turn_speaker_snapshot` đã áp dụng lên remote `rahgtyduxampufklgbbf`** ([20261226000000_add_turn_speaker_snapshot.sql](file:///D:/hieu/python/supabase/migrations/20261226000000_add_turn_speaker_snapshot.sql)):
  - Thêm cột `speaker_name`, `speaker_role` trên `public.turns` + backfill từ `public.speakers`.
  - Tạo 2 trigger `SECURITY DEFINER SET search_path = ''`: `turns_fill_speaker_snapshot_trg` (`BEFORE INSERT OR UPDATE OF speaker_id`) và `speakers_preserve_turn_snapshot_trg` (`BEFORE DELETE` trên `public.speakers`).
  - `revoke execute` khỏi `public, anon`; `grant select/insert (speaker_name, speaker_role)` cho `authenticated`.
- **Cập nhật FastAPI (`python/src/vtrans/`):**
  - `models.py`: thêm `speaker_name`, `speaker_role` vào `Turn.DB_FIELDS`.
  - `repo/supabase_repo.py`: thêm `speaker_name,speaker_role` vào `_TURN_COLS`; `_turn()` fallback về snapshot khi `speakers` join là `None`.
  - `main.py`: mở rộng `turn_view()` trả thêm `device_id`, `speaker_name`, `speaker_role`, `spk_margin`, `audio_path`, `duration_s`, `mode`, `stt_model`, `llm_model`, `glossary_hits`, `t_vad_ms`, `t_spk_ms`, `t_stt_ms`, `t_mt_ms` (giữ nguyên toàn bộ khóa cũ cho ESP32-S3); bật `allow_private_network=True` trên `CORSMiddleware` kèm guard xóa `access-control-allow-private-network` khi origin bị chặn.
  - Tests: thêm test snapshot (`test_supabase_mapping.py`) và test PNA + `turn_view` (`test_vtrans.py`). Kiểm chứng: `uv run ruff check src/vtrans/main.py src/vtrans/models.py` → `All checks passed!`; `uv run pytest -v` → **`20 passed in 7.07s`**.
- **FastAPI** trên `http://0.0.0.0:8000` (lần kiểm tra trước):
  - `GET /healthz` (`Origin: https://vetrans.vercel.app`) → `200`, `ACAO=https://vetrans.vercel.app`, `vad=silero`, `speaker_model=3dspeaker_speech_eres2net_base_sv_zh-cn_3dspeaker_16k`.
  - `OPTIONS /v1/sessions/test/turns` (`PNA=true`) → `vetrans.vercel.app`: `200`, `PNA=true`; `evil.example`: `400`, rỗng cả `ACAO` và `PNA`.
- **Supabase remote (`rahgtyduxampufklgbbf`):** `desk-01` (`VTrans Go 3`) đã gắn `owner` + `active_session_id=d1f3dae6-bbb0-4f82-bd98-602d8b83aed9` (`Test ket noi VTrans Go 3`).
- Đã bổ sung `POST /v1/device/sessions` khớp `phan cung/vtrans_esp32s3/vtrans_client.h`.

## Next Steps
- Trên ESP32 kết nối FastAPI local, nhấn MEET hai lần cách nhau sau mỗi lần báo thành công, đối chiếu tên và phiên đang hoạt động. Nếu thiết bị dùng vtrans-api.vercel.app, cần triển khai riêng backend cloud.
- Kiểm thử trình duyệt thật đăng nhập, FastAPI http://127.0.0.1:8000, nhập tệp nhiều người và nghe bản dịch với mẫu được phép. Không dùng giọng người khác nếu chưa được phép.
1. Thử trên Flutter bằng URL cloud, kiểm tra JWT, micro và Realtime. Đo thêm độ trễ sau thời gian không có yêu cầu. Trước khi thử ESP32 qua Internet, bật kiểm tra chứng chỉ máy chủ thay cho setInsecure trong vtrans_client.h.
2. **Dọn 8 cảnh báo `ruff` E501 có sẵn** (ngoài phạm vi patch hiện tại) ở `minutes.py`, `supabase_repo.py`, `test_supabase_mapping.py`, `test_vtrans.py` nếu cần CI lint sạch 100%.
3. Sau lần đăng nhập Windows tiếp theo, kiểm tra `Get-ScheduledTask VTrans-Uvicorn` và `Invoke-RestMethod http://127.0.0.1:8000/healthz`. Khi bảo trì, dùng `Disable-ScheduledTask VTrans-Uvicorn` rồi `Stop-ScheduledTask VTrans-Uvicorn`. Bật lại bằng `Enable-ScheduledTask VTrans-Uvicorn` rồi `Start-ScheduledTask VTrans-Uvicorn`.

## Blocker / Takeover Request
- Không có blocker cho backend cloud hoặc Uvicorn local.
- Phía phần cứng vẫn chờ chọn cổng Serial (`COM10` hay nạp lại `COM9` với `CDCOnBoot=default`) và chuyển Wi-Fi sang 2.4 GHz (PC đang ở `CaPheOngBau` kênh 48 = 5 GHz).

## Cross-Stream Impact
- Thay đổi tên mặc định trả về cho nút MEET, không đổi payload, GPIO hoặc schema. Số cao nhất có thể dùng lại sau xóa. Khóa tạo phiên trong một tiến trình FastAPI.
- Đã cập nhật SHARED.md cho audio-files và voice trên cùng máy. Không đổi schema hoặc GPIO.
- Flutter có thể chọn https://vtrans-api.vercel.app trong Cài đặt → Kết nối. Chưa đổi cấu hình mặc định Flutter hoặc ESP32. Giữ nguyên API, schema, GPIO và cổng 8000 local.
- Contract `POST /v1/device/sessions`, snapshot `speaker_name`/`speaker_role`, và PNA cho `https://vetrans.vercel.app` → `http://127.0.0.1:8000` đã **khớp 100%** ở backend & database.
