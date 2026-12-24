# Trạng thái Mảng App — Flutter Vi - En Translate (`app/`)

- **Updated:** 2026-12-24 21:35 (+07)
- **Agent:** Antigravity
- **Commit:** `0ea53ed` (commit gần nhất chạm `app/`: `2451e9a`)
- **State:** READY

## Completed Since Last Sync
- Deploy production Vercel `https://vetrans.vercel.app` (alias `https://maydichthuat-app.vercel.app`) trạng thái `READY`.
- Vá chuyển hướng sau OAuth (`2451e9a`) tại `app/web/index.html` và `app/lib/app.dart` để đưa phiên đã đăng nhập thẳng vào `/#/live`.
- Đồng bộ đa nền tảng Supabase Realtime WebSocket + resume catch-up (`realtime_socket_*.dart`, `live_workspace_repository.dart`, `turn_feed_merger.dart`), kết nối FastAPI qua `vtrans_api_client.dart`.
- Trạng thái Supabase Auth kiểm tra gần nhất: `email: true`, `github: true`, `google: false`.
- Kiểm thử gần nhất (`2451e9a`): `flutter analyze` → `No issues found!`; `flutter test test/widget_test.dart` → `40/40 PASS`.

## Next Steps
1. **Xác minh thực tế OAuth GitHub** tại `https://vetrans.vercel.app/#/signin` (kiểm tra Supabase → Auth → URL Configuration: `Site URL = https://vetrans.vercel.app` và Redirect URLs `https://vetrans.vercel.app`, `https://vetrans.vercel.app/**`, `https://maydichthuat-app.vercel.app/**`).
2. **Bật Google OAuth** trên Supabase (nếu cần dùng nút Google) bằng Google Cloud OAuth Client ID/Secret.
3. **Đồng bộ tính năng ghi âm / đăng ký giọng nói (speaker enrollment)** trên App với FastAPI (`POST /v1/speakers/{id}/enroll` hoặc `POST /v1/devices/{id}/enroll`) và test nhận diện giọng mình vs người khác.
4. **Kiểm thử end-to-end Live** Flutter Web/Android/Windows ↔ FastAPI ↔ Supabase Realtime ↔ ESP32-S3 (sau khi `server` bổ sung snapshot `speaker_name`/`speaker_role` trên bảng `turns`).

## Blocker / Takeover Request
- None. (Nếu ChatGPT/Codex không chạy được `flutter analyze`/`flutter test`/deploy Vercel cục bộ thì đặt `BLOCKED_NEED_OTHER_AGENT` để Antigravity chạy kiểm chứng.)

## Cross-Stream Impact
- Đợi `server` thêm cột snapshot `speaker_name`/`speaker_role` trên bảng `turns` để hết mất tên người nói sau khi xóa speaker và F5 ở chế độ Live.
