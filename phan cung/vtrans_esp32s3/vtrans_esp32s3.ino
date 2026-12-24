#include <Arduino.h>
#include <Preferences.h>
#include <WiFi.h>
#include <esp_heap_caps.h>

#include "audio_io.h"
#include "config.h"
#include "pins.h"
#include "status_led.h"
#include "vtrans_client.h"

namespace {

struct DebouncedButton {
  int8_t pin = -1;
  bool lastRaw = true;
  bool stableState = true;
  uint32_t lastChangeMs = 0;

  void begin(int8_t gpioPin) {
    pin = gpioPin;
    pinMode(pin, INPUT_PULLUP);
    lastRaw = digitalRead(pin) == HIGH;
    stableState = lastRaw;
    lastChangeMs = millis();
  }

  // Tra ve true 1 lan duy nhat moi khi nut duoc nhan xuong (active-LOW).
  bool pressed(uint32_t nowMs) {
    if (pin < 0) return false;
    const bool raw = digitalRead(pin) == HIGH;
    if (raw != lastRaw) {
      lastRaw = raw;
      lastChangeMs = nowMs;
    }
    if ((nowMs - lastChangeMs) >= vtrans_cfg::BTN_DEBOUNCE_MS && raw != stableState) {
      stableState = raw;
      if (!stableState) {
        return true;
      }
    }
    return false;
  }
};

Preferences g_prefs;
vtrans_audio::MicI2S g_mic;
vtrans_audio::SpeakerI2S g_speaker;
vtrans_led::StatusLed g_led;

DebouncedButton g_btnVolUp;
DebouncedButton g_btnVolDown;
DebouncedButton g_btnWifi;
DebouncedButton g_btnMeeting;

String g_wifiSsid;
String g_wifiPass;
String g_serverUrl;
String g_deviceToken;
uint8_t g_volumePercent = vtrans_cfg::VOLUME_DEFAULT_PERCENT;

uint8_t* g_wavBuffer = nullptr;
int16_t* g_pcmSamples = nullptr;
size_t g_recordedSamples = 0;

int16_t g_prerollRing[vtrans_cfg::PREROLL_FRAMES][vtrans_cfg::FRAME_SAMPLES]{};
size_t g_prerollHead = 0;
size_t g_prerollCount = 0;

vtrans_led::DeviceState g_state = vtrans_led::DeviceState::WifiSearching;
bool g_micOk = false;
bool g_speakerOk = false;
bool g_serverOk = false;
bool g_wifiSearching = false;
uint32_t g_wifiSearchStartMs = 0;

float g_noiseFloor = vtrans_cfg::NOISE_FLOOR_INIT;
uint8_t g_aboveCount = 0;
uint32_t g_speechStartMs = 0;
uint32_t g_lastSpeechMs = 0;
uint32_t g_lastWifiAttemptMs = 0;
uint32_t g_lastHealthCheckMs = 0;
String g_serialLine;

bool isConfigured() {
  return !g_wifiSsid.isEmpty() &&
         !g_serverUrl.isEmpty() &&
         !g_deviceToken.isEmpty();
}

void loadConfig() {
  g_prefs.begin("vtrans", false);
  g_wifiSsid = g_prefs.getString("ssid", WIFI_SSID_DEFAULT);
  g_wifiPass = g_prefs.getString("pass", WIFI_PASS_DEFAULT);
  g_serverUrl = g_prefs.getString("server", VTRANS_SERVER_URL_DEFAULT);
  g_deviceToken = g_prefs.getString("token", VTRANS_DEVICE_TOKEN_DEFAULT);
  g_volumePercent = g_prefs.getUChar("vol", vtrans_cfg::VOLUME_DEFAULT_PERCENT);
  if (g_volumePercent > 100U) g_volumePercent = 100U;

  g_wifiSsid.trim();
  g_serverUrl = vtrans_http::normalizeBaseUrl(g_serverUrl);
  g_deviceToken.trim();
}

void saveConfig() {
  g_prefs.putString("ssid", g_wifiSsid);
  g_prefs.putString("pass", g_wifiPass);
  g_prefs.putString("server", g_serverUrl);
  g_prefs.putString("token", g_deviceToken);
  g_prefs.putUChar("vol", g_volumePercent);
}

void setVolumeAndPersist(int newVol, bool playFeedback, bool upDirection) {
  if (newVol < 0) newVol = 0;
  if (newVol > 100) newVol = 100;
  g_volumePercent = static_cast<uint8_t>(newVol);
  g_speaker.setVolume(g_volumePercent);
  g_prefs.putUChar("vol", g_volumePercent);
  Serial.printf("[Audio] Am luong: %u%%\n", static_cast<unsigned>(g_volumePercent));
  if (playFeedback && g_speakerOk) {
    g_speaker.chimeVolume(upDirection);
  }
}

void startWifiSearch(bool playChime) {
  if (g_wifiSsid.isEmpty()) {
    g_wifiSearching = false;
    g_state = vtrans_led::DeviceState::Unconfigured;
    Serial.println("[WiFi] Chua co SSID. Dung Serial: set wifi <ssid> <pass>");
    if (playChime && g_speakerOk) g_speaker.chimeError();
    return;
  }

  g_recordedSamples = 0;
  g_aboveCount = 0;
  g_serverOk = false;
  g_wifiSearching = true;
  g_wifiSearchStartMs = millis();
  g_lastWifiAttemptMs = g_wifiSearchStartMs;
  g_state = vtrans_led::DeviceState::WifiSearching;
  g_led.update(g_state, g_wifiSearchStartMs);

  Serial.printf("[WiFi] Dang tim va ket noi mang '%s' (den RGB nhap nhay)...\n", g_wifiSsid.c_str());
  if (playChime && g_speakerOk) g_speaker.chimeWifiSearch();

  WiFi.mode(WIFI_STA);
  WiFi.setSleep(false);
  WiFi.disconnect(false);
  WiFi.begin(g_wifiSsid.c_str(), g_wifiPass.c_str());
}

void refreshHealth(bool chimeOnReady = false) {
  if (WiFi.status() != WL_CONNECTED || g_serverUrl.isEmpty()) {
    g_serverOk = false;
    return;
  }
  String summary;
  const bool ok = vtrans_http::checkHealth(g_serverUrl, summary);
  g_serverOk = ok;
  g_lastHealthCheckMs = millis();
  Serial.printf("[Health] %s -> %s\n", ok ? "OK" : "FAIL", summary.c_str());

  if (ok && !isConfigured()) {
    g_state = vtrans_led::DeviceState::Unconfigured;
  } else if (ok) {
    g_state = vtrans_led::DeviceState::Idle;  // Den RGB sang xanh la DUNG IM
    Serial.println("[WiFi] Ket noi on dinh -> den RGB dung im (san sang).");
    if (chimeOnReady && g_speakerOk) g_speaker.chimeOk();
  } else {
    g_state = vtrans_led::DeviceState::Error;
    if (chimeOnReady && g_speakerOk) g_speaker.chimeError();
  }
}

void printHelp() {
  Serial.println("\n=== Lenh Serial VTrans ESP32-S3 (Khong man hinh - Go 3) ===");
  Serial.println("  help                          - Hien huong dan");
  Serial.println("  status                        - Xem trang thai va cau hinh");
  Serial.println("  set wifi <ssid> <pass>        - Luu Wi-Fi vao NVS va ket noi");
  Serial.println("  set server <http://ip:8000>   - Luu URL FastAPI server");
  Serial.println("  set token <vtd_token>         - Luu X-Device-Token");
  Serial.println("  wifi-connect                  - Tim/ket noi lai Wi-Fi (nhu nhan nut Wi-Fi)");
  Serial.println("  new-meeting                   - Tao cuoc hop moi (nhu nhan nut Tao cuoc hop)");
  Serial.println("  vol <0-100>                   - Dat am luong loa (%)");
  Serial.println("  health                        - Kiem tra GET /healthz");
  Serial.println("  test-speaker                  - Phat am bao kiem tra loa I2S");
  Serial.println("  test-mic                      - Doc 1 khung micro va in RMS");
  Serial.println("  reboot                        - Khoi dong lai ESP32-S3");
}

String maskSecret(const String& secret) {
  if (secret.isEmpty()) return "(trong)";
  if (secret.length() <= 6) return "***";
  return secret.substring(0, 4) + "..." + secret.substring(secret.length() - 2);
}

void printStatus() {
  Serial.println("\n=== Trang thai thiet bi ===");
  Serial.printf("PSRAM free  : %u bytes\n", static_cast<unsigned>(ESP.getFreePsram()));
  Serial.printf("Mic I2S0    : %s (BCLK=%d, WS=%d, DIN=%d)\n",
                g_micOk ? "OK" : "LOI", PIN_I2S_MIC_BCLK, PIN_I2S_MIC_WS, PIN_I2S_MIC_DIN);
  Serial.printf("Loa I2S1    : %s (BCLK=%d, WS=%d, DOUT=%d, Vol=%u%%)\n",
                g_speakerOk ? "OK" : "LOI", PIN_I2S_SPK_BCLK, PIN_I2S_SPK_WS, PIN_I2S_SPK_DOUT,
                static_cast<unsigned>(g_volumePercent));
  Serial.printf("Nut bam     : VOL+=%d, VOL-=%d (trai) | WIFI=%d (phai) | MEETING=%d, RGB=%d (tren)\n",
                PIN_BTN_VOL_UP, PIN_BTN_VOL_DOWN, PIN_BTN_WIFI, PIN_BTN_MEETING, PIN_STATUS_RGB_LED);
  Serial.printf("USB (COM10) : D-=%d, D+=%d\n", PIN_USB_DM, PIN_USB_DP);
  Serial.printf("Wi-Fi SSID  : %s (%s)\n",
                g_wifiSsid.isEmpty() ? "(trong)" : g_wifiSsid.c_str(),
                WiFi.status() == WL_CONNECTED ? WiFi.localIP().toString().c_str()
                                              : (g_wifiSearching ? "dang tim mang..." : "chua ket noi"));
  Serial.printf("Server URL  : %s (%s)\n",
                g_serverUrl.isEmpty() ? "(trong)" : g_serverUrl.c_str(),
                g_serverOk ? "OK" : "chua kiem tra/loi");
  Serial.printf("Device Token: %s\n", maskSecret(g_deviceToken).c_str());
}

void pushPrerollFrame(const int16_t* frame) {
  memcpy(
      g_prerollRing[g_prerollHead],
      frame,
      vtrans_cfg::FRAME_SAMPLES * sizeof(int16_t));
  g_prerollHead = (g_prerollHead + 1U) % vtrans_cfg::PREROLL_FRAMES;
  if (g_prerollCount < vtrans_cfg::PREROLL_FRAMES) {
    ++g_prerollCount;
  }
}

void startRecordingWithPreroll(const int16_t* currentFrame) {
  g_recordedSamples = 0;
  if (g_pcmSamples == nullptr) return;

  const size_t startIdx =
      (g_prerollHead + vtrans_cfg::PREROLL_FRAMES - g_prerollCount) %
      vtrans_cfg::PREROLL_FRAMES;
  for (size_t i = 0; i < g_prerollCount; ++i) {
    const size_t idx = (startIdx + i) % vtrans_cfg::PREROLL_FRAMES;
    if (g_recordedSamples + vtrans_cfg::FRAME_SAMPLES <= vtrans_cfg::MAX_RECORD_SAMPLES) {
      memcpy(
          g_pcmSamples + g_recordedSamples,
          g_prerollRing[idx],
          vtrans_cfg::FRAME_SAMPLES * sizeof(int16_t));
      g_recordedSamples += vtrans_cfg::FRAME_SAMPLES;
    }
  }
  if (g_recordedSamples + vtrans_cfg::FRAME_SAMPLES <= vtrans_cfg::MAX_RECORD_SAMPLES) {
    memcpy(
        g_pcmSamples + g_recordedSamples,
        currentFrame,
        vtrans_cfg::FRAME_SAMPLES * sizeof(int16_t));
    g_recordedSamples += vtrans_cfg::FRAME_SAMPLES;
  }
  g_prerollCount = 0;
  g_prerollHead = 0;
  g_speechStartMs = millis();
  g_lastSpeechMs = millis();
  g_state = vtrans_led::DeviceState::Recording;
  g_led.update(g_state, g_speechStartMs);
  if (g_speakerOk) g_speaker.chimeStart();
  Serial.println("[VAD] Bat dau thu am...");
}

void handleSerialCommand(String line) {
  line.trim();
  if (line.isEmpty()) return;

  if (line == "help") {
    printHelp();
  } else if (line == "status") {
    printStatus();
  } else if (line == "health") {
    refreshHealth(true);
  } else if (line == "wifi-connect") {
    startWifiSearch(true);
  } else if (line == "new-meeting") {
    if (WiFi.status() != WL_CONNECTED || !isConfigured()) {
      Serial.println("[Meeting] Chua ket noi Wi-Fi hoac thieu cau hinh.");
      if (g_speakerOk) g_speaker.chimeError();
    } else {
      g_recordedSamples = 0;
      g_aboveCount = 0;
      g_state = vtrans_led::DeviceState::Uploading;
      g_led.update(g_state, millis());
      const vtrans_http::SessionResponse resp =
          vtrans_http::createMeetingSession(g_serverUrl, g_deviceToken);
      if (resp.ok) {
        g_serverOk = true;
        g_state = vtrans_led::DeviceState::Idle;
        Serial.printf("[Meeting] Da tao cuoc hop moi: %s\n", resp.sessionId.c_str());
        if (g_speakerOk) g_speaker.chimeMeetingCreated();
      } else {
        g_state = g_serverOk ? vtrans_led::DeviceState::Idle : vtrans_led::DeviceState::Error;
        Serial.printf("[Meeting] Loi tao cuoc hop (HTTP %d): %s\n",
                      resp.httpCode, resp.errorDetail.c_str());
        if (g_speakerOk) g_speaker.chimeError();
      }
    }
  } else if (line.startsWith("vol ")) {
    const int v = line.substring(4).toInt();
    setVolumeAndPersist(v, true, v >= static_cast<int>(g_volumePercent));
  } else if (line == "test-speaker") {
    if (g_speakerOk) {
      g_speaker.chimeOk();
      Serial.println("[Test] Da phat am bao qua I2S loa.");
    } else {
      Serial.println("[Test] Loa I2S chua khoi tao.");
    }
  } else if (line == "test-mic") {
    int16_t frame[vtrans_cfg::FRAME_SAMPLES];
    float rms = 0.0f;
    if (g_micOk && g_mic.readMonoFrame(frame, vtrans_cfg::FRAME_SAMPLES, rms)) {
      Serial.printf("[Test] Mic RMS=%.1f (noiseFloor=%.1f)\n", rms, g_noiseFloor);
    } else {
      Serial.println("[Test] Loi doc micro I2S.");
    }
  } else if (line == "reboot") {
    Serial.println("Dang khoi dong lai...");
    delay(100);
    ESP.restart();
  } else if (line.startsWith("set wifi ")) {
    const String rest = line.substring(9);
    const int sep = rest.indexOf(' ');
    if (sep <= 0) {
      Serial.println("Cu phap: set wifi <ssid> <password>");
      return;
    }
    g_wifiSsid = rest.substring(0, sep);
    g_wifiPass = rest.substring(sep + 1);
    g_wifiSsid.trim();
    saveConfig();
    Serial.printf("Da luu Wi-Fi '%s'.\n", g_wifiSsid.c_str());
    startWifiSearch(true);
  } else if (line.startsWith("set server ")) {
    g_serverUrl = vtrans_http::normalizeBaseUrl(line.substring(11));
    saveConfig();
    Serial.printf("Da luu Server URL: %s\n", g_serverUrl.c_str());
    refreshHealth(true);
  } else if (line.startsWith("set token ")) {
    g_deviceToken = line.substring(10);
    g_deviceToken.trim();
    saveConfig();
    Serial.printf("Da luu Device Token: %s\n", maskSecret(g_deviceToken).c_str());
    if (isConfigured()) {
      refreshHealth(true);
    }
  } else {
    Serial.println("Lenh khong hop le. Go 'help' de xem danh sach lenh.");
  }
}

void pollSerial() {
  while (Serial.available() > 0) {
    const char ch = static_cast<char>(Serial.read());
    if (ch == '\r') continue;
    if (ch == '\n') {
      handleSerialCommand(g_serialLine);
      g_serialLine = "";
    } else if (g_serialLine.length() < 256) {
      g_serialLine += ch;
    }
  }
}

void pollButtons(uint32_t nowMs) {
  if (g_btnVolUp.pressed(nowMs)) {
    setVolumeAndPersist(
        static_cast<int>(g_volumePercent) + vtrans_cfg::VOLUME_STEP_PERCENT,
        true,
        true);
  }
  if (g_btnVolDown.pressed(nowMs)) {
    setVolumeAndPersist(
        static_cast<int>(g_volumePercent) - vtrans_cfg::VOLUME_STEP_PERCENT,
        true,
        false);
  }
  if (g_btnWifi.pressed(nowMs)) {
    // Nhan 1 lan: den RGB nhap nhay tim/ket noi lai mang Wi-Fi
    startWifiSearch(true);
  }
  if (g_btnMeeting.pressed(nowMs)) {
    // Nhan nut mat tren: tao cuoc hop / phien trao doi moi
    handleSerialCommand("new-meeting");
  }
}

void finalizeAndUploadRecording() {
  const uint32_t speechDurationMs =
      (g_recordedSamples * 1000UL) / vtrans_cfg::MIC_SAMPLE_RATE;

  if (speechDurationMs < vtrans_cfg::MIN_SPEECH_MS) {
    Serial.printf("[VAD] Bo qua doan ngan (%lu ms)\n",
                  static_cast<unsigned long>(speechDurationMs));
    g_recordedSamples = 0;
    g_state = vtrans_led::DeviceState::Idle;
    return;
  }

  vtrans_audio::writePcm16MonoHeader(
      g_wavBuffer,
      static_cast<uint32_t>(g_recordedSamples),
      vtrans_cfg::MIC_SAMPLE_RATE);
  const size_t totalBytes =
      vtrans_cfg::WAV_HEADER_SIZE + g_recordedSamples * sizeof(int16_t);

  g_state = vtrans_led::DeviceState::Uploading;
  g_led.update(g_state, millis());

  Serial.printf("[Upload] POST %s/v1/turns (%u bytes, %.2fs)\n",
                g_serverUrl.c_str(),
                static_cast<unsigned>(totalBytes),
                static_cast<float>(speechDurationMs) / 1000.0f);

  const vtrans_http::TurnResponse resp = vtrans_http::uploadWavTurn(
      g_serverUrl, g_deviceToken, g_wavBuffer, totalBytes);
  g_recordedSamples = 0;

  if (resp.httpCode == 200 && resp.status == "ok") {
    g_serverOk = true;
    g_state = vtrans_led::DeviceState::Idle;
    if (g_speakerOk) g_speaker.chimeOk();
    Serial.printf("[Turn #%d] %s (%s -> %s) %dms\n  ASR: %s\n  MT : %s\n",
                  resp.idx,
                  resp.speaker.c_str(),
                  resp.srcLang.c_str(),
                  resp.tgtLang.c_str(),
                  resp.tTotalMs,
                  resp.asrText.c_str(),
                  resp.translation.c_str());
  } else if (resp.httpCode == 200) {
    g_serverOk = true;
    g_state = vtrans_led::DeviceState::Idle;
    Serial.printf("[Turn] status=%s detail=%s\n",
                  resp.status.c_str(), resp.errorDetail.c_str());
  } else {
    g_serverOk = (resp.httpCode > 0);
    g_state = vtrans_led::DeviceState::Error;
    if (g_speakerOk) g_speaker.chimeError();
    Serial.printf("[Upload Error] HTTP %d: %s\n",
                  resp.httpCode, resp.errorDetail.c_str());
  }
}

}  // namespace

void setup() {
  Serial.begin(vtrans_cfg::SERIAL_BAUD);
  delay(200);
  Serial.println("\n[Vi - En Translate] Khoi dong ESP32-S3 (Khong man hinh - Go 3)...");

  loadConfig();
  g_led.begin();
  g_btnVolUp.begin(PIN_BTN_VOL_UP);
  g_btnVolDown.begin(PIN_BTN_VOL_DOWN);
  g_btnWifi.begin(PIN_BTN_WIFI);
  g_btnMeeting.begin(PIN_BTN_MEETING);

  if (!psramFound()) {
    g_state = vtrans_led::DeviceState::Error;
    Serial.println("[LOI] Khong tim thay PSRAM! Hay bat OPI PSRAM trong Tools.");
    return;
  }

  g_wavBuffer = static_cast<uint8_t*>(ps_malloc(vtrans_cfg::MAX_WAV_BYTES));
  if (g_wavBuffer == nullptr) {
    g_state = vtrans_led::DeviceState::Error;
    Serial.println("[LOI] Cap phat bo nho WAV trong PSRAM that bai.");
    return;
  }
  g_pcmSamples = reinterpret_cast<int16_t*>(g_wavBuffer + vtrans_cfg::WAV_HEADER_SIZE);

  g_speaker.setVolume(g_volumePercent);
  g_speakerOk = g_speaker.begin();
  g_micOk = g_mic.begin();
  if (!g_micOk || !g_speakerOk) {
    g_state = vtrans_led::DeviceState::Error;
    Serial.printf("[LOI I2S] mic=%d speaker=%d\n", g_micOk, g_speakerOk);
    return;
  }

  g_speaker.chimeBoot();
  printHelp();

  if (!isConfigured()) {
    g_state = vtrans_led::DeviceState::Unconfigured;
    Serial.println("[Config] Thiet bi chua du cau hinh Wi-Fi / Server / Token.");
    return;
  }

  startWifiSearch(false);
}

void loop() {
  const uint32_t now = millis();
  pollSerial();
  pollButtons(now);
  g_led.update(g_state, now);

  if (!g_micOk || g_wavBuffer == nullptr) {
    delay(25);
    return;
  }

  // Xu ly trang thai dang tim/ket noi Wi-Fi (non-blocking de LED nhap nhay muot)
  if (g_wifiSearching) {
    if (WiFi.status() == WL_CONNECTED) {
      g_wifiSearching = false;
      Serial.printf("[WiFi] Da ket noi: %s\n", WiFi.localIP().toString().c_str());
      refreshHealth(true);
      g_led.update(g_state, millis());
    } else if ((now - g_wifiSearchStartMs) >= vtrans_cfg::WIFI_CONNECT_WAIT_MS) {
      g_wifiSearching = false;
      g_state = vtrans_led::DeviceState::Error;
      Serial.println("[WiFi] Het thoi gian tim mang. Nhan nut Wi-Fi de thu lai.");
      if (g_speakerOk) g_speaker.chimeError();
    }
    delay(20);
    return;
  }

  if (!isConfigured()) {
    g_state = vtrans_led::DeviceState::Unconfigured;
    delay(25);
    return;
  }

  // Tu dong ket noi lai khi mat mang trong luc dang ranh
  if (g_state != vtrans_led::DeviceState::Recording) {
    if (WiFi.status() != WL_CONNECTED) {
      g_serverOk = false;
      if (now - g_lastWifiAttemptMs >= vtrans_cfg::WIFI_RETRY_INTERVAL_MS) {
        startWifiSearch(false);
      } else {
        g_state = vtrans_led::DeviceState::Error;
      }
      delay(25);
      return;
    }
    if (!g_serverOk && now - g_lastHealthCheckMs >= vtrans_cfg::HEALTH_RETRY_INTERVAL_MS) {
      refreshHealth(true);
    }
  }

  int16_t frame[vtrans_cfg::FRAME_SAMPLES];
  float rms = 0.0f;
  if (!g_mic.readMonoFrame(frame, vtrans_cfg::FRAME_SAMPLES, rms)) {
    delay(5);
    return;
  }

  const float threshold =
      max(vtrans_cfg::VAD_MIN_RMS, g_noiseFloor * vtrans_cfg::VAD_TRIGGER_MULT);
  const bool isSpeech = rms >= threshold;

  if (g_state == vtrans_led::DeviceState::Recording) {
    if (g_recordedSamples + vtrans_cfg::FRAME_SAMPLES <= vtrans_cfg::MAX_RECORD_SAMPLES) {
      memcpy(
          g_pcmSamples + g_recordedSamples,
          frame,
          vtrans_cfg::FRAME_SAMPLES * sizeof(int16_t));
      g_recordedSamples += vtrans_cfg::FRAME_SAMPLES;
    }
    if (isSpeech) {
      g_lastSpeechMs = now;
    }

    const bool maxReached =
        g_recordedSamples + vtrans_cfg::FRAME_SAMPLES > vtrans_cfg::MAX_RECORD_SAMPLES;
    const bool silenceTimedOut = (now - g_lastSpeechMs) >= vtrans_cfg::VAD_HANGOVER_MS;

    if (maxReached || silenceTimedOut) {
      finalizeAndUploadRecording();
    }
    return;
  }

  // Trang thai cho (Idle / Error sau khi da co Wi-Fi)
  pushPrerollFrame(frame);
  if (!isSpeech) {
    g_noiseFloor =
        (1.0f - vtrans_cfg::NOISE_FLOOR_ALPHA) * g_noiseFloor +
        vtrans_cfg::NOISE_FLOOR_ALPHA * rms;
    g_aboveCount = 0;
  } else {
    ++g_aboveCount;
  }

  if (g_aboveCount >= vtrans_cfg::VAD_START_FRAMES &&
      WiFi.status() == WL_CONNECTED &&
      g_serverOk) {
    g_aboveCount = 0;
    startRecordingWithPreroll(frame);
  }
}
