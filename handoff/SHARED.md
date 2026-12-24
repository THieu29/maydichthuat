# Ngữ cảnh Dùng Chung 3 Mảng — VTrans (Vi - En Translate)

- **Updated:** 2026-12-24 21:35 (+07)
- **GitHub repo:** `https://github.com/THieu29/maydichthuat` (nhánh `main`, mốc đồng bộ gần nhất: `0ea53ed`)
- **Cấu trúc monorepo:**
  - `python/` → Backend FastAPI & Supabase (`handoff/server.md`)
  - `phan cung/` → ESP32-S3 firmware, KiCad 10 PCB, SolidWorks 2027 CAD (`handoff/hardware.md`)
  - `app/` → Flutter Web/App (`handoff/app.md`)
- **Hạ tầng:**
  - Supabase project: `https://rahgtyduxampufklgbbf.supabase.co`
  - Vercel production: `https://vetrans.vercel.app` (alias: `https://maydichthuat-app.vercel.app`)
- **Lưu ý `.gitignore`:** `phan cung/cad_vtrans_go3/vtrans_go3_testfit.STEP` (`56.51 MB`) giữ local-only (dưới ngưỡng 50 MB GitHub), tái xuất được từ `vtrans_go3_testfit.SLDASM`.

## Contract liên mảng (ESP32-S3 ↔ FastAPI ↔ Flutter ↔ Supabase)

| Luồng | Endpoint / Bảng | Bên gọi | Bên cung cấp | Trạng thái |
| :--- | :--- | :--- | :--- | :--- |
| Health check | `GET /healthz` | ESP32-S3, App | FastAPI (`python/src/vtrans/main.py`) | Khớp |
| Upload audio từ thiết bị | `POST /v1/turns` (`X-Device-Token`, `audio/wav`, ≤ 2.5 MB) | ESP32-S3 | FastAPI | Khớp |
| Tạo phiên từ nút `MEET` | `POST /v1/device/sessions` (`X-Device-Token`, `{"title": "..."}`) | ESP32-S3 (`vtrans_client.h`) | FastAPI | **LỆCH — Server chưa có endpoint** |
| Gắn session / enroll từ App | `POST /v1/devices/{id}/session`, `POST /v1/devices/{id}/enroll`, `POST /v1/speakers/{id}/enroll` | Flutter App | FastAPI | Khớp (cần kiểm chứng UI enroll E2E) |
| Upload turn & biên bản | `POST /v1/sessions/{id}/turns`, `POST /v1/sessions/{id}/minutes` | Flutter App | FastAPI | Khớp |
| Snapshot tên người nói khi xóa speaker | Bảng `turns` (`speaker_name`, `speaker_role` + trigger/backfill) | Flutter App (Live mode) | Supabase Postgres | **THIẾU — `ON DELETE SET NULL` làm mất tên sau F5** |

## Sơ đồ chân chốt cuối (YD-ESP32-S3 N16R8)
- **Tránh:** `GPIO 35/36/37` (OPI PSRAM 8 MB); không giữ `GPIO 0` lúc boot.
- **Mic `INMP441`:** `SCK=GPIO15`, `WS=GPIO16`, `SD=GPIO17`, `L/R=GND`, `VDD=3V3`.
- **Amp `MAX98357A`:** `BCLK=GPIO18`, `LRC=GPIO8`, `DIN=GPIO7`, `VIN=+5V`, `SD=3V3`, `GAIN=GND` (12 dB).
- **Nút (`INPUT_PULLUP` ↔ GND) & LED:** `MEET=GPIO9`, `RGB WS2812B=GPIO48`, `Vol+=GPIO4`, `Vol-=GPIO5`, `Wi-Fi=GPIO6`, `USB D-=GPIO19`, `USB D+=GPIO20`; `SW1` cắt `VBUS_IN → +5V_SYS`.
