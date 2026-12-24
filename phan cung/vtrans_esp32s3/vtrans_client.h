#pragma once

#include <Arduino.h>
#include <ArduinoJson.h>
#include <HTTPClient.h>
#include <WiFiClient.h>
#include <WiFiClientSecure.h>

#include "config.h"

namespace vtrans_http {

struct TurnResponse {
  int httpCode = -1;
  String type;
  String status;
  int idx = 0;
  String speaker;
  String role;
  String srcLang;
  String tgtLang;
  String asrText;
  String translation;
  int tTotalMs = 0;
  float enrollSeconds = 0.0f;
  String errorDetail;
};

inline String normalizeBaseUrl(const String& raw) {
  String out = raw;
  out.trim();
  while (out.endsWith("/")) {
    out.remove(out.length() - 1);
  }
  return out;
}

inline bool beginHttp(
    HTTPClient& http,
    WiFiClient& plainClient,
    WiFiClientSecure& tlsClient,
    const String& fullUrl) {
  http.setConnectTimeout(vtrans_cfg::HTTP_CONNECT_TIMEOUT_MS);
  http.setTimeout(vtrans_cfg::HTTP_RESPONSE_TIMEOUT_MS);
  if (fullUrl.startsWith("https://")) {
    // Ho tro server noi bo/self-signed HTTPS trong do an khi URL dung https://.
    tlsClient.setInsecure();
    return http.begin(tlsClient, fullUrl);
  }
  return http.begin(plainClient, fullUrl);
}

inline bool checkHealth(const String& serverUrl, String& summaryOut) {
  const String base = normalizeBaseUrl(serverUrl);
  if (base.isEmpty()) {
    summaryOut = "Thieu URL server";
    return false;
  }

  WiFiClient plainClient;
  WiFiClientSecure tlsClient;
  HTTPClient http;
  const String url = base + "/healthz";
  if (!beginHttp(http, plainClient, tlsClient, url)) {
    summaryOut = "Khong mo duoc HTTP";
    return false;
  }

  const int code = http.GET();
  const String body = http.getString();
  http.end();

  if (code != 200) {
    summaryOut = "HTTP " + String(code);
    return false;
  }

  JsonDocument doc;
  const DeserializationError err = deserializeJson(doc, body);
  if (err) {
    summaryOut = "JSON khong hop le";
    return false;
  }

  const bool ok = doc["ok"] | false;
  const String vad = doc["vad"] | "";
  summaryOut = String("ok=") + (ok ? "true" : "false") + " vad=" + vad;
  return ok;
}

struct SessionResponse {
  int httpCode = -1;
  bool ok = false;
  String sessionId;
  String errorDetail;
};

inline SessionResponse createMeetingSession(
    const String& serverUrl,
    const String& deviceToken,
    const String& title = "Cuoc hop VTrans") {
  SessionResponse res;
  const String base = normalizeBaseUrl(serverUrl);
  if (base.isEmpty() || deviceToken.isEmpty()) {
    res.errorDetail = "Thieu URL server hoac device token";
    return res;
  }

  WiFiClient plainClient;
  WiFiClientSecure tlsClient;
  HTTPClient http;
  const String url = base + "/v1/device/sessions";
  if (!beginHttp(http, plainClient, tlsClient, url)) {
    res.errorDetail = "Khong ket noi duoc toi server";
    return res;
  }

  http.addHeader("Content-Type", "application/json");
  http.addHeader("X-Device-Token", deviceToken);

  JsonDocument reqDoc;
  reqDoc["title"] = title;
  String payload;
  serializeJson(reqDoc, payload);

  res.httpCode = http.POST(payload);
  const String body = http.getString();
  http.end();

  if (res.httpCode <= 0) {
    res.errorDetail = HTTPClient::errorToString(res.httpCode);
    return res;
  }

  JsonDocument doc;
  const DeserializationError err = deserializeJson(doc, body);
  if (res.httpCode == 200 || res.httpCode == 201) {
    res.ok = true;
    if (!err) {
      res.sessionId = doc["session_id"] | (doc["id"] | "");
    }
    return res;
  }

  const String fallback = "HTTP " + String(res.httpCode);
  res.errorDetail = err ? fallback : (doc["detail"] | fallback);
  return res;
}

inline TurnResponse uploadWavTurn(
    const String& serverUrl,
    const String& deviceToken,
    uint8_t* wavData,
    size_t wavLen) {
  TurnResponse res;
  const String base = normalizeBaseUrl(serverUrl);
  if (base.isEmpty() || deviceToken.isEmpty() || wavData == nullptr || wavLen <= 44) {
    res.status = "config_error";
    res.errorDetail = "Thieu cau hinh hoac du lieu audio";
    return res;
  }

  WiFiClient plainClient;
  WiFiClientSecure tlsClient;
  HTTPClient http;
  const String url = base + "/v1/turns";
  if (!beginHttp(http, plainClient, tlsClient, url)) {
    res.status = "connect_error";
    res.errorDetail = "Khong ket noi duoc toi server";
    return res;
  }

  http.addHeader("Content-Type", "audio/wav");
  http.addHeader("X-Device-Token", deviceToken);

  res.httpCode = http.POST(wavData, wavLen);
  const String body = http.getString();
  http.end();

  if (res.httpCode <= 0) {
    res.status = "http_error";
    res.errorDetail = HTTPClient::errorToString(res.httpCode);
    return res;
  }

  JsonDocument doc;
  const DeserializationError err = deserializeJson(doc, body);
  if (err) {
    res.status = "json_error";
    res.errorDetail = "Phan hoi server khong phai JSON";
    return res;
  }

  if (res.httpCode != 200) {
    res.status = "server_error";
    const String fallback = "HTTP " + String(res.httpCode);
    res.errorDetail = doc["detail"] | fallback;
    return res;
  }

  res.type = doc["type"] | "turn";
  res.status = doc["status"] | "ok";
  res.idx = doc["idx"] | 0;
  res.speaker = doc["speaker"] | "";
  res.role = doc["role"] | "";
  res.srcLang = doc["src_lang"] | "";
  res.tgtLang = doc["tgt_lang"] | "";
  res.asrText = doc["asr_text"] | "";
  res.translation = doc["translation"] | "";
  res.tTotalMs = doc["t_total_ms"] | 0;
  res.enrollSeconds = doc["enroll_seconds"] | 0.0f;
  res.errorDetail = doc["error"] | "";
  return res;
}

}  // namespace vtrans_http
