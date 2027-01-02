# Ngữ cảnh Dùng Chung 3 Mảng — VTrans (Vi - En Translate)

- **Updated:** 2027-01-02 22:55 (+07)
- Khi usage còn 5% hoặc ít hơn, cả hai agent tổng kết ngày theo Rule 6 của handoff/PROTOCOL.md.
- Thông điệp commit GitHub cho mọi mảng là **change somethings**.
- **GitHub repo:** `https://github.com/THieu29/maydichthuat` (nhánh `main`, đã đồng bộ cả 3 mảng `app/`, `python/`, `phan cung/`)
- **Cấu trúc monorepo:**
  - `python/` → Backend FastAPI & Supabase (`handoff/server.md`)
  - `phan cung/` → ESP32-S3 firmware, KiCad 10 PCB, SolidWorks 2027 CAD (`handoff/hardware.md`)
  - `app/` → Flutter Web/App (`handoff/app.md`)
- **Hạ tầng:**
  - Supabase project: `https://rahgtyduxampufklgbbf.supabase.co`
  - FastAPI cloud: https://vtrans-api.vercel.app (project Vercel vtrans-api, kiểm tra GET /healthz). Local dự phòng: http://127.0.0.1:8000 trên máy backend. Chưa đổi mặc định của client. Firmware cần xác minh chứng chỉ HTTPS trước khi dùng qua Internet.
  - Flutter Web production: `https://vetrans.vercel.app` (alias: `https://maydichthuat-app.vercel.app`)
- **Lưu ý `.gitignore`:** `phan cung/cad_vtrans_go3/vtrans_go3_testfit.STEP` (`56.51 MB`) giữ local-only (dưới ngưỡng 50 MB GitHub), tái xuất được từ `vtrans_go3_testfit.SLDASM`.

## Contract liên mảng (ESP32-S3 ↔ FastAPI ↔ Flutter ↔ Supabase)

| Luồng | Endpoint / Bảng | Bên gọi | Bên cung cấp | Trạng thái |
| :--- | :--- | :--- | :--- | :--- |
| Nhập tệp (chỉ loopback) | `POST /v1/sessions/{id}/audio-files` multipart file WAV/MP3/M4A ≤64 MiB, ≤30 phút | Flutter | FastAPI local | Trả segments gồm turn, start_ms, end_ms, speaker_name |
| Giọng AI (chỉ loopback) | `POST /v1/sessions/{id}/voice` multipart file WAV PCM16 3–8 giây, turn_id, consent=true | Flutter | VieNeu local | Trả audio/wav, không lưu mẫu lâu dài |
| Health check | `GET /healthz` | ESP32-S3, App | FastAPI (`python/src/vtrans/main.py`) | Khớp |
| Upload audio từ thiết bị | `POST /v1/turns` (`X-Device-Token`, `audio/wav`, ≤ 2.5 MB) | ESP32-S3 | FastAPI | Khớp |
| Tạo phiên từ nút `MEET` | `POST /v1/device/sessions` | ESP32-S3 | FastAPI local | `Cuoc hop VTrans` hoặc tên trống → `Cuộc họp N`, lấy số lớn nhất còn tồn tại của chủ thiết bị + 1, bắt đầu 1. Giữ tên tùy chỉnh và gắn phiên như cũ. Cloud cần deploy riêng. |
| Gắn session / enroll từ App | `POST /v1/devices/{id}/session`, `POST /v1/devices/{id}/enroll`, `POST /v1/speakers/{id}/enroll` | Flutter App (nút **Thu mẫu giọng** `enroll-mic-*` & tải WAV) | FastAPI | **Khớp** (`115/115` Flutter tests PASS, `20/20 pytest` PASS) |
| Upload turn & biên bản | `POST /v1/sessions/{id}/turns`, `POST /v1/sessions/{id}/minutes` | Flutter App | FastAPI | Khớp |
| Snapshot tên người nói khi xóa speaker | Bảng `turns` (`speaker_name`, `speaker_role` + 2 trigger PostgreSQL) | Flutter App (Live mode) | Supabase Postgres + FastAPI + Flutter | **Khớp** (migration `add_turn_speaker_snapshot` đã apply trên remote; local `python/` & `app/` đã đồng bộ) |
| Chrome Private Network Access (Vercel → Local) | `Access-Control-Allow-Private-Network: true` (`allow_private_network=True` + strip khi origin bị chặn) | `https://vetrans.vercel.app` | FastAPI (`0.0.0.0:8000`) | **Khớp** (LIVE verified: `vetrans.vercel.app` → `200`/`PNA=true`, `evil.example` → `400`/rỗng) |
| Cấu hình Wi-Fi thiết bị (2-trong-1) | SoftAP `VTrans-Go3-Setup` (`192.168.4.1`), Captive Portal HTML + `GET /api/info`, `GET /api/scan`, `POST /api/connect` | Flutter App (`DeviceWifiSetupDialog`), Trình duyệt | ESP32-S3 (`wifi_portal.h`) | **Khớp** (`COM9` phát AP OK, `flutter analyze` sạch) |

### Biến thể một bo SMD VTrans One R1 (2026-12-30 20:20 +07)

`phan cung/kicad_vtrans_one_smd/` dùng ESP32-S3-WROOM-1-N16R8 hàn dán thay YD, giữ bảng GPIO bên dưới. USB4105 cái có CC1/CC2 riêng, D−/D+ tới GPIO19/20. SW1 nhấn nhả qua MAX16054 và AO3401A ngắt 5V_SYS, VBUS vẫn nuôi mạch chốt. INMP441 tròn cắm hai hàng rào cái ở tâm nắp. Cặp vỏ tương ứng nằm trong `phan cung/cad_vtrans_one_smd/`. Đây là bản thử lắp chờ đo mẫu, không dùng lẫn vỏ hay PCB cũ.

## Sơ đồ chân chốt cuối (YD-ESP32-S3 N16R8)
- **Tránh:** `GPIO 35/36/37` (OPI PSRAM 8 MB); không giữ `GPIO 0` lúc boot.
- **Mic `INMP441`:** `SCK=GPIO15`, `WS=GPIO16`, `SD=GPIO17`, `L/R=GND`, `VDD=3V3`.
- **Amp `MAX98357A`:** `BCLK=GPIO18`, `LRC=GPIO8`, `DIN=GPIO7`, `VIN=+5V`, `SD=3V3`, `GAIN=GND` (12 dB).
- **Nút (`INPUT_PULLUP` ↔ GND) & LED:** `MEET=GPIO9`, `RGB WS2812B=GPIO48`, `Vol+=GPIO4`, `Vol-=GPIO5`, `Wi-Fi=GPIO6`, `USB D-=GPIO19`, `USB D+=GPIO20`; `SW1` cắt `VBUS_IN → +5V_SYS`.
