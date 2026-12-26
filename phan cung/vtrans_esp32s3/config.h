#pragma once

#include <Arduino.h>

#if __has_include("secrets.h")
  #include "secrets.h"
#endif

#ifndef WIFI_SSID_DEFAULT
  #define WIFI_SSID_DEFAULT ""
#endif
#ifndef WIFI_PASS_DEFAULT
  #define WIFI_PASS_DEFAULT ""
#endif
#ifndef VTRANS_SERVER_URL_DEFAULT
  #define VTRANS_SERVER_URL_DEFAULT ""
#endif
#ifndef VTRANS_DEVICE_TOKEN_DEFAULT
  #define VTRANS_DEVICE_TOKEN_DEFAULT ""
#endif

namespace vtrans_cfg {

constexpr uint32_t SERIAL_BAUD = 115200;

// Audio & VAD
constexpr uint32_t MIC_SAMPLE_RATE = 16000;
constexpr uint32_t SPK_SAMPLE_RATE = 24000;
constexpr size_t FRAME_SAMPLES = 320;          // 20 ms @ 16 kHz
constexpr uint32_t PREROLL_MS = 400;           // 20 khung x 20 ms
constexpr size_t PREROLL_FRAMES = PREROLL_MS / 20;
constexpr uint32_t MIN_SPEECH_MS = 400;
constexpr uint32_t VAD_HANGOVER_MS = 900;
constexpr uint32_t MAX_RECORD_SECONDS = 25;    // 800 KB WAV (< 2.5 MB MAX_UPLOAD)
constexpr size_t MAX_RECORD_SAMPLES =
    static_cast<size_t>(MIC_SAMPLE_RATE) * MAX_RECORD_SECONDS;
constexpr size_t WAV_HEADER_SIZE = 44;
constexpr size_t MAX_WAV_BYTES =
    WAV_HEADER_SIZE + MAX_RECORD_SAMPLES * sizeof(int16_t);

constexpr float VAD_MIN_RMS = 420.0f;
constexpr float VAD_TRIGGER_MULT = 2.6f;
constexpr uint8_t VAD_START_FRAMES = 3;        // 60 ms lien tiep vuot nguong
constexpr float NOISE_FLOOR_INIT = 180.0f;
constexpr float NOISE_FLOOR_ALPHA = 0.04f;

// Am luong loa, nut bam & den RGB (bo man hinh LCD)
constexpr uint8_t VOLUME_DEFAULT_PERCENT = 75;
constexpr uint8_t VOLUME_STEP_PERCENT = 10;
constexpr uint32_t BTN_DEBOUNCE_MS = 45;
constexpr uint8_t LED_RGB_BRIGHTNESS = 45;        // 0..255 (vua du sang xuyen vai luoi)
constexpr uint32_t RGB_WIFI_BLINK_MS = 250;       // Nhap nhay khi tim/ket noi Wi-Fi
constexpr uint32_t RGB_PORTAL_BLINK_MS = 350;     // Tim nhap nhay khi phat Wi-Fi cai dat
constexpr uint32_t RGB_UPLOAD_BLINK_MS = 180;
constexpr uint32_t RGB_ERROR_BLINK_MS = 400;
constexpr uint32_t BTN_WIFI_PORTAL_HOLD_MS = 2500;
constexpr const char* AP_SSID = "VTrans-Go3-Setup";

// Mang & HTTP (/healthz, /v1/turns)
constexpr uint32_t HTTP_CONNECT_TIMEOUT_MS = 8000;
constexpr uint32_t HTTP_RESPONSE_TIMEOUT_MS = 60000;
constexpr uint32_t WIFI_CONNECT_WAIT_MS = 15000;
constexpr uint32_t WIFI_RETRY_INTERVAL_MS = 10000;
constexpr uint32_t HEALTH_RETRY_INTERVAL_MS = 15000;

}  // namespace vtrans_cfg
