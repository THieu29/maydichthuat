# Hướng dẫn Bàn giao Dự án VTrans sang ChatGPT

Tài liệu này gom **3 prompt bàn giao độc lập** cho 3 mảng của đồ án **VTrans (Vi - En Translate)** — dán trực tiếp từng prompt vào 3 đoạn chat ChatGPT (hoặc đưa phần tổng quan vào **ChatGPT Project Instructions**). Toàn bộ token, mật khẩu và secret đã được lược bỏ an toàn.

## ChatGPT Project Instructions (dùng chung cho cả 3 đoạn chat)

Dán khối này vào **Project Instructions** trên ChatGPT để cả 3 cuộc hội thoại (`server`, `hardware`, `app`) luôn đồng bộ 2 chiều với Antigravity qua thư mục `handoff/` trên repo `THieu29/maydichthuat`:

```markdown
Dự án VTrans (`https://github.com/THieu29/maydichthuat`, nhánh `main`) dùng 2 agent song song: **Antigravity** (máy local: SolidWorks/KiCad MCP, `arduino-cli`/`COM10`, `pytest`, `flutter test`, Supabase/Vercel MCP) và **ChatGPT/Codex** (code, kiến trúc, SQL, firmware, review, PR).

Quy tắc đồng bộ bắt buộc:
1. Trước khi làm việc: đọc `handoff/PROTOCOL.md`, `handoff/SHARED.md` và file mảng tương ứng (`handoff/server.md` | `handoff/hardware.md` | `handoff/app.md`).
2. Sau mỗi mốc hoàn thành hoặc khi bị chặn: cập nhật `handoff/<stream>.md` (và `handoff/SHARED.md` nếu đổi API/schema/GPIO) gồm `Updated`, `Agent`, `Commit`, `State` (`READY` | `IN_PROGRESS` | `BLOCKED_NEED_OTHER_AGENT`), `Completed Since Last Sync`, `Next Steps`, `Blocker / Takeover Request`, `Cross-Stream Impact`.
3. Nếu không có quyền push Git (ChatGPT Web): xuất khối fenced markdown tiêu đề `SYNC-PATCH: handoff/<stream>.md` ở cuối phản hồi để người dùng dán sang Antigravity áp dụng, commit và push.
4. Nếu thiếu công cụ cục bộ (ví dụ SolidWorks, KiCad GUI, flash `COM10`, chạy test local): đặt `State: BLOCKED_NEED_OTHER_AGENT` và ghi rõ lệnh/file cần Antigravity chạy tiếp.
5. Không bao giờ ghi `.env`, `secrets.h`, JWT, OAuth secret hay API key vào `handoff/`.
```

---

## Tổng quan chung & Liên kết giữa 3 mảng

- **GitHub repo:** `https://github.com/THieu29/maydichthuat` (nhánh `main`)
- **Cấu trúc monorepo:**
  - `python/` — Backend FastAPI & Supabase (quản lý bằng `uv`)
  - `app/` — Ứng dụng Flutter Web/App (`https://vetrans.vercel.app`, alias `https://maydichthuat-app.vercel.app`)
  - `phan cung/` — Firmware ESP32-S3 (`vtrans_esp32s3/`), PCB KiCad 10 (`kicad_vtrans_go3/`, `kicad_vtrans_esp32s3/`), Vỏ 3D SolidWorks 2027 (`cad_vtrans_go3/`)
- **Supabase project:** `https://rahgtyduxampufklgbbf.supabase.co`
- **Các điểm lệch/tồn đọng xuyên hệ thống cần ưu tiên:**
  1. Firmware ESP32-S3 (`phan cung/vtrans_esp32s3/vtrans_client.h`) gọi `POST /v1/device/sessions`, nhưng backend (`python/src/vtrans/main.py`) chưa có endpoint này.
  2. Bảng `turns` trên Supabase chưa lưu snapshot `speaker_name`/`speaker_role` khi xóa speaker (`ON DELETE SET NULL`), nên sau khi F5 ở chế độ Live các lượt cũ có thể mất tên người nói.
  3. File `phan cung/cad_vtrans_go3/vtrans_go3_testfit.STEP` (`56.51 MB`) được giữ local-only trong `.gitignore` để dưới ngưỡng 50 MB của GitHub; có thể tái xuất từ `vtrans_go3_testfit.SLDASM`.

---

## Prompt 1 — Server (`FastAPI & Supabase Backend`)

```markdown
Bạn đang tiếp quản phần **Backend FastAPI & Supabase** của đồ án **VTrans (Vi - En Translate)** — hệ thống phiên dịch cuộc họp thời gian thực gồm 3 phần: Backend (`python/`), App Flutter (`app/`), và Phần cứng ESP32-S3 (`phan cung/`).

## 1. Thông tin repo & môi trường
- GitHub repo: `https://github.com/THieu29/maydichthuat` (nhánh `main`; cả `python/`, `app/`, `phan cung/` và `HANDOFF_CHATGPT.md` đã được đưa lên GitHub).
- Commit gần nhất chạm `python/`: `d3babf9` (đã bật CORS FastAPI).
- Thư mục local: `D:\hieu\python` (quản lý bằng `uv`).
- Supabase project: `https://rahgtyduxampufklgbbf.supabase.co`
- Migrations hiện có (`python/supabase/migrations/`):
  - `20261115000000_init.sql`
  - `20261118214613_add_session_minutes.sql`

## 2. Kiến trúc & API hiện có (`src/vtrans/main.py`)
- Pipeline (`src/vtrans/`): Silero VAD (ONNX) → Speaker Embedding (`sherpa-onnx`, `3dspeaker_speech_eres2net_base_sv_zh-cn_3dspeaker_16k.onnx`) → LID → STT (`Groq whisper-large-v3` → fallback `Gemini 2.5 Flash`) → Dịch có ngữ cảnh/glossary (`Groq llama-3.3-70b-versatile` → fallback `Gemini 2.5 Flash`) → Supabase Postgres / Storage / Realtime.
- Chế độ vận hành: có auto-fallback đa model và ghi model thực tế; chế độ thực nghiệm (`eval_mode`): khóa model, retry hữu hạn và ghi lỗi.
- Endpoint hiện tại:
  - `GET /healthz`
  - Device API (`X-Device-Token`): `POST /v1/turns` (`audio/wav`, `MAX_UPLOAD = 2.5 MB`, tự động enroll nếu `device.enroll_speaker_id` đang bật).
  - App API (JWT `current_user`):
    - `POST /v1/devices/{device_id}/session`
    - `POST /v1/devices/{device_id}/enroll`
    - `POST /v1/speakers/{speaker_id}/enroll`
    - `POST /v1/sessions/{session_id}/turns`
    - `POST /v1/sessions/{session_id}/minutes`
- Công cụ & eval (`tools/`, `eval/`): `provision_device.py`, `device_sim.py`, `download_models.py`, `gen_demo_audio.py`, `seed_glossary.py`, `validate_dataset.py`, `speaker_eval.py`, `run_eval.py`.

## 3. Tồn đọng & công việc cần làm tiếp
1. **Bổ sung endpoint `POST /v1/device/sessions`** (xác thực `X-Device-Token`, body `{"title": "..."}`, tạo session mới thuộc `device.owner`, tự gắn `active_session_id` cho thiết bị và trả `{"session_id": ..., "id": ...}`) — hiện firmware ESP32-S3 (`phan cung/vtrans_esp32s3/vtrans_client.h`) đã gọi endpoint này khi nhấn nút `MEET` nhưng server chưa triển khai.
2. **Migration Supabase cho snapshot người nói trên bảng `turns`**: hiện xóa speaker (`ON DELETE SET NULL`) làm mất tên/vai trò ở các lượt nói cũ sau khi F5 ở chế độ Live. Cần thêm cột `speaker_name`, `speaker_role` (và trigger/backfill PostgreSQL) + cập nhật repo/model Python tương ứng.
3. **Kiểm thử & vận hành**: chạy `pytest` (`tests/test_vtrans.py`, `tests/test_supabase_mapping.py`), kiểm tra trạng thái migration trên Supabase remote, và xác nhận luồng end-to-end với Flutter Web (`https://vetrans.vercel.app`) + thiết bị ESP32-S3.

## 4. Quy tắc làm việc
- Trả lời thẳng trọng tâm, ngắn gọn, giữ nguyên thông số kỹ thuật; không lộ nội dung `.env` hay API key.
- Khi sửa code, đề xuất patch gọn, giữ tương thích API hiện có và kèm lệnh `pytest` để kiểm chứng.
- Trước khi làm đọc `handoff/SHARED.md` + `handoff/server.md`; sau mỗi mốc/blocker cập nhật `handoff/server.md` (hoặc xuất khối `SYNC-PATCH: handoff/server.md` nếu không có Git push).
- Hãy xác nhận đã nhận ngữ cảnh và hỏi tôi muốn bắt đầu từ hạng mục nào (1, 2 hay 3).
```

---

## Prompt 2 — Phần cứng (`ESP32-S3 Firmware, KiCad 10 & SolidWorks 2027`)

```markdown
Bạn đang tiếp quản phần **Phần cứng, Firmware ESP32-S3, PCB KiCad 10 và Vỏ 3D SolidWorks 2027** của đồ án **VTrans** (thiết bị phiên dịch đặt bàn không màn hình, dáng **JBL Go 3**, phục vụ demo hội đồng gồm sinh viên + 3 giảng viên trong phòng ~20–25 m²).

## 1. Thông tin repo & Sơ đồ chân chốt cuối
- GitHub repo: `https://github.com/THieu29/maydichthuat` (nhánh `main`, thư mục `phan cung/` đã được push lên GitHub; ngoại trừ các file bị `.gitignore` loại ra: `secrets.h`, `build/`, `.history/`, `.mcp-backups/`, `*.lck`, `~$*`, và file dẫn xuất `cad_vtrans_go3/vtrans_go3_testfit.STEP` `56.51 MB` giữ local-only).
- Toàn bộ linh kiện chính dùng **dạng module** cắm/hàn lên PCB (không màn hình, không cảm ứng).
- MCU: **YD-ESP32-S3 N16R8** (16 MB Flash DIO, 8 MB OPI PSRAM — **tránh GPIO 35/36/37**, không giữ GPIO 0 lúc boot).
- Bảng GPIO (`D:\hieu\phan cung\vtrans_esp32s3\pins.h`):
  - **Mic `INMP441`** (mặt trên, module chữ nhật 3+3 chân): `SCK=GPIO15`, `WS=GPIO16`, `SD=GPIO17`, `L/R=GND`, `VDD=3V3`.
  - **Amp `MAX98357A`** (tầng đáy, loa 4Ω 3–5W down-firing): `BCLK=GPIO18`, `LRC=GPIO8`, `DIN=GPIO7`, `VIN=+5V`, `SD=3V3`, `GAIN=GND` (12 dB).
  - **Nút bấm (`INPUT_PULLUP`, nối GPIO ↔ GND)**:
    - Mặt trên: `MEET` (tạo cuộc họp) = `GPIO9`; LED RGB `WS2812B` = `GPIO48`.
    - Hông trái: `Vol+` = `GPIO4`, `Vol-` = `GPIO5`.
    - Hông phải: `Wi-Fi` = `GPIO6`; Công tắc nguồn nhấn giữ 2 chân `SW1` cắt `VBUS_IN → +5V_SYS`; Cổng USB-C 4P breakout (`D-=GPIO19`, `D+=GPIO20`).

## 2. Trạng thái 3 mảng đã hoàn thiện tại `D:\hieu\phan cung\`
1. **Firmware Arduino (`vtrans_esp32s3/`):**
   - Gồm `vtrans_esp32s3.ino`, `pins.h`, `config.h`, `audio_io.h` (I2S0 mic / I2S1 loa + chỉnh âm lượng NVS), `status_led.h`, `vtrans_client.h` (`GET /healthz`, `POST /v1/turns`, `POST /v1/device/sessions`), `secrets.h.example`.
   - Đã biên dịch sạch với `arduino-cli` (`esp32` core `3.3.12`, `ArduinoJson 7.x`): Flash `1,063,163 B` (33%), RAM `62,996 B` (19%). Cấu hình: `ESP32S3 Dev Module`, `Hardware CDC and JTAG`, `USB CDC On Boot: Enabled`, `16MB`, `Huge APP`, `OPI PSRAM`, `COM10`.
   - Hành vi LED/nút: nhấn `Wi-Fi` → cyan nháy 250 ms; Wi-Fi + `/healthz` OK → xanh lá đứng im; thu âm → xanh dương; gửi AI → vàng nháy; lỗi → đỏ nháy; chưa cấu hình → tím; `MEET` → gọi `POST /v1/device/sessions` + phát 3 nốt; `Vol+/Vol-` → ±10% lưu NVS.
2. **Hệ 4 PCB KiCad 10 Rev 2 (`kicad_vtrans_go3/`):**
   - Liên kết bằng **JST-XH 2.50 mm** chống cắm nhầm (số chân khác nhau): `J_SPK` (2P ngang), `J_LEFT↔J_L1` (3P ngang), `J_RIGHT↔J_R1` (4P: `J_RIGHT` đứng, `J_R1` ngang), `J_TOP↔J_T1` (8P ngang).
   - 4 bo đều **`0` unconnected, `0` shorts/crossings**:
     - `pcb1_main_carrier` (`79.5×56.5 mm`, vùng ăng-ten `X < 69.0` trống đồng, đã sửa chiều 3D `MAX98357A` nằm phẳng đúng chiều).
     - `pcb2_left_vol` (`30.0×10.5 mm`, `J_L1` dời né đuôi ăng-ten `+4 mm`).
     - `pcb3_right_pwr_usb` (`23.5×8.0 mm`, rút ngắn né cột góc `+1.4 mm`).
     - `pcb4_top_ui_mic` (`24.0×51.0 mm`).
3. **Vỏ 3D SolidWorks 2027 bản v4 (`cad_vtrans_go3/`):**
   - Kích thước thân `90 × 70 × 53.5 mm` (+4 chân đế `7 mm`), bắt ốc M3 toàn bộ từ đáy có cổ mê cung + rãnh O-ring chống nước, buồng loa kín JBL Go 3 `49×45×21 mm` (hốc loa `47.6×43.6 mm`, lỗ `Ø38 mm`), hốc mic chữ nhật `INMP441` ở tâm trần `(45, 35)`, 5 nắp nút có khấc giữ & gờ chống xoay (`MEET`, `Vol+`, `Vol-`, `Power`, `Wi-Fi`).
   - Đã gộp 4 PCB thành 4 `.SLDPRT` đa khối độc lập để sửa triệt để lỗi khóa lưu SolidWorks; `vtrans_go3_testfit.SLDASM` (11 chi tiết) đạt **`0` va chạm (`check_interference = 0`)** và lưu `Save3` sạch (`err=0`). Đã xuất sẵn `.STEP` và `.STL` (`fine`); riêng `vtrans_go3_testfit.STEP` (`56.51 MB`) giữ local-only.

## 3. Tồn đọng & việc cần làm tiếp
1. **KiCad trước khi đặt gia công PCB:** nắn nhẹ 11 cảnh báo clearance sát hàng pad `U1` (2.0 mm, pitch 2.54 mm) trên `pcb1_main_carrier` (đặc biệt `/+3V3` cách `U1.29` `0.07 mm` và `/BTN_WIFI` cách `U1.26` `0.02 mm`); kiểm tra 2 cảnh báo `pth_inside_courtyard` + `starved_thermal` trên `pcb2`/`pcb4`; sau đó xuất bộ Gerber/Drill/BOM/CPL.
2. **SolidWorks & In 3D:** kiểm tra mở lạnh (cold reload) `vtrans_go3_testfit.SLDASM`, kiểm tra dung sai in 3D các file `.STL` (nhất là khấc nắp nút và rãnh gioăng O-ring).
3. **Firmware & tích hợp thực tế:** tạo `secrets.h` từ `secrets.h.example`, nạp xuống mạch `COM10`, test `test-mic`/`test-speaker`/`health`/`new-meeting` qua Serial 115200; đồng bộ endpoint `POST /v1/device/sessions` với backend FastAPI; cân nhắc tinh chỉnh ngưỡng Auto-VAD/lọc ồn thực tế khi đặt giữa bàn hội đồng.

## 4. Quy tắc làm việc
- Trả lời thẳng trọng tâm, giữ nguyên toàn bộ thông số cơ khí/GPIO/kích thước.
- Trước khi làm đọc `handoff/SHARED.md` + `handoff/hardware.md`; sau mỗi mốc/blocker (hoặc khi cần Antigravity chạy SolidWorks/KiCad/COM10) cập nhật `handoff/hardware.md` hoặc xuất khối `SYNC-PATCH: handoff/hardware.md` kèm `State: BLOCKED_NEED_OTHER_AGENT`.
- Hãy xác nhận đã nhận ngữ cảnh và hỏi tôi muốn làm tiếp phần nào (PCB/Gerber, vỏ 3D/in 3D, hay nạp & test firmware ESP32-S3).
```

---

## Prompt 3 — App (`Flutter Vi - En Translate`)

```markdown
Bạn đang tiếp quản phần **Ứng dụng Flutter Web/App — Vi - En Translate** của đồ án **VTrans**.

## 1. Thông tin repo, deploy & hạ tầng
- GitHub repo: `https://github.com/THieu29/maydichthuat` (nhánh `main`, commit gần nhất chạm `app/`: `2451e9a`), thư mục local `D:\hieu\app`.
- Production Web (Vercel): `https://vetrans.vercel.app` (alias đồng bộ: `https://maydichthuat-app.vercel.app`, cấu hình SPA `vercel.json`).
- Supabase project: `https://rahgtyduxampufklgbbf.supabase.co`
- Thiết kế UI: tuân thủ `D:\hieu\app\design-system\ai-meeting-interpreter\MASTER.md` và `DESIGN.md` — không dùng emoji làm icon UI (chỉ dùng SVG/Material Icons), vùng chạm `>= 44px`, `:focus-visible`, `prefers-reduced-motion`, token màu ngữ nghĩa.

## 2. Những gì đã hoàn thiện (đến commit `2451e9a`)
- **Giao diện & hiệu năng:** rebrand `Vi - En Translate`; bỏ khung `TurnInspector` rỗng khi chưa chọn lượt nói; đổi nhãn xóa lượt thành `Xóa`; cắt bỏ `BackdropFilter` blur, radial glow orbs và list shadows để hết lag; màn hình splash khởi động giữ 1 khung vừa ổn định trên mobile web; thêm cử chỉ vuốt cạnh trái để quay lại trên mobile (`edge_swipe_back.dart`).
- **Kết nối Backend & Đồng bộ:**
  - Màn hình Settings hỗ trợ cấu hình kết nối trực tiếp tới Backend FastAPI (`vtrans_api_client.dart`) để dịch/tạo biên bản.
  - Đồng bộ Web ↔ App đa nền tảng qua Supabase Realtime WebSocket + cơ chế resume catch-up (`realtime_socket_*.dart`, `live_workspace_repository.dart`, `turn_feed_merger.dart`).
  - Giữ tên người nói ở phía client khi xóa speaker và luôn hiển thị lượt của mình (`self`) bên phải.
- **Đăng nhập & OAuth:**
  - Giao diện đăng nhập đã bỏ nhãn/pill "Supabase", có nút đăng nhập Email + **GitHub** + **Google** (`sign_in_screen.dart`, `oauth_launcher_*.dart`).
  - Commit `2451e9a` đã vá `web/index.html` và `GoRouter.redirect` (`lib/app.dart`) để callback OAuth đã đăng nhập chuyển thẳng vào `/#/live` thay vì đứng ở `/#/signin`.
  - Trạng thái Supabase Auth kiểm tra gần nhất: `email: true`, `github: true` (`client_id=Ov23liW6xZfVn4NqS0m8`), `google: false` (chưa bật).
- **Kiểm thử gần nhất:** `flutter analyze` sạch (0 issues), `flutter test test/widget_test.dart` đạt **40/40 PASS**, Vercel deploy `READY`.

## 3. Tồn đọng & công việc cần làm tiếp
1. **Xác minh thực tế OAuth GitHub** tại `https://vetrans.vercel.app/#/signin` (đảm bảo trên Supabase → Auth → URL Configuration đã lưu `Site URL = https://vetrans.vercel.app` và Redirect URLs `https://vetrans.vercel.app`, `https://vetrans.vercel.app/**`, `https://maydichthuat-app.vercel.app/**`).
2. **Bật Google OAuth** trên Supabase (nếu cần dùng nút Google) bằng cách cấu hình Google Cloud OAuth Client ID/Secret.
3. **Đồng bộ tính năng ghi âm / đăng ký giọng nói (speaker enrollment)** trên App với Backend FastAPI (`POST /v1/speakers/{id}/enroll` hoặc `POST /v1/devices/{id}/enroll`) và kiểm thử luồng nhận diện giọng mình vs người khác trong phiên Live.
4. **Kiểm thử end-to-end Live** giữa Flutter Web/Android/Windows ↔ FastAPI ↔ Supabase Realtime ↔ ESP32-S3 (đồng bộ sau khi backend bổ sung snapshot `speaker_name`/`speaker_role` trên bảng `turns`).

## 4. Quy tắc làm việc
- Trả lời thẳng trọng tâm, giữ đúng kiến trúc `lib/data`, `lib/domain`, `lib/ui`, và chạy `flutter analyze` + `flutter test` sau mọi thay đổi.
- Không đề cập hay lộ bất kỳ token phiên/secret nào.
- Trước khi làm đọc `handoff/SHARED.md` + `handoff/app.md`; sau mỗi mốc/blocker cập nhật `handoff/app.md` (hoặc xuất khối `SYNC-PATCH: handoff/app.md` nếu không có Git push).
- Hãy xác nhận đã nhận ngữ cảnh và hỏi tôi muốn làm tiếp hạng mục nào trước.
```
