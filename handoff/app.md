# Trạng thái Mảng App — Flutter Vi - En Translate (`app/`)

- **Updated:** 2026-12-26 23:00 (+07)
- **Agent:** Antigravity
- **Commit:** synced 3 streams (`app/`, `python/`, `phan cung/`, `handoff/`)
- **State:** READY

## Completed Since Last Sync
- **Thêm nút Thu mẫu giọng trực tiếp từ micro (`POST /v1/speakers/{id}/enroll`):**
  - `app/lib/app.dart`: truyền `recorder: widget.recorder` vào `DevicesSpeakersScreen`.
  - `app/lib/ui/features/sessions_devices/sessions_devices_screen.dart`: chuyển `DevicesSpeakersPanel` sang `StatefulWidget`, thêm nút **`Thu mẫu giọng`** (`Key('enroll-mic-<speakerId>')`, tối đa `15s`, dừng & gọi `model.enrollSpeakerAudio`).
  - `app/lib/l10n/app_vi.arb`, `app_en.arb`, `app_localizations*.dart`: thêm `recordVoiceSample`, `stopVoiceSample`, `voiceSampleSaved`.
  - `app/test/widget_test.dart`: thêm test `devices tab records mic voice sample directly to enroll speaker`.
  - Kiểm chứng: `Color(0x|\bIcons\.` ngoài `app_tokens.dart` = `0`; `flutter analyze --no-pub` → **`No issues found! (10.2s)`**; `flutter test --no-pub -r expanded` → **`115/115 passed`**; backend `pytest -q` → **`20/20 passed`**; FastAPI `GET http://127.0.0.1:8000/healthz` → **`ok: true`**.
- **Thêm tính năng Cấu hình Wi-Fi cho thiết bị (`VTrans-Go3-Setup` / `http://192.168.4.1`):**
  - `app/lib/data/services/device_wifi_portal_client.dart`: `DevicePortalInfo`, `WifiScanNetwork`, `WifiConnectResult`, `DeviceWifiPortalClient`.
  - `app/lib/ui/features/sessions_devices/device_wifi_setup_dialog.dart`: `DeviceWifiSetupDialog` tuân thủ `MASTER.md` (`MorphIcon`, không emoji, không hex thô, touch target `>= 48dp`, `Semantics(liveRegion: true)`), kèm cảnh báo Mixed Content khi chạy Web HTTPS.
  - `app/lib/ui/features/sessions_devices/sessions_devices_screen.dart`: thêm nút **`Cấu hình Wi-Fi thiết bị`** (`Key('setup-device-wifi')`).
  - `app/lib/l10n/app_vi.arb` & `app_en.arb` (+ `flutter gen-l10n`), thêm test `app/test/device_wifi_setup_test.dart`.
  - `flutter analyze` → **`No issues found!`**.
- **Đồng bộ contract snapshot người nói (`speaker_name`/`speaker_role`) với backend & Supabase (local, chưa commit/deploy Vercel):**
  - `app/lib/data/services/supabase_gateway.dart`: bổ sung `speaker_name,speaker_role` vào `turnColumns`.
  - `app/lib/data/services/vtrans_api_client.dart`: map `speaker_name`/`speaker_role` (fallback `speaker`/`role`) trong `uploadSessionTurn()`.
  - `app/test/unit/live_services_test.dart`: bổ sung assertion `turn.speakerName`, `turn.speakerRole`.
  - Kiểm chứng: `flutter analyze --no-pub` → **`No issues found!`** (`3.6s`); `flutter test --no-pub test/unit/live_services_test.dart` → **`12/12 passed`**.
- Deploy production Vercel `https://vetrans.vercel.app` (alias `https://maydichthuat-app.vercel.app`) trạng thái `READY` (bản `2451e9a`, **chưa gồm** thay đổi local `speaker_name`/`speaker_role`).
- FastAPI LIVE trên `http://127.0.0.1:8000` đã bật PNA (`Access-Control-Allow-Private-Network: true`) cho `https://vetrans.vercel.app`.

## Next Steps
1. **Xác minh thực tế OAuth GitHub** tại `https://vetrans.vercel.app/#/signin` (kiểm tra Supabase → Auth → URL Configuration: `Site URL = https://vetrans.vercel.app` và Redirect URLs `https://vetrans.vercel.app`, `https://vetrans.vercel.app/**`, `https://maydichthuat-app.vercel.app/**`).
2. **Bật Google OAuth** trên Supabase (nếu cần dùng nút Google) bằng Google Cloud OAuth Client ID/Secret.
3. **Đồng bộ tính năng ghi âm / đăng ký giọng nói (speaker enrollment)** trên App với FastAPI (`POST /v1/speakers/{id}/enroll` hoặc `POST /v1/devices/{id}/enroll`) và test nhận diện giọng mình vs người khác.
4. **Commit & push bản `app/` local** để Vercel tự build lại `https://vetrans.vercel.app` có chọn cột `speaker_name`/`speaker_role` mới từ Supabase.
5. **Kiểm thử end-to-end Live** Flutter Web/Android/Windows ↔ FastAPI (`http://127.0.0.1:8000`) ↔ Supabase Realtime ↔ ESP32-S3 (`desk-01`, phiên `d1f3dae6-bbb0-4f82-bd98-602d8b83aed9`).

## Blocker / Takeover Request
- None. (Bản web `https://vetrans.vercel.app` hiện chạy build `2451e9a` nên chưa đọc 2 cột mới `speaker_name`/`speaker_role` cho tới khi push.)

## Cross-Stream Impact
- Supabase migration `add_turn_speaker_snapshot` và FastAPI PNA/CORS đã sẵn sàng; chỉ còn push `app/` để đồng bộ production Vercel.
