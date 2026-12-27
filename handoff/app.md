# Trạng thái Mảng App — Flutter Vi - En Translate (`app/`)

- **Updated:** 2026-12-28 00:51 (+07)
- **Agent:** ChatGPT/Codex
- **Commit:** `133055f` (base) + thu mẫu và liên kết hồ sơ trong commit này
- **State:** READY

## Completed Since Last Sync
- `voice_sample_dialog.dart` hiển thị đoạn đọc VI/EN theo ngôn ngữ hồ sơ, auto theo giao diện. Đọc trước khi bật mic, hủy, dừng hoặc tự lưu sau 15 giây.
- Tab Thiết bị và Người nói có lựa chọn Đây là tôi. Lưu ID hồ sơ vào user_metadata.vtrans_speaker_id của tài khoản Supabase hiện tại. Khi đăng nhập/khôi phục phiên, App đọc lựa chọn cho căn bên phải, nhãn Tôi, trích dẫn và gắn người nói khi gửi từ App. Không mặc định mọi sinh viên là chủ tài khoản trong chế độ Live.
- Flutter analyze sạch, flutter test 122/122 đạt gồm chuyển hồ sơ, đổi tài khoản giả lập và hủy thu. Flutter build web thành công.

### Mốc trước
- Tab Dịch tệp dùng FastAPI cục bộ để dịch WAV/MP3/M4A, hiển thị đoạn theo thời gian và người nói. Với máy chủ từ xa, giữ luồng WAV ngắn.
- Giọng đọc AI dùng mẫu WAV PCM16 dài 3–8 giây, xác nhận quyền sử dụng, phát lần lượt và dừng. Không tự lấy mẫu từ cuộc họp.
- flutter analyze --no-pub sạch, flutter test --no-pub đạt 119/119, flutter build web --no-pub --no-wasm-dry-run thành công.

### Mốc trước
- Thêm tab Dịch tệp (`/#/audio`) trong `app/lib/app.dart` và `adaptive_scaffold.dart`. Giao diện Việt/Anh, chọn WAV bằng file_selector, kiểm tra 2,5 MiB và 60 giây, xem tên hội thoại trước khi gửi.
- `audio_file_screen.dart`, `audio_file_picker.dart` dùng luồng FastAPI hiện tại. Hiển thị nguyên bản và bản dịch, cho thử lại khi lỗi. Chặn kết quả từ phiên cũ khi chuyển hội thoại.
- `flutter analyze --no-pub` sạch. `flutter test --no-pub -r expanded` đạt 117/117, gồm `test/audio_file_test.dart` với phản hồi giả lập. `flutter build web --no-pub --no-wasm-dry-run` thành công.

## Next Steps
- Kiểm tra micro thật, lưu hồ sơ trên tài khoản thật và đăng nhập lại ở máy thứ hai. Chọn Đây là tôi trên đúng hồ sơ rồi kiểm tra lượt ESP32 nhận diện trong Live.
- Kiểm thử trình duyệt thật đăng nhập, FastAPI http://127.0.0.1:8000, nhập tệp nhiều người và nghe bản dịch với mẫu được phép. Không dùng giọng người khác nếu chưa được phép.
1. Kiểm tra bản Web production có tab Dịch tệp. Đăng nhập, cấu hình FastAPI, mở hội thoại và thử WAV có lời Việt và Anh trên Web, Windows, Android. Đối chiếu lượt đã lưu sau khi tải lại.
2. Tiếp tục kiểm tra GitHub OAuth, Google OAuth nếu cần, đăng ký giọng và Live trên thiết bị thật theo bàn giao trước.

## Blocker / Takeover Request
- None. Chưa kiểm thử E2E tab mới với tài khoản thật hoặc xác nhận deploy App.

## Cross-Stream Impact
- Dùng metadata Supabase Auth cho tùy chọn hiển thị. Không đổi schema, API FastAPI hay GPIO.
- Đã cập nhật SHARED.md cho audio-files và voice trên cùng máy. Không đổi schema hoặc GPIO.
- Không đổi API, schema hoặc GPIO. Dùng `POST /v1/sessions/{id}/turns`. Tệp được xử lý như một lượt trong hội thoại hiện tại.

## Lịch sử mốc trước (2026-12-26)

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
