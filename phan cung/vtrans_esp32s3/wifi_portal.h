#pragma once

#include <Arduino.h>
#include <ArduinoJson.h>
#include <DNSServer.h>
#include <WebServer.h>
#include <WiFi.h>
#include <algorithm>
#include <vector>

#include "config.h"

namespace vtrans_portal {

constexpr uint8_t DNS_PORT = 53;
constexpr uint16_t HTTP_PORT = 80;
constexpr uint32_t PORTAL_CONNECT_TIMEOUT_MS = 12000;
constexpr uint32_t PORTAL_STOP_DELAY_MS = 1500;
constexpr size_t MAX_SCAN_RESULTS = 20;

const char kPortalHtml[] PROGMEM = R"rawliteral(<!DOCTYPE html>
<html lang="vi">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>VTrans Go 3 · Cai dat Wi-Fi</title>
<style>
:root{--bg:#EEF1F6;--card:#FFFFFF;--ink:#14181F;--muted:#525C6B;--primary:#005CE6;--primary-hover:#0049B8;--border:#D6DFEC;--ok:#0E6B4E;--ok-bg:#E6F6F0;--err:#B3261E;--err-bg:#FCECEB;--chip:#F4F7FC}
@media(prefers-color-scheme:dark){:root{--bg:#12151C;--card:#1C212B;--ink:#F0F2F5;--muted:#A8B2C1;--primary:#5EA2FF;--primary-hover:#7FB6FF;--border:#2F3747;--ok:#4ADE80;--ok-bg:#142D23;--err:#FCA5A5;--err-bg:#331A1A;--chip:#252C3A}}
*{box-sizing:border-box}
body{margin:0;padding:16px;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif;background:var(--bg);color:var(--ink);min-height:100vh;display:flex;align-items:flex-start;justify-content:center}
.wrap{width:100%;max-width:440px;background:var(--card);border:1px solid var(--border);border-radius:18px;padding:20px;box-shadow:0 12px 32px rgba(15,23,42,.08)}
.head{display:flex;align-items:center;gap:12px;margin-bottom:14px}
.badge{width:44px;height:44px;border-radius:12px;background:var(--primary);color:#fff;display:flex;align-items:center;justify-content:center;flex-shrink:0}
h1{font-size:18px;margin:0;font-weight:700}
.sub{font-size:13px;color:var(--muted);margin:2px 0 0}
.row{display:flex;align-items:center;justify-content:space-between;gap:8px;margin:14px 0 8px}
.lbl{font-size:13px;font-weight:600;color:var(--ink)}
.btn{min-height:44px;padding:0 14px;border-radius:12px;border:1px solid var(--border);background:var(--chip);color:var(--ink);font-size:14px;font-weight:600;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:6px}
.btn-primary{width:100%;background:var(--primary);border-color:var(--primary);color:#fff;margin-top:14px;min-height:48px}
.btn-primary:hover:not(:disabled){background:var(--primary-hover)}
.btn:disabled{opacity:.6;cursor:not-allowed}
.btn:focus-visible,input:focus-visible,.net:focus-visible,summary:focus-visible{outline:2px solid var(--primary);outline-offset:2px}
.nets{display:flex;flex-direction:column;gap:6px;max-height:210px;overflow-y:auto;margin-bottom:12px}
.net{width:100%;min-height:46px;padding:8px 12px;border-radius:12px;border:1px solid var(--border);background:var(--chip);color:var(--ink);display:flex;align-items:center;justify-content:space-between;gap:8px;cursor:pointer;text-align:left;font-size:14px}
.net.sel{border-color:var(--primary);box-shadow:0 0 0 1px var(--primary)}
.net-name{font-weight:600;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.net-meta{font-size:12px;color:var(--muted);display:flex;align-items:center;gap:6px;flex-shrink:0}
.field{margin-bottom:12px}
input[type=text],input[type=password],input[type=url]{width:100%;min-height:46px;padding:10px 12px;border-radius:12px;border:1px solid var(--border);background:var(--bg);color:var(--ink);font-size:15px}
.pw-wrap{position:relative}
.pw-wrap input{padding-right:48px}
.pw-toggle{position:absolute;right:4px;top:1px;width:44px;height:44px;border:0;background:transparent;color:var(--muted);cursor:pointer;display:flex;align-items:center;justify-content:center}
details{margin:10px 0 4px;border:1px solid var(--border);border-radius:12px;padding:10px 12px;background:var(--chip)}
summary{font-size:13px;font-weight:600;cursor:pointer;min-height:28px;display:flex;align-items:center}
.hint{font-size:12px;color:var(--muted);margin:6px 0 0;line-height:1.4}
.msg{margin-top:12px;padding:12px;border-radius:12px;font-size:13px;line-height:1.45;display:none}
.msg.ok{display:block;background:var(--ok-bg);color:var(--ok)}
.msg.err{display:block;background:var(--err-bg);color:var(--err)}
.msg.info{display:block;background:var(--chip);color:var(--ink)}
@media(prefers-reduced-motion:reduce){*{transition:none!important;animation:none!important}}
</style>
</head>
<body>
<main class="wrap">
  <div class="head">
    <div class="badge" aria-hidden="true">
      <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.55a11 11 0 0 1 14.08 0"/><path d="M1.42 9a16 16 0 0 1 21.16 0"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><line x1="12" y1="20" x2="12.01" y2="20"/></svg>
    </div>
    <div>
      <h1>VTrans Go 3</h1>
      <p class="sub" id="sub">Cau hinh Wi-Fi 2.4 GHz cho thiet bi</p>
    </div>
  </div>

  <div class="row">
    <span class="lbl">Mang Wi-Fi xung quanh (2.4 GHz)</span>
    <button type="button" class="btn" id="btnScan">Quet lai</button>
  </div>
  <div class="nets" id="nets" role="listbox" aria-label="Danh sach mang Wi-Fi"></div>

  <form id="f" autocomplete="off">
    <div class="field">
      <label class="lbl" for="ssid">Ten Wi-Fi (SSID)</label>
      <input id="ssid" name="ssid" type="text" required placeholder="Chon o tren hoac tu nhap">
    </div>
    <div class="field">
      <label class="lbl" for="pw">Mat khau Wi-Fi</label>
      <div class="pw-wrap">
        <input id="pw" name="password" type="password" placeholder="De trong neu mang mo">
        <button type="button" class="pw-toggle" id="btnEye" aria-label="Hien mat khau">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg>
        </button>
      </div>
    </div>

    <details>
      <summary>Tuy chon nang cao (Server &amp; Token)</summary>
      <div class="field" style="margin-top:10px">
        <label class="lbl" for="srv">URL may chu FastAPI</label>
        <input id="srv" name="server_url" type="url" placeholder="http://192.168.1.100:8000">
      </div>
      <div class="field" style="margin-bottom:4px">
        <label class="lbl" for="tok">Device Token (de trong de giu token cu)</label>
        <input id="tok" name="token" type="text" placeholder="vtd_...">
        <p class="hint" id="tokHint"></p>
      </div>
    </details>

    <button type="submit" class="btn btn-primary" id="btnGo">Ket noi thiet bi</button>
  </form>

  <div id="msg" class="msg" role="status" aria-live="polite"></div>
  <p class="hint">ESP32-S3 chi ho tro Wi-Fi 2.4 GHz. Khi ket noi xong, den RGB se chuyen sang xanh la dung im va mang cai dat nay tu dong dong.</p>
</main>
<script>
const $ = id => document.getElementById(id);
function showMsg(text, kind) {
  const m = $('msg');
  m.textContent = text;
  m.className = 'msg ' + kind;
}
function lockSvg() {
  const s = document.createElementNS('http://www.w3.org/2000/svg','svg');
  s.setAttribute('width','13'); s.setAttribute('height','13');
  s.setAttribute('viewBox','0 0 24 24'); s.setAttribute('fill','none');
  s.setAttribute('stroke','currentColor'); s.setAttribute('stroke-width','2');
  const r = document.createElementNS('http://www.w3.org/2000/svg','rect');
  r.setAttribute('x','3'); r.setAttribute('y','11'); r.setAttribute('width','18'); r.setAttribute('height','11'); r.setAttribute('rx','2');
  const p = document.createElementNS('http://www.w3.org/2000/svg','path');
  p.setAttribute('d','M7 11V7a5 5 0 0 1 10 0v4');
  s.appendChild(r); s.appendChild(p);
  return s;
}
async function loadInfo() {
  try {
    const r = await fetch('/api/info');
    if (!r.ok) return;
    const d = await r.json();
    if (d.saved_ssid && !$('ssid').value) $('ssid').value = d.saved_ssid;
    if (d.server_url) $('srv').value = d.server_url;
    $('tokHint').textContent = d.has_token ? ('Dang luu token: ' + d.token_masked) : 'Chua luu token';
    if (d.sta_connected && d.sta_ip) $('sub').textContent = 'Da noi mang (' + d.sta_ip + ')';
  } catch (_) {}
}
async function scan() {
  const b = $('btnScan'), box = $('nets');
  b.disabled = true; b.textContent = 'Dang quet...';
  box.textContent = '';
  try {
    const r = await fetch('/api/scan');
    const d = await r.json();
    const list = d.networks || [];
    if (!list.length) {
      const p = document.createElement('p');
      p.className = 'hint';
      p.textContent = 'Khong thay mang 2.4 GHz nao. Hay nhap SSID thu cong.';
      box.appendChild(p);
    }
    list.forEach(n => {
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'net' + ($('ssid').value === n.ssid ? ' sel' : '');
      const name = document.createElement('span');
      name.className = 'net-name';
      name.textContent = n.ssid;
      const meta = document.createElement('span');
      meta.className = 'net-meta';
      if (n.secure) meta.appendChild(lockSvg());
      const rssi = document.createElement('span');
      rssi.textContent = n.rssi + ' dBm';
      meta.appendChild(rssi);
      btn.appendChild(name); btn.appendChild(meta);
      btn.onclick = () => {
        $('ssid').value = n.ssid;
        document.querySelectorAll('.net').forEach(el => el.classList.remove('sel'));
        btn.classList.add('sel');
        $('pw').focus();
      };
      box.appendChild(btn);
    });
  } catch (_) {
    showMsg('Khong quet duoc Wi-Fi. Thu lai hoac nhap SSID thu cong.', 'err');
  } finally {
    b.disabled = false; b.textContent = 'Quet lai';
  }
}
$('btnScan').onclick = scan;
$('btnEye').onclick = () => {
  const pw = $('pw');
  pw.type = pw.type === 'password' ? 'text' : 'password';
};
$('f').onsubmit = async e => {
  e.preventDefault();
  const ssid = $('ssid').value.trim();
  if (!ssid) { showMsg('Hay nhap ten Wi-Fi (SSID).', 'err'); return; }
  const btn = $('btnGo');
  btn.disabled = true; btn.textContent = 'Dang ket noi...';
  showMsg('Dang thu ket noi "' + ssid + '" (toi da 12 giay)...', 'info');
  try {
    const r = await fetch('/api/connect', {
      method: 'POST',
      headers: {'Content-Type': 'application/json'},
      body: JSON.stringify({
        ssid,
        password: $('pw').value,
        server_url: $('srv').value.trim(),
        token: $('tok').value.trim()
      })
    });
    const d = await r.json();
    if (d.ok) {
      showMsg('Thanh cong! IP thiet bi: ' + d.ip + '. Mang cai dat se tu dong tat.', 'ok');
    } else {
      showMsg(d.error || 'Khong ket noi duoc Wi-Fi. Thu lai.', 'err');
    }
  } catch (_) {
    showMsg('Mat ket noi voi thiet bi. Kiem tra lai mang VTrans-Go3-Setup.', 'err');
  } finally {
    btn.disabled = false; btn.textContent = 'Ket noi thiet bi';
  }
};
loadInfo(); scan();
</script>
</body>
</html>
)rawliteral";

struct ConnectRequest {
  String ssid;
  String password;
  String serverUrl;
  String token;
};

struct PortalCallbacks {
  String (*getSavedSsid)() = nullptr;
  String (*getServerUrl)() = nullptr;
  String (*getMaskedToken)() = nullptr;
  bool (*hasToken)() = nullptr;
  void (*onSaveCredentials)(const ConnectRequest& req) = nullptr;
  void (*onConnected)(const String& ssid, const IPAddress& ip) = nullptr;
};

class WifiPortal {
 public:
  WifiPortal() : _server(HTTP_PORT) {}

  void setCallbacks(const PortalCallbacks& cb) { _cb = cb; }

  bool isActive() const { return _active; }
  String apSsid() const { return vtrans_cfg::AP_SSID; }
  String apIp() const { return _apIp.toString(); }

  bool begin() {
    if (_active) return true;

    WiFi.mode(WIFI_AP_STA);
    WiFi.setSleep(false);
    WiFi.disconnect(false);
    delay(60);

    const IPAddress netmask(255, 255, 255, 0);
    WiFi.softAPConfig(_apIp, _apIp, netmask);
    if (!WiFi.softAP(vtrans_cfg::AP_SSID)) {
      Serial.println("[Portal] LOI khong khoi dong duoc SoftAP.");
      return false;
    }

    _dns.setErrorReplyCode(DNSReplyCode::NoError);
    _dns.start(DNS_PORT, "*", _apIp);

    if (!_routesRegistered) {
      registerRoutes();
      _routesRegistered = true;
    }
    _server.begin();
    _active = true;
    _pendingStop = false;
    _stopAtMs = 0;

    Serial.printf("[Portal] Dang phat Wi-Fi '%s' tai http://%s\n",
                  vtrans_cfg::AP_SSID, _apIp.toString().c_str());
    return true;
  }

  void stop() {
    if (!_active) return;
    _server.stop();
    _dns.stop();
    WiFi.softAPdisconnect(true);
    WiFi.mode(WIFI_STA);
    _active = false;
    _pendingStop = false;
    _stopAtMs = 0;
    Serial.println("[Portal] Da tat Wi-Fi cai dat.");
  }

  void handle() {
    if (!_active) return;
    _dns.processNextRequest();
    _server.handleClient();

    if (_pendingStop && static_cast<int32_t>(millis() - _stopAtMs) >= 0) {
      const String ssid = _connectedSsid;
      const IPAddress ip = _connectedIp;
      stop();
      if (_cb.onConnected != nullptr) {
        _cb.onConnected(ssid, ip);
      }
    }
  }

 private:
  DNSServer _dns;
  WebServer _server;
  PortalCallbacks _cb;
  IPAddress _apIp{192, 168, 4, 1};
  bool _active = false;
  bool _routesRegistered = false;
  bool _pendingStop = false;
  uint32_t _stopAtMs = 0;
  String _connectedSsid;
  IPAddress _connectedIp;

  void sendCorsHeaders() {
    _server.sendHeader("Access-Control-Allow-Origin", "*");
    _server.sendHeader("Access-Control-Allow-Methods", "GET, POST, OPTIONS");
    _server.sendHeader("Access-Control-Allow-Headers", "Content-Type, Accept");
    _server.sendHeader("Access-Control-Allow-Private-Network", "true");
    _server.sendHeader("Cache-Control", "no-store");
  }

  void sendJson(int code, const String& payload) {
    sendCorsHeaders();
    _server.send(code, "application/json; charset=utf-8", payload);
  }

  void redirectToPortal() {
    _server.sendHeader("Location", String("http://") + _apIp.toString() + "/", true);
    _server.send(302, "text/plain", "");
  }

  void handleInfo() {
    JsonDocument doc;
    doc["device"] = "VTrans Go 3";
    doc["ap_ssid"] = vtrans_cfg::AP_SSID;
    doc["ap_ip"] = _apIp.toString();
    doc["saved_ssid"] = _cb.getSavedSsid ? _cb.getSavedSsid() : "";
    doc["server_url"] = _cb.getServerUrl ? _cb.getServerUrl() : "";
    doc["has_token"] = _cb.hasToken ? _cb.hasToken() : false;
    doc["token_masked"] = _cb.getMaskedToken ? _cb.getMaskedToken() : "";
    doc["sta_connected"] = (WiFi.status() == WL_CONNECTED);
    doc["sta_ip"] = (WiFi.status() == WL_CONNECTED) ? WiFi.localIP().toString() : "";

    String out;
    serializeJson(doc, out);
    sendJson(200, out);
  }

  void handleScan() {
    struct NetEntry {
      String ssid;
      int32_t rssi;
      bool secure;
    };

    const int n = WiFi.scanNetworks(false, false, false, 200);
    std::vector<NetEntry> entries;
    if (n > 0) {
      for (int i = 0; i < n; ++i) {
        String ssid = WiFi.SSID(i);
        ssid.trim();
        if (ssid.isEmpty()) continue;
        const int32_t rssi = WiFi.RSSI(i);
        const bool secure = (WiFi.encryptionType(i) != WIFI_AUTH_OPEN);
        bool updated = false;
        for (auto& e : entries) {
          if (e.ssid == ssid) {
            if (rssi > e.rssi) e.rssi = rssi;
            updated = true;
            break;
          }
        }
        if (!updated) {
          entries.push_back({ssid, rssi, secure});
        }
      }
    }
    WiFi.scanDelete();

    std::sort(entries.begin(), entries.end(), [](const NetEntry& a, const NetEntry& b) {
      return a.rssi > b.rssi;
    });

    JsonDocument doc;
    JsonArray arr = doc["networks"].to<JsonArray>();
    const size_t limit = std::min(entries.size(), MAX_SCAN_RESULTS);
    for (size_t i = 0; i < limit; ++i) {
      JsonObject obj = arr.add<JsonObject>();
      obj["ssid"] = entries[i].ssid;
      obj["rssi"] = entries[i].rssi;
      obj["secure"] = entries[i].secure;
    }

    String out;
    serializeJson(doc, out);
    sendJson(200, out);
  }

  void handleConnect() {
    ConnectRequest req;
    const String plain = _server.arg("plain");
    if (!plain.isEmpty() && plain.startsWith("{")) {
      JsonDocument in;
      if (deserializeJson(in, plain)) {
        sendJson(400, "{\"ok\":false,\"error\":\"Du lieu JSON khong hop le.\"}");
        return;
      }
      req.ssid = in["ssid"] | "";
      req.password = in["password"] | "";
      req.serverUrl = in["server_url"] | "";
      req.token = in["token"] | "";
    } else {
      req.ssid = _server.arg("ssid");
      req.password = _server.arg("password");
      req.serverUrl = _server.arg("server_url");
      req.token = _server.arg("token");
    }

    req.ssid.trim();
    req.serverUrl.trim();
    req.token.trim();

    if (req.ssid.isEmpty()) {
      sendJson(400, "{\"ok\":false,\"error\":\"Thieu ten Wi-Fi (SSID).\"}");
      return;
    }

    Serial.printf("[Portal] Dang thu ket noi STA toi '%s'...\n", req.ssid.c_str());
    WiFi.disconnect(false);
    delay(80);
    WiFi.begin(req.ssid.c_str(), req.password.c_str());

    const uint32_t startMs = millis();
    while (WiFi.status() != WL_CONNECTED &&
           (millis() - startMs) < PORTAL_CONNECT_TIMEOUT_MS) {
      _dns.processNextRequest();
      delay(50);
    }

    if (WiFi.status() == WL_CONNECTED) {
      const IPAddress ip = WiFi.localIP();
      if (_cb.onSaveCredentials != nullptr) {
        _cb.onSaveCredentials(req);
      }
      _connectedSsid = req.ssid;
      _connectedIp = ip;
      _pendingStop = true;
      _stopAtMs = millis() + PORTAL_STOP_DELAY_MS;

      JsonDocument doc;
      doc["ok"] = true;
      doc["ssid"] = req.ssid;
      doc["ip"] = ip.toString();
      doc["message"] = "Da ket noi Wi-Fi thanh cong.";
      String out;
      serializeJson(doc, out);
      sendJson(200, out);
      Serial.printf("[Portal] Ket noi thanh cong '%s' (%s), se tat AP sau %lums.\n",
                    req.ssid.c_str(), ip.toString().c_str(),
                    static_cast<unsigned long>(PORTAL_STOP_DELAY_MS));
      return;
    }

    WiFi.disconnect(false);
    Serial.printf("[Portal] Khong ket noi duoc '%s'. Giu nguyen AP.\n", req.ssid.c_str());
    sendJson(
        200,
        "{\"ok\":false,\"error\":\"Khong ket noi duoc Wi-Fi. Kiem tra mat khau hoac chon mang 2.4 GHz.\"}");
  }

  void registerRoutes() {
    auto handleOptions = [this]() {
      sendCorsHeaders();
      _server.send(204, "text/plain", "");
    };

    _server.on("/", HTTP_GET, [this]() {
      _server.sendHeader("Cache-Control", "no-store");
      _server.send_P(200, "text/html; charset=utf-8", kPortalHtml);
    });

    _server.on("/api/info", HTTP_GET, [this]() { handleInfo(); });
    _server.on("/api/info", HTTP_OPTIONS, handleOptions);
    _server.on("/api/scan", HTTP_GET, [this]() { handleScan(); });
    _server.on("/api/scan", HTTP_OPTIONS, handleOptions);
    _server.on("/api/connect", HTTP_POST, [this]() { handleConnect(); });
    _server.on("/api/connect", HTTP_OPTIONS, handleOptions);

    // Captive portal probe URLs (Android, iOS/macOS, Windows)
    const char* probes[] = {
        "/generate_204",
        "/gen_204",
        "/connecttest.txt",
        "/hotspot-detect.html",
        "/library/test/success.html",
        "/ncsi.txt",
        "/redirect",
        "/fwlink",
    };
    for (const char* path : probes) {
      _server.on(path, HTTP_GET, [this]() { redirectToPortal(); });
    }

    _server.onNotFound([this]() {
      if (_server.method() == HTTP_OPTIONS) {
        sendCorsHeaders();
        _server.send(204, "text/plain", "");
        return;
      }
      redirectToPortal();
    });
  }
};

}  // namespace vtrans_portal
