# Trạng thái Mảng Phần cứng — ESP32-S3 / KiCad 10 / SolidWorks 2027 (`phan cung/`)

- **Updated:** 2026-12-29 19:31 (+07)
- **Agent:** ChatGPT/Codex
- **Commit:** d1caf13 (bản đã kiểm tra)
- **State:** BLOCKED_NEED_OTHER_AGENT

## Completed Since Last Sync
- Kiểm tra d1caf13 trên bản sao bằng KiCad 10.0.2 (kicad-cli pcb drc --refill-zones --all-track-errors --schematic-parity --format json). Cả 4 bo 0 unconnected nhưng còn 43 lỗi DRC. Chưa đặt PCB.
- PCB1 có 32 lỗi. Hai via GND (125.2,108.20368) và (126.8,108.20368) mm nằm ngoài biên dạng tại góc khoét X > 124.5, Y > 105. Đường GND cắt Edge.Cuts, via +5V_SYS (124.2,110.5) cách biên 0 mm. Tổng 9 lỗi mép, 21 clearance (BTN_WIFI tới U1.26 chỉ 0.02 mm so với 0.20 mm), MH3 trong courtyard U3 và thermal U1.22.
- PCB2 có 2 lỗi courtyard J_L1/SW_VOL_UP và thermal J_L1.3. PCB3 có 6 lỗi courtyard J_R1/SW_PWR/SW_WIFI. PCB4 có 2 lỗi courtyard MOD_MIC/J_T1. Cần kiểm tra chân hàn thực tế ở hai mặt.
- 7 STL có cạnh ghép kín sau làm tròn 0.00001 mm, không có tam giác diện tích 0. Đáy và thân rộng 90 × 70 mm. Mặt cắt thẳng cho khe danh nghĩa mỗi bên 0.30 mm ở thân nút, 0.10 mm tại gờ (7.8/8 và 21.8/22 mm nếu đồng tâm). Rãnh gioăng rộng 1.50 sâu 0.80 mm tại giữa cạnh. Chưa xác nhận độ nén, hành trình hoặc độ kín.

### Mốc phần mềm trước
- MEET gửi tên mặc định từ vtrans_client.h. FastAPI local đặt Cuộc họp 1, 2, 3… theo chủ thiết bị. Giữ tên tùy chỉnh và các phiên cũ. Không cần nạp firmware.
- pytest 28/28, Flutter analyze sạch và test 119/119. VTrans-Uvicorn đã nạp bản mới, healthz 200. Ruff còn 6 cảnh báo E501 có từ trước.

### Mốc trước
- **Thêm Captive Portal SoftAP `VTrans-Go3-Setup` (`phan cung/vtrans_esp32s3/wifi_portal.h`):**
  - Tự phát Wi-Fi mở `VTrans-Go3-Setup` (`192.168.4.1`) kèm DNS wildcard (cổng 53) & route Captive Portal đa nền tảng (Android/iOS/Windows) khi chưa lưu Wi-Fi hoặc hết thời gian kết nối.
  - Giao diện web responsive quét mạng 2.4 GHz (chạm chọn SSID), nhập mật khẩu, tùy chọn `Server URL`/`Device Token` (không lộ mật khẩu/token cũ), SVG inline (không emoji).
  - 3 API JSON có CORS + Private-Network: `GET /api/info`, `GET /api/scan`, `POST /api/connect` (lưu NVS, giữ AP nếu sai mật khẩu, tự tắt AP sau `1.5s` khi kết nối thành công).
  - Nút Wi-Fi (`GPIO 6`): nhấn ngắn kết nối lại; **nhấn giữ `2.5s`** mở ngay Portal (`PortalMode`, LED tím nhấp nháy `350 ms`). Thêm lệnh Serial `portal` và `portal-stop`.
- **Nạp & xác minh trực tiếp trên `COM9` (`CH343`, `CDCOnBoot=default`, `--jobs 1`):**
  - Flash `1,124,235 B (35%)`, RAM `63,460 B (19%)` → `Hash of data verified`.
  - Log `status` (`115200`): `PSRAM free: 7,569,892 bytes`, `Mic I2S0: OK`, `Loa I2S1: OK`, **`Portal AP: BAT - VTrans-Go3-Setup @ http://192.168.4.1`**, `Server URL: http://192.168.3.120:8000`, `Device Token: vtd_...Xk`.

## Next Steps
- Trên ESP32 kết nối FastAPI local, nhấn MEET hai lần cách nhau sau mỗi lần báo thành công, đối chiếu tên và phiên đang hoạt động. Nếu thiết bị dùng vtrans-api.vercel.app, cần triển khai riêng backend cloud.
1. **Kết nối LIVE tới backend:** chuyển sang mạng Wi-Fi **2.4 GHz** (lưu ý PC đang nối `CaPheOngBau` kênh 48 = 5 GHz), cấu hình NVS qua Serial `COM10` (`set wifi`, `set server http://<LAN-IP>:8000`, `set token <vtd_...>`) rồi test `health`, `new-meeting`, `test-mic`, `test-speaker`.
2. Đi lại GND và +5V_SYS trong biên PCB1, xử lý clearance, thermal và courtyard trên 4 bo. Chạy lại DRC như trên trước khi xuất Gerber.
3. **SolidWorks & In 3D:** kiểm tra mở lạnh (cold reload) `vtrans_go3_testfit.SLDASM` và kiểm tra dung sai in 3D các file `.STL` (khấc nắp nút, rãnh gioăng O-ring).

## Blocker / Takeover Request
- Antigravity có SolidWorks MCP. Mở lạnh phan cung/cad_vtrans_go3/vtrans_go3_testfit.SLDASM, Ctrl+Q, kiểm tra tham chiếu và chạy check_interference cho 11 chi tiết. Đo khe tại gờ khi nhấn và nhả, kiểm tra đuôi chân JST, in thử nút và đối chiếu tiết diện gioăng thực tế. Codex chưa có MCP SolidWorks trong phiên này.
- Các tác vụ **GUI/MCP SolidWorks 2027**, **GUI/MCP KiCad 10**, và **compile/flash/Serial `COM9`/`COM10`** cần **Antigravity** chạy cục bộ.

## Cross-Stream Impact
- Kiểm tra cơ khí và PCB không đổi GPIO, API, schema hay file thiết kế.

### Mốc trước
- Thay đổi tên mặc định trả về cho nút MEET, không đổi payload, GPIO hoặc schema. Số cao nhất có thể dùng lại sau xóa. Khóa tạo phiên trong một tiến trình FastAPI.
- Backend `server` đã bổ sung `POST /v1/device/sessions` → contract khớp 100% với `vtrans_client.h`.
