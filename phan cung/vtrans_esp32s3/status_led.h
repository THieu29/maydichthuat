#pragma once

#include <Arduino.h>

#include "config.h"
#include "pins.h"

namespace vtrans_led {

enum class DeviceState {
  Unconfigured,   // Tim sang tinh: chua cau hinh Wi-Fi/Server/Token
  WifiSearching,  // Xanh cyan nhap nhay: dang tim/ket noi mang Wi-Fi
  PortalMode,     // Tim nhap nhay: dang phat Wi-Fi VTrans-Go3-Setup (Captive Portal)
  Idle,           // Xanh la dung im: ket noi da on, san sang lang nghe
  Recording,      // Xanh duong dung im: dang thu am
  Uploading,      // Vang nhap nhay: dang gui audio len AI server
  Error,          // Do nhap nhay: mat ket noi / loi phan cung
};

class StatusLed {
 public:
  void begin() {
    // Khong goi pinMode(OUTPUT) vi rgbLedWrite() tu khoi tao kenh RMT tren GPIO 48 (core 3.3.12).
    setColor(0, 0, 0);
    delay(20);
    _ready = true;
  }

  void update(DeviceState state, uint32_t nowMs) {
    if (!_ready) return;

    const uint8_t b = vtrans_cfg::LED_RGB_BRIGHTNESS;
    uint8_t r = 0, g = 0, bl = 0;
    bool shouldBlink = false;
    uint32_t periodMs = 250;

    switch (state) {
      case DeviceState::Unconfigured:
        r = b; g = 0; bl = b;  // Tim tinh
        break;
      case DeviceState::WifiSearching:
        r = 0; g = b; bl = b;  // Xanh cyan nhap nhay khi tim/ket noi mang
        shouldBlink = true;
        periodMs = vtrans_cfg::RGB_WIFI_BLINK_MS;
        break;
      case DeviceState::PortalMode:
        r = b; g = 0; bl = b;  // Tim nhap nhay khi phat Wi-Fi cai dat (Captive Portal)
        shouldBlink = true;
        periodMs = vtrans_cfg::RGB_PORTAL_BLINK_MS;
        break;
      case DeviceState::Idle:
        r = 0; g = b; bl = 0;  // Xanh la DUNG IM khi ket noi da on dinh
        break;
      case DeviceState::Recording:
        r = 0; g = 0; bl = b;  // Xanh duong dam tinh khi dang thu am
        break;
      case DeviceState::Uploading:
        r = b; g = static_cast<uint8_t>(b * 0.7f); bl = 0;  // Vang nhap nhay
        shouldBlink = true;
        periodMs = vtrans_cfg::RGB_UPLOAD_BLINK_MS;
        break;
      case DeviceState::Error:
        r = b; g = 0; bl = 0;  // Do nhap nhay
        shouldBlink = true;
        periodMs = vtrans_cfg::RGB_ERROR_BLINK_MS;
        break;
    }

    if (shouldBlink) {
      const bool onPhase = ((nowMs / periodMs) % 2U) == 0U;
      if (!onPhase) {
        r = 0; g = 0; bl = 0;
      }
    }

    if (r != _lastR || g != _lastG || bl != _lastB) {
      setColor(r, g, bl);
    }
  }

 private:
  bool _ready = false;
  uint8_t _lastR = 255;
  uint8_t _lastG = 255;
  uint8_t _lastB = 255;

  void setColor(uint8_t r, uint8_t g, uint8_t b) {
    _lastR = r;
    _lastG = g;
    _lastB = b;
    rgbLedWrite(PIN_STATUS_RGB_LED, r, g, b);
  }
};

}  // namespace vtrans_led
