#include <Arduino.h>

// Chân nút nhấn theo pins.h (vtrans_go3)
constexpr uint8_t PIN_BTN_VOL_UP   = 4;
constexpr uint8_t PIN_BTN_VOL_DOWN = 5;
constexpr uint8_t PIN_BTN_WIFI     = 6;
constexpr uint8_t PIN_BTN_MEETING  = 9;

// LED RGB WS2812B trên board YD-ESP32-S3-N16R8
// Đổi tên sang RGB_LED_PIN vì variants/esp32s3/pins_arduino.h (core 3.3.12) đã #define PIN_RGB_LED 48
constexpr uint8_t RGB_LED_PIN      = 48;
constexpr uint8_t BRIGHTNESS       = 40; // 0..255 (vừa mắt, không chói)
constexpr uint32_t DEBOUNCE_MS     = 25;
constexpr uint32_t POLL_MS         = 5;

void setRgb(uint8_t r, uint8_t g, uint8_t b) {
  rgbLedWrite(RGB_LED_PIN, r, g, b);
}

uint8_t readButtonsMask() {
  const bool volUp   = (digitalRead(PIN_BTN_VOL_UP)   == LOW);
  const bool volDown = (digitalRead(PIN_BTN_VOL_DOWN) == LOW);
  const bool wifi    = (digitalRead(PIN_BTN_WIFI)     == LOW);
  const bool meeting = (digitalRead(PIN_BTN_MEETING)  == LOW);

  return (volUp   ? 0x01 : 0) |
         (volDown ? 0x02 : 0) |
         (wifi    ? 0x04 : 0) |
         (meeting ? 0x08 : 0);
}

void applyButtonState(uint8_t mask) {
  const bool volUp   = (mask & 0x01) != 0;
  const bool volDown = (mask & 0x02) != 0;
  const bool wifi    = (mask & 0x04) != 0;
  const bool meeting = (mask & 0x08) != 0;
  const uint8_t count = volUp + volDown + wifi + meeting;

  if (count == 0) {
    setRgb(0, 0, 0);
    Serial.println("[RELEASE] Khong nhan nut nao -> TAT DEN");
  } else if (count >= 2) {
    setRgb(BRIGHTNESS, BRIGHTNESS, 0); // Vàng
    Serial.printf("[MULTI] mask=0x%X (VOL+=%d VOL-=%d WIFI=%d MEET=%d) -> VANG\n",
                  mask, volUp, volDown, wifi, meeting);
  } else if (volUp) {
    setRgb(0, BRIGHTNESS, 0);          // Xanh lá
    Serial.println("[PRESS] BTN_VOL_UP (GPIO 4) -> XANH LA");
  } else if (volDown) {
    setRgb(BRIGHTNESS, 0, 0);          // Đỏ
    Serial.println("[PRESS] BTN_VOL_DOWN (GPIO 5) -> DO");
  } else if (wifi) {
    setRgb(0, 0, BRIGHTNESS);          // Xanh dương
    Serial.println("[PRESS] BTN_WIFI (GPIO 6) -> XANH DUONG");
  } else if (meeting) {
    setRgb(BRIGHTNESS, 0, BRIGHTNESS); // Tím
    Serial.println("[PRESS] BTN_MEETING (GPIO 9) -> TIM");
  }
}

void setup() {
  Serial.begin(115200);
  delay(200); // Chờ UART0 ổn định sau hard-reset

  pinMode(PIN_BTN_VOL_UP,   INPUT_PULLUP);
  pinMode(PIN_BTN_VOL_DOWN, INPUT_PULLUP);
  pinMode(PIN_BTN_WIFI,     INPUT_PULLUP);
  pinMode(PIN_BTN_MEETING,  INPUT_PULLUP);

  // Không gọi pinMode(PIN_RGB_LED, OUTPUT) vì rgbLedWrite() tự khởi tạo RMT trên GPIO 48
  setRgb(0, 0, 0);
  delay(20);

  Serial.printf("[BOOT] Flash=%luMB PSRAM=%luMB (%s) | GPIO4=%d GPIO5=%d GPIO6=%d GPIO9=%d\n",
                (unsigned long)(ESP.getFlashChipSize() / (1024UL * 1024UL)),
                (unsigned long)(ESP.getPsramSize() / (1024UL * 1024UL)),
                psramFound() ? "OK" : "OFF",
                digitalRead(PIN_BTN_VOL_UP),
                digitalRead(PIN_BTN_VOL_DOWN),
                digitalRead(PIN_BTN_WIFI),
                digitalRead(PIN_BTN_MEETING));

  // Test nhanh đèn RGB lúc mới cấp nguồn
  setRgb(BRIGHTNESS, 0, 0); delay(250);
  setRgb(0, BRIGHTNESS, 0); delay(250);
  setRgb(0, 0, BRIGHTNESS); delay(250);
  setRgb(0, 0, 0);

  Serial.println("San sang test 4 nut nhan (active-LOW, INPUT_PULLUP)...");
}

void loop() {
  static uint8_t lastRawMask = 0xFF;
  static uint8_t stableMask  = 0xFF;
  static uint32_t lastChangeMs = 0;

  const uint8_t rawMask = readButtonsMask();
  const uint32_t now = millis();

  if (rawMask != lastRawMask) {
    lastRawMask = rawMask;
    lastChangeMs = now;
  }

  if ((uint32_t)(now - lastChangeMs) >= DEBOUNCE_MS && rawMask != stableMask) {
    stableMask = rawMask;
    applyButtonState(stableMask);
  }

  delay(POLL_MS);
}
