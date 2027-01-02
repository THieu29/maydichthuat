# Trạng thái Mảng App — Flutter Vi - En Translate (`app/`)

- **Updated:** 2027-01-02 22:55 (+07)
- **Agent:** ChatGPT/Codex
- **Commit:** edcd64b (base) + quy ước commit
- **State:** READY

## Completed Since Last Sync
- Cập nhật Rule 4 để dùng thông điệp commit change somethings.
- Đã thêm Rule 6 về tổng kết ngày khi usage còn 5% vào hướng dẫn Codex và Antigravity. Chỉ đổi tài liệu.
- Cài 4 repo trong third_party/ui-sources, khóa phiên bản tại tools/ui-lab/sources.json. Skill affectui và vtrans-ui đã cài local, quy tắc AGENTS.md, GEMINI.md và master-skills-policy.md đã cập nhật.
- tools/ui-lab/index.html thử Motion 15.1.0 và Anime.js 5.1.0. Flutter dùng tween 180ms trên thanh thu mẫu, hỗ trợ giảm chuyển động. Flutter analyze sạch, flutter test 126/126 đạt.

### Mốc trước
- Dời tab **Dịch tệp** (`/#/audio`) lên giữa **Trang chủ** và **Thiết bị & Người nói**: `[Trang chủ=0, Dịch tệp=1, Thiết bị & Người nói=2, Tra cứu=3, Cài đặt=4]` (`app.dart`, `adaptive_scaffold.dart`, cập nhật các key `nav-*` trong `widget_test.dart`).
- Bỏ hoàn toàn dòng giới hạn `"Tối đa 60 giây và 2,5 MiB"` / `mediaLimits` / `localOnly` và bỏ khung gate `"Đăng nhập và kết nối FastAPI trong Cài đặt để dịch tệp."` + nút **Cài đặt** khỏi `AudioFileScreen`.
- Bỏ giới hạn kích thước & thời lượng tệp âm thanh ở client (`audio_file_picker.dart`, `vtrans_api_client.dart`). Hỗ trợ chọn nhiều định dạng (`wav`, `mp3`, `m4a`, `mp4`, `ogg`, `opus`, `flac`, `webm`, `aac`).
- Sau khi chọn tệp, hiển thị nút **Dịch** kết nối tới FastAPI (`/v1/sessions/{id}/audio-files` khi đã đăng nhập + có phiên, hoặc `/v1/audio-files/translate` không cần đăng nhập; tự fallback từ `127.0.0.1:8000` sang `https://vtrans-api.vercel.app` nếu chưa cấu hình URL).
- Sau khi dịch, hiển thị thẻ **Tóm tắt cuộc họp**, phân tách rõ **Tôi** (căn phải) và **Những người còn lại** (căn trái, kèm chip chọn giọng của tôi), và 3 nút xuất tệp: **Bản dịch (PDF)** (`pdf` package + font `Inter.ttf`), **Bản dịch (Word `.docx`)**, và **Biên bản tóm tắt (`.docx`)** (`audio_document_exporter.dart`, `file_exporter*.dart`).
- Kiểm chứng: `RAW_HEX_COUNT=0`, `ICONS_COUNT=0`, `flutter analyze --no-pub` → `No issues found!`, `flutter test --no-pub` → `126/126 passed`, `flutter build web --release --no-web-resources-cdn` → thành công (kể cả Wasm dry run).

### Mốc trước
- `speaker_preferences.dart` và `live_workspace_repository.dart` lưu Đây là tôi trên thiết bị, tách theo dự án và ID đăng nhập. Bỏ đọc và ghi lựa chọn vào hồ sơ Supabase. Dữ liệu cũ trên cloud không bị sửa. Cần chọn lại lần đầu ở từng trình duyệt hoặc thiết bị.
- Đã thêm hướng dẫn VI/EN và test nhiều tài khoản, OAuth giả lập, đăng nhập lại, xóa lựa chọn và bỏ qua hồ sơ đã mất. Flutter analyze sạch, flutter test 123/123, build Web thành công.

### Mốc trước (đã thay cách lưu lựa chọn)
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
- Trên máy mới chạy tools/ui-lab/setup.ps1 từ app và đọc skills/vtrans-ui/SKILL.md. Kiểm tra trực quan bản thử và màn thu giọng.
- Kiểm tra trên thiết bị thật với hai tài khoản đăng nhập lần lượt. Đăng nhập lại trên cùng trình duyệt giữ lựa chọn, trình duyệt khác chọn độc lập. Kiểm tra thêm micro và lượt ESP32 trong Live.
- Kiểm thử trình duyệt thật đăng nhập, FastAPI http://127.0.0.1:8000, nhập tệp nhiều người và nghe bản dịch với mẫu được phép. Không dùng giọng người khác nếu chưa được phép.
1. Kiểm tra bản Web production có tab Dịch tệp. Đăng nhập, cấu hình FastAPI, mở hội thoại và thử WAV có lời Việt và Anh trên Web, Windows, Android. Đối chiếu lượt đã lưu sau khi tải lại.
2. Tiếp tục kiểm tra GitHub OAuth, Google OAuth nếu cần, đăng ký giọng và Live trên thiết bị thật theo bàn giao trước.

## Blocker / Takeover Request
- None. Chưa kiểm thử E2E tab mới với tài khoản thật hoặc xác nhận deploy App.

## Cross-Stream Impact
- Không đổi API, schema hoặc GPIO. Các thư viện JS chỉ chạy trong bản thử.
- Lựa chọn Tôi chỉ dùng bộ nhớ cục bộ, giữ đăng nhập Supabase Auth và dữ liệu dự án hiện tại. Không đổi schema, API FastAPI hay GPIO.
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
