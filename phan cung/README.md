# Firmware ESP32-S3 cho Arduino IDE (`vtrans_esp32s3`)

Firmware Arduino IDE cho bo mạch **ESP32-S3-DevKitC-1 N16R8** (dạng 100% module, không màn hình, dáng vỏ JBL Go 3) phục vụ hệ thống dịch hội thoại song ngữ Việt–Anh (`vtrans`) kết nối với FastAPI backend trong [D:/hieu/python](file:///D:/hieu/python).

## 1. Sơ đồ chân phần cứng (`ESP32-S3-DevKitC-1 N16R8`)

### Micro I2S (`1× INMP441`, `I2S_NUM_0`, 16 kHz, 32-bit, `I2S_MODE_STD`)
| Tín hiệu | GPIO ESP32-S3 | Ghi chú |
| :--- | :--- | :--- |
| `BCLK` (`SCK`) | `GPIO 15` | Clock bit I2S RX |
| `WS` (`LRC`) | `GPIO 16` | Word Select |
| `DIN` (`SD`) | `GPIO 17` | Dữ liệu micro vào (bật `pulldown` nội bộ) |
| `L/R` | `GND` | Kênh Trái (mono) |

### Loa / Amplifier I2S (`MAX98357A`, `I2S_NUM_1`, 24 kHz, 16-bit, `I2S_MODE_STD`)
| Tín hiệu | GPIO ESP32-S3 | Ghi chú |
| :--- | :--- | :--- |
| `VIN` | `+5V` | Cấp 5V sau công tắc `SW1` (đạt 3.2W @ 4Ω) |
| `BCLK` | `GPIO 18` | Clock bit I2S TX |
| `WS` (`LRC`) | `GPIO 8` | Word Select |
| `DOUT` (`DIN`) | `GPIO 7` | Dữ liệu âm thanh ra loa |
| `SD` / `GAIN` | `+3V3` / `GND` | Bật amp / Gain 12 dB |

### Bố trí nút bấm & Đèn báo RGB (bỏ màn hình LCD, dáng JBL Go 3)
| Vị trí trên vỏ | Chức năng | GPIO ESP32-S3 | Cách nối & Hoạt động |
| :--- | :--- | :--- | :--- |
| **Hông trái** | `BTN_VOL_UP` (Tăng âm lượng) | `GPIO 4` | Nút nhấn về `GND` (`INPUT_PULLUP`), tăng `+10%` lưu NVS |
| **Hông trái** | `BTN_VOL_DOWN` (Giảm âm lượng) | `GPIO 5` | Nút nhấn về `GND` (`INPUT_PULLUP`), giảm `-10%` lưu NVS |
| **Hông phải** | `SW1` (Nút/công tắc nguồn) | *(Cắt nguồn 5V)* | Nối nối tiếp `VBUS_RAW → +5V` tắt/mở toàn mạch |
| **Hông phải** | `BTN_WIFI` (Kết nối Wi-Fi) | `GPIO 6` | Nút nhấn về `GND`; **nhấn 1 lần**: đèn RGB nhấp nháy tìm mạng, kết nối ổn thì **đứng im** |
| **Hông phải** | `J_USB` (Nguồn & dữ liệu USB) | `GPIO 19/20` | `VBUS` (qua `SW1`), `D-` (`GPIO 19`), `D+` (`GPIO 20`), `GND` |
| **Mặt trên** | `BTN_MEETING` (Tạo cuộc họp) | `GPIO 9` | Nút nhấn về `GND`; nhấn 1 lần gọi `POST /v1/device/sessions` tạo phiên mới |
| **Mặt trên** | `LED_RGB` (`WS2812B`) | `GPIO 48` | LED RGB tích hợp N16R8 + header `J_RGB` (`5V`, `DIN`, `GND`) gắn sát lưới |
| **Mặt trên** | `INMP441` (Micro I2S) | `GPIO 15/16/17` | 1 mic đa hướng `360°` dưới vải lưới ê-căng 3D |

### Trạng thái đèn LED RGB (`GPIO 48`)
- **Xanh cyan nhấp nháy (`250 ms`):** Đang tìm / kết nối Wi-Fi (khi khởi động hoặc nhấn nút Wi-Fi).
- **Xanh lá đứng im:** Đã kết nối Wi-Fi + Server ổn định, sẵn sàng lắng nghe.
- **Xanh dương đậm đứng im:** Đang thu âm lượt nói.
- **Vàng nhấp nháy (`180 ms`):** Đang gửi audio lên AI server.
- **Tím đứng im:** Chưa cấu hình Wi-Fi / Server / Token.
- **Đỏ nhấp nháy (`400 ms`):** Mất kết nối Wi-Fi / lỗi server hoặc phần cứng.

### Mạch ra chân USB / USB-Serial / JTAG (`COM10`)
| Chân mạch ra USB | Kết nối ESP32-S3 | Ghi chú |
| :--- | :--- | :--- |
| `VBUS` (`5V`) | `SW1` → `5V` | Cấp nguồn 5V qua công tắc tắt/mở |
| `D-` | `GPIO 19` | `PIN_USB_DM` (USB D-) |
| `D+` | `GPIO 20` | `PIN_USB_DP` (USB D+) |
| `GND` | `GND` | Mass chung |

- Baud Serial Monitor: `115200`

## 2. Cấu trúc thư mục sketch
- [vtrans_esp32s3.ino](file:///D:/hieu/phan%20cung/vtrans_esp32s3/vtrans_esp32s3.ino): Vòng lặp chính, Auto-VAD, xử lý nút bấm (`VOL+`, `VOL-`, `WIFI`), NVS `Preferences`, CLI qua Serial.
- [pins.h](file:///D:/hieu/phan%20cung/vtrans_esp32s3/pins.h): Định nghĩa toàn bộ chân GPIO.
- [config.h](file:///D:/hieu/phan%20cung/vtrans_esp32s3/config.h): Tham số âm thanh, VAD, âm lượng, debounce nút bấm, nhịp nháy LED RGB, timeout HTTP.
- [status_led.h](file:///D:/hieu/phan%20cung/vtrans_esp32s3/status_led.h): Điều khiển LED RGB `WS2812B` (`rgbLedWrite` trên `GPIO 48`).
- [audio_io.h](file:///D:/hieu/phan%20cung/vtrans_esp32s3/audio_io.h): Driver `MicI2S` (`ESP_I2S`), `SpeakerI2S` (kèm chỉnh âm lượng `0–100%`), ghi header WAV PCM16 mono 16 kHz.
- [vtrans_client.h](file:///D:/hieu/phan%20cung/vtrans_esp32s3/vtrans_client.h): Client HTTP gọi `GET /healthz` và `POST /v1/turns` (`X-Device-Token`).
- [secrets.h.example](file:///D:/hieu/phan%20cung/vtrans_esp32s3/secrets.h.example): Mẫu cấu hình Wi-Fi, URL server và `X-Device-Token`.

## 3. Thiết lập Arduino IDE & Thư viện
- **Board package:** `esp32` by Espressif Systems (`3.3.12`)
- **ArduinoJson** (`v7.x`) — *(không cần `LovyanGFX` vì đã bỏ màn hình)*
- **Tools:** `ESP32S3 Dev Module` | `USB Mode: Hardware CDC and JTAG` | `USB CDC On Boot: Enabled` | `Flash Mode: DIO 80MHz` | `Flash Size: 16MB` | `Partition: Huge APP` | `PSRAM: OPI PSRAM` | `Port: COM10`.
