# Trạng thái Mảng Phần cứng — ESP32-S3 / KiCad 10 / SolidWorks 2027 (`phan cung/`)

- **Updated:** 2026-12-28 00:42 (+07)
- **Agent:** ChatGPT/Codex
- **Commit:** `ccf7fdc` (base) + đánh số MEET trong commit này
- **State:** READY

## Completed Since Last Sync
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
2. **KiCad trước khi đặt mạch:** nắn 11 cảnh báo clearance sát hàng pad `U1` (2.0 mm, pitch 2.54 mm) trên `pcb1_main_carrier` (đặc biệt `/+3V3` cách `U1.29` `0.07 mm`, `/BTN_WIFI` cách `U1.26` `0.02 mm`); xử lý 2 `pth_inside_courtyard` + `starved_thermal` trên `pcb2_left_vol`/`pcb4_top_ui_mic`; sau đó xuất Gerber/Drill/BOM/CPL.
3. **SolidWorks & In 3D:** kiểm tra mở lạnh (cold reload) `vtrans_go3_testfit.SLDASM` và kiểm tra dung sai in 3D các file `.STL` (khấc nắp nút, rãnh gioăng O-ring).

## Blocker / Takeover Request
- Các tác vụ **GUI/MCP SolidWorks 2027**, **GUI/MCP KiCad 10**, và **compile/flash/Serial `COM9`/`COM10`** cần **Antigravity** chạy cục bộ.

## Cross-Stream Impact
- Thay đổi tên mặc định trả về cho nút MEET, không đổi payload, GPIO hoặc schema. Số cao nhất có thể dùng lại sau xóa. Khóa tạo phiên trong một tiến trình FastAPI.
- Backend `server` đã bổ sung `POST /v1/device/sessions` → contract khớp 100% với `vtrans_client.h`.
