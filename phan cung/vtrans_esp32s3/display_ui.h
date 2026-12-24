#pragma once

#include <Arduino.h>
#include <LovyanGFX.hpp>

#include "config.h"
#include "pins.h"
#include "vtrans_client.h"

class LGFX : public lgfx::LGFX_Device {
 public:
  LGFX() {
    {
      auto cfg = _bus.config();
      cfg.spi_host = SPI2_HOST;
      cfg.spi_mode = 0;
      cfg.freq_write = vtrans_cfg::LCD_FREQ_WRITE;
      cfg.freq_read = vtrans_cfg::LCD_FREQ_READ;
      cfg.spi_3wire = false;
      cfg.use_lock = true;
      cfg.dma_channel = SPI_DMA_CH_AUTO;
      cfg.pin_sclk = PIN_LCD_SCLK;
      cfg.pin_miso = PIN_LCD_MISO;
      cfg.pin_mosi = PIN_LCD_MOSI;
      cfg.pin_dc = PIN_LCD_DC;
      _bus.config(cfg);
      _panel.setBus(&_bus);
    }
    {
      auto cfg = _panel.config();
      cfg.pin_cs = PIN_LCD_CS;
      cfg.pin_rst = PIN_LCD_RST;
      cfg.pin_busy = PIN_LCD_BUSY;
      cfg.panel_width = vtrans_cfg::DISPLAY_WIDTH;
      cfg.panel_height = vtrans_cfg::DISPLAY_HEIGHT;
      cfg.memory_width = vtrans_cfg::DISPLAY_WIDTH;
      cfg.memory_height = vtrans_cfg::DISPLAY_HEIGHT;
      cfg.offset_x = 0;
      cfg.offset_y = 0;
      cfg.offset_rotation = 0;
      cfg.dummy_read_pixel = 8;
      cfg.dummy_read_bits = 1;
      cfg.readable = true;
      cfg.invert = vtrans_cfg::DISPLAY_INVERT;
      cfg.rgb_order = false;
      cfg.dlen_16bit = false;
      cfg.bus_shared = true;
      _panel.config(cfg);
    }
    setPanel(&_panel);
  }

 private:
  lgfx::Panel_ST7789 _panel;
  lgfx::Bus_SPI _bus;
};

namespace vtrans_ui {

enum class DeviceState {
  Unconfigured,
  Connecting,
  Idle,
  Recording,
  Uploading,
  Error,
};

// Chuyen tieng Viet UTF-8 sang ASCII sach de hien thi tren font mac dinh cua LovyanGFX.
inline String foldVietnameseToAscii(const String& utf8) {
  String out;
  out.reserve(utf8.length());
  const uint8_t* p = reinterpret_cast<const uint8_t*>(utf8.c_str());
  const size_t len = utf8.length();

  size_t i = 0;
  while (i < len) {
    uint32_t cp = 0;
    const uint8_t b0 = p[i];
    if (b0 < 0x80) {
      cp = b0;
      i += 1;
    } else if ((b0 & 0xE0) == 0xC0 && i + 1 < len) {
      cp = ((b0 & 0x1F) << 6) | (p[i + 1] & 0x3F);
      i += 2;
    } else if ((b0 & 0xF0) == 0xE0 && i + 2 < len) {
      cp = ((b0 & 0x0F) << 12) | ((p[i + 1] & 0x3F) << 6) | (p[i + 2] & 0x3F);
      i += 3;
    } else if ((b0 & 0xF8) == 0xF0 && i + 3 < len) {
      cp = ((b0 & 0x07) << 18) | ((p[i + 1] & 0x3F) << 12) |
           ((p[i + 2] & 0x3F) << 6) | (p[i + 3] & 0x3F);
      i += 4;
    } else {
      i += 1;
      continue;
    }

    char mapped = 0;
    switch (cp) {
      case 0x00E0: case 0x00E1: case 0x1EA3: case 0x00E3: case 0x1EA1:
      case 0x0103: case 0x1EB1: case 0x1EAF: case 0x1EB3: case 0x1EB5: case 0x1EB7:
      case 0x00E2: case 0x1EA7: case 0x1EA5: case 0x1EA9: case 0x1EAB: case 0x1EAD:
        mapped = 'a'; break;
      case 0x00C0: case 0x00C1: case 0x1EA2: case 0x00C3: case 0x1EA0:
      case 0x0102: case 0x1EB0: case 0x1EAE: case 0x1EB2: case 0x1EB4: case 0x1EB6:
      case 0x00C2: case 0x1EA6: case 0x1EA4: case 0x1EA8: case 0x1EAA: case 0x1EAC:
        mapped = 'A'; break;
      case 0x0111: mapped = 'd'; break;
      case 0x0110: mapped = 'D'; break;
      case 0x00E8: case 0x00E9: case 0x1EBB: case 0x1EBD: case 0x1EB9:
      case 0x00EA: case 0x1EC1: case 0x1EBF: case 0x1EC3: case 0x1EC5: case 0x1EC7:
        mapped = 'e'; break;
      case 0x00C8: case 0x00C9: case 0x1EBA: case 0x1EBC: case 0x1EB8:
      case 0x00CA: case 0x1EC0: case 0x1EBE: case 0x1EC2: case 0x1EC4: case 0x1EC6:
        mapped = 'E'; break;
      case 0x00EC: case 0x00ED: case 0x1EC9: case 0x0129: case 0x1ECB:
        mapped = 'i'; break;
      case 0x00CC: case 0x00CD: case 0x1EC8: case 0x0128: case 0x1ECA:
        mapped = 'I'; break;
      case 0x00F2: case 0x00F3: case 0x1ECF: case 0x00F5: case 0x1ECD:
      case 0x00F4: case 0x1ED3: case 0x1ED1: case 0x1ED5: case 0x1ED7: case 0x1ED9:
      case 0x01A1: case 0x1EDD: case 0x1EDB: case 0x1EDF: case 0x1EE1: case 0x1EE3:
        mapped = 'o'; break;
      case 0x00D2: case 0x00D3: case 0x1ECE: case 0x00D5: case 0x1ECC:
      case 0x00D4: case 0x1ED2: case 0x1ED0: case 0x1ED4: case 0x1ED6: case 0x1ED8:
      case 0x01A0: case 0x1EDC: case 0x1EDA: case 0x1EDE: case 0x1EE0: case 0x1EE2:
        mapped = 'O'; break;
      case 0x00F9: case 0x00FA: case 0x1EE7: case 0x0169: case 0x1EE5:
      case 0x01B0: case 0x1EEB: case 0x1EE9: case 0x1EED: case 0x1EEF: case 0x1EF1:
        mapped = 'u'; break;
      case 0x00D9: case 0x00DA: case 0x1EE6: case 0x0168: case 0x1EE4:
      case 0x01AF: case 0x1EEA: case 0x1EE8: case 0x1EEC: case 0x1EEE: case 0x1EF0:
        mapped = 'U'; break;
      case 0x1EF3: case 0x00FD: case 0x1EF7: case 0x1EF9: case 0x1EF5:
        mapped = 'y'; break;
      case 0x1EF2: case 0x00DD: case 0x1EF6: case 0x1EF8: case 0x1EF4:
        mapped = 'Y'; break;
      case 0x2013: case 0x2014: mapped = '-'; break;
      case 0x2026: out += "..."; continue;
      default:
        if (cp >= 0x20 && cp <= 0x7E) {
          mapped = static_cast<char>(cp);
        } else if (cp == '\n' || cp == '\r' || cp == '\t') {
          mapped = ' ';
        } else {
          mapped = ' ';
        }
        break;
    }
    if (mapped != 0) out += mapped;
  }
  return out;
}

class DisplayUI {
 public:
  void begin() {
    _tft.init();
    _tft.setRotation(vtrans_cfg::DISPLAY_ROTATION);
    _tft.fillScreen(COLOR_BG);
    _initialized = true;
  }

  void showStatus(
      DeviceState state,
      bool wifiOk,
      bool serverOk,
      const String& headline,
      const String& detail,
      float rms = 0.0f,
      float threshold = vtrans_cfg::VAD_MIN_RMS,
      uint32_t recMs = 0) {
    if (!_initialized) return;
    _hasTurn = false;
    drawFrameHeader(state, wifiOk, serverOk);

    _tft.fillRoundRect(10, 40, 300, 158, 8, COLOR_CARD);
    _tft.drawRoundRect(10, 40, 300, 158, 8, COLOR_BORDER);

    _tft.setTextFont(2);
    _tft.setTextColor(COLOR_ACCENT, COLOR_CARD);
    _tft.setCursor(20, 52);
    _tft.print(foldVietnameseToAscii(headline));

    _tft.setTextColor(COLOR_TEXT, COLOR_CARD);
    drawWrappedText(
        foldVietnameseToAscii(detail),
        20,
        78,
        280,
        5,
        18,
        COLOR_TEXT,
        COLOR_CARD);

    drawBottomMeter(state, rms, threshold, recMs);
  }

  void showTurnResult(
      DeviceState state,
      bool wifiOk,
      bool serverOk,
      const vtrans_http::TurnResponse& turn,
      float rms,
      float threshold) {
    if (!_initialized) return;
    _hasTurn = true;
    _lastTurn = turn;
    drawFrameHeader(state, wifiOk, serverOk);

    _tft.fillRoundRect(10, 40, 300, 158, 8, COLOR_CARD);
    _tft.drawRoundRect(10, 40, 300, 158, 8, COLOR_BORDER);

    String meta;
    if (turn.type == "enroll") {
      meta = String("Dang ky giong noi (") + String(turn.enrollSeconds, 1) + "s)";
    } else {
      meta = "#" + String(turn.idx) + " ";
      meta += turn.speaker.isEmpty() ? String("Nguoi noi") : foldVietnameseToAscii(turn.speaker);
      if (!turn.srcLang.isEmpty() && !turn.tgtLang.isEmpty()) {
        String src = turn.srcLang;
        String tgt = turn.tgtLang;
        src.toUpperCase();
        tgt.toUpperCase();
        meta += " [" + src + "->" + tgt + "]";
      }
      if (turn.tTotalMs > 0) {
        meta += " " + String(turn.tTotalMs) + "ms";
      }
    }

    _tft.setTextFont(2);
    _tft.setTextColor(COLOR_ACCENT, COLOR_CARD);
    _tft.drawString(meta, 18, 46);
    _tft.drawFastHLine(18, 66, 284, COLOR_BORDER);

    if (turn.status == "no_speech") {
      drawWrappedText(
          "Khong phat hien giong noi ro rang.",
          18,
          76,
          284,
          3,
          18,
          COLOR_MUTED,
          COLOR_CARD);
    } else if (turn.status != "ok") {
      String msg = "Loi xu ly: " + foldVietnameseToAscii(turn.errorDetail.isEmpty() ? turn.status : turn.errorDetail);
      drawWrappedText(msg, 18, 76, 284, 4, 18, COLOR_ERR, COLOR_CARD);
    } else if (turn.type == "enroll") {
      drawWrappedText(
          "Da luu mau giong noi thanh cong.",
          18,
          82,
          284,
          3,
          18,
          COLOR_OK,
          COLOR_CARD);
    } else {
      const String srcLine = foldVietnameseToAscii(turn.asrText);
      const String dstLine = foldVietnameseToAscii(turn.translation);
      drawWrappedText(srcLine, 18, 72, 284, 3, 17, COLOR_MUTED, COLOR_CARD);
      _tft.drawFastHLine(18, 128, 284, COLOR_BORDER);
      drawWrappedText(dstLine, 18, 134, 284, 3, 18, COLOR_TEXT, COLOR_CARD);
    }

    drawBottomMeter(state, rms, threshold, 0);
  }

  void updateLiveMeter(
      DeviceState state,
      bool wifiOk,
      bool serverOk,
      float rms,
      float threshold,
      uint32_t recMs) {
    if (!_initialized) return;
    if (state != _lastHeaderState || wifiOk != _lastWifiOk || serverOk != _lastServerOk) {
      drawFrameHeader(state, wifiOk, serverOk);
    }
    drawBottomMeter(state, rms, threshold, recMs);
  }

 private:
  static constexpr uint16_t COLOR_BG      = 0x0864;  // Deep slate navy
  static constexpr uint16_t COLOR_TOP     = 0x10A6;
  static constexpr uint16_t COLOR_CARD    = 0x10C7;
  static constexpr uint16_t COLOR_BORDER  = 0x298D;
  static constexpr uint16_t COLOR_TEXT    = 0xFFFF;
  static constexpr uint16_t COLOR_MUTED   = 0xBDF7;
  static constexpr uint16_t COLOR_ACCENT  = 0x4D9F;
  static constexpr uint16_t COLOR_OK      = 0x2E8B;
  static constexpr uint16_t COLOR_WARN    = 0xFD20;
  static constexpr uint16_t COLOR_ERR     = 0xF9A6;

  LGFX _tft;
  bool _initialized = false;
  bool _hasTurn = false;
  vtrans_http::TurnResponse _lastTurn;
  DeviceState _lastHeaderState = DeviceState::Unconfigured;
  bool _lastWifiOk = false;
  bool _lastServerOk = false;

  static const char* stateLabel(DeviceState s) {
    switch (s) {
      case DeviceState::Unconfigured: return "CAUHINH";
      case DeviceState::Connecting:   return "KETNOI";
      case DeviceState::Idle:         return "SANSANG";
      case DeviceState::Recording:    return "THU AM";
      case DeviceState::Uploading:    return "GUI AI";
      case DeviceState::Error:        return "LOI";
    }
    return "...";
  }

  static uint16_t stateColor(DeviceState s) {
    switch (s) {
      case DeviceState::Unconfigured: return COLOR_WARN;
      case DeviceState::Connecting:   return COLOR_WARN;
      case DeviceState::Idle:         return COLOR_OK;
      case DeviceState::Recording:    return COLOR_ACCENT;
      case DeviceState::Uploading:    return COLOR_WARN;
      case DeviceState::Error:        return COLOR_ERR;
    }
    return COLOR_MUTED;
  }

  void drawFrameHeader(DeviceState state, bool wifiOk, bool serverOk) {
    _lastHeaderState = state;
    _lastWifiOk = wifiOk;
    _lastServerOk = serverOk;

    _tft.fillRect(0, 0, 320, 32, COLOR_TOP);
    _tft.drawFastHLine(0, 32, 320, COLOR_BORDER);

    _tft.setTextFont(2);
    _tft.setTextColor(COLOR_TEXT, COLOR_TOP);
    _tft.drawString("Vi - En Translate", 10, 8);

    // Wi-Fi & Server dots
    _tft.fillCircle(176, 16, 4, wifiOk ? COLOR_OK : COLOR_ERR);
    _tft.setTextColor(COLOR_MUTED, COLOR_TOP);
    _tft.drawString("W", 184, 8);
    _tft.fillCircle(206, 16, 4, serverOk ? COLOR_OK : COLOR_WARN);
    _tft.drawString("S", 214, 8);

    const uint16_t pillColor = stateColor(state);
    _tft.fillRoundRect(232, 5, 80, 22, 6, pillColor);
    _tft.setTextColor(0x0000, pillColor);
    _tft.setTextDatum(middle_center);
    _tft.drawString(stateLabel(state), 272, 16);
    _tft.setTextDatum(top_left);
  }

  void drawBottomMeter(
      DeviceState state,
      float rms,
      float threshold,
      uint32_t recMs) {
    _tft.fillRect(0, 204, 320, 36, COLOR_TOP);
    _tft.drawFastHLine(0, 204, 320, COLOR_BORDER);

    // VU meter bar
    constexpr int barX = 12;
    constexpr int barY = 214;
    constexpr int barW = 200;
    constexpr int barH = 14;
    _tft.fillRoundRect(barX, barY, barW, barH, 4, COLOR_BG);
    _tft.drawRoundRect(barX, barY, barW, barH, 4, COLOR_BORDER);

    const float scaleMax = max(threshold * 2.5f, 2000.0f);
    const float ratio = min(1.0f, max(0.0f, rms / scaleMax));
    const int fillW = static_cast<int>(ratio * (barW - 4));
    if (fillW > 2) {
      const uint16_t meterColor =
          (state == DeviceState::Recording || rms >= threshold) ? COLOR_ACCENT : COLOR_OK;
      _tft.fillRoundRect(barX + 2, barY + 2, fillW, barH - 4, 3, meterColor);
    }

    // Marker nguong VAD
    const float thrRatio = min(1.0f, max(0.0f, threshold / scaleMax));
    const int thrX = barX + 2 + static_cast<int>(thrRatio * (barW - 4));
    _tft.drawFastVLine(thrX, barY, barH, COLOR_WARN);

    _tft.setTextFont(2);
    _tft.setTextColor(COLOR_MUTED, COLOR_TOP);
    String info;
    if (state == DeviceState::Recording) {
      info = String(static_cast<float>(recMs) / 1000.0f, 1) + "s REC";
    } else {
      info = "RMS " + String(static_cast<int>(rms));
    }
    _tft.drawString(info, 222, 213);
  }

  void drawWrappedText(
      const String& text,
      int x,
      int y,
      int maxWidth,
      int maxLines,
      int lineHeight,
      uint16_t fg,
      uint16_t bg) {
    _tft.setTextFont(2);
    _tft.setTextColor(fg, bg);
    if (text.isEmpty()) return;

    String remaining = text;
    remaining.trim();
    int lineIdx = 0;

    while (!remaining.isEmpty() && lineIdx < maxLines) {
      String line;
      int splitPos = -1;

      if (_tft.textWidth(remaining) <= maxWidth) {
        line = remaining;
        remaining = "";
      } else {
        int lastSpace = -1;
        for (int i = 0; i < static_cast<int>(remaining.length()); ++i) {
          if (remaining.charAt(i) == ' ') {
            const String cand = remaining.substring(0, i);
            if (_tft.textWidth(cand) <= maxWidth) {
              lastSpace = i;
            } else {
              break;
            }
          }
        }
        if (lastSpace > 0) {
          splitPos = lastSpace;
          line = remaining.substring(0, splitPos);
          remaining = remaining.substring(splitPos + 1);
          remaining.trim();
        } else {
          // Tu dai hon chieu rong: cat ky tu
          int cut = 1;
          while (cut < static_cast<int>(remaining.length()) &&
                 _tft.textWidth(remaining.substring(0, cut + 1)) <= maxWidth) {
            ++cut;
          }
          line = remaining.substring(0, cut);
          remaining = remaining.substring(cut);
        }
      }

      if (lineIdx == maxLines - 1 && !remaining.isEmpty()) {
        while (line.length() > 3 && _tft.textWidth(line + "...") > maxWidth) {
          line.remove(line.length() - 1);
        }
        line += "...";
      }
      _tft.drawString(line, x, y + lineIdx * lineHeight);
      ++lineIdx;
    }
  }
};

}  // namespace vtrans_ui
