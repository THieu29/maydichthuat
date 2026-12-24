#pragma once

#include <Arduino.h>

// ============================================================================
// So do chan ESP32-S3-DevKitC-1 N16R8 (khong man hinh, 1 mic, dang JBL Go 3)
// ============================================================================

// 1. Micro I2S (INMP441, I2S RX - I2S_NUM_0, 16 kHz, 32-bit, I2S_MODE_STD)
constexpr int8_t PIN_I2S_MIC_BCLK = 15;
constexpr int8_t PIN_I2S_MIC_WS   = 16;
constexpr int8_t PIN_I2S_MIC_DIN  = 17;
constexpr int8_t PIN_I2S_MIC_DOUT = -1;
constexpr int8_t PIN_I2S_MIC_MCLK = -1;

// 2. Loa / Amplifier I2S (MAX98357A @ 5V, I2S TX - I2S_NUM_1, 24 kHz, 16-bit)
constexpr int8_t PIN_I2S_SPK_BCLK = 18;
constexpr int8_t PIN_I2S_SPK_WS   = 8;
constexpr int8_t PIN_I2S_SPK_DOUT = 7;
constexpr int8_t PIN_I2S_SPK_DIN  = -1;
constexpr int8_t PIN_I2S_SPK_MCLK = -1;

// 3. Nut bam dieu khien (keo xuong GND, bat INPUT_PULLUP noi bo; bo man hinh LCD)
// - Hong trai : Tang / Giam am luong
// - Hong phai : Cong tac nguon SW1 (cat 5V), Nut ket noi Wi-Fi, Cong USB
// - Mat tren  : Nut tao cuoc hop, Den LED RGB, Micro INMP441
constexpr int8_t PIN_BTN_VOL_UP   = 4;   // Hong trai: Tang am luong (+10%)
constexpr int8_t PIN_BTN_VOL_DOWN = 5;   // Hong trai: Giam am luong (-10%)
constexpr int8_t PIN_BTN_WIFI     = 6;   // Hong phai: Nhan 1 lan -> nhap nhay tim/ket noi Wi-Fi
constexpr int8_t PIN_BTN_MEETING  = 9;   // Mat tren : Nhan 1 lan -> tao cuoc hop / phien moi

// 4. Den bao trang thai RGB (WS2812B tich hop tren N16R8 + header J_RGB gan sat luoi)
constexpr int8_t PIN_STATUS_RGB_LED = 48;

// 5. Mach ra chan USB / USB-Serial/JTAG (COM10, debug 115200 baud) & Cong tac nguon SW1
// - VBUS (5V) -> SW1 (cong tac tat/mo nguon) -> +5V (ESP32-S3 5V + MAX98357A VIN)
// - D-        -> GPIO 19
// - D+        -> GPIO 20
// - GND       -> GND
constexpr int8_t PIN_USB_DM = 19;
constexpr int8_t PIN_USB_DP = 20;
