#pragma once

#include <Arduino.h>
#include <ESP_I2S.h>
#include <driver/gpio.h>
#include <math.h>

#include "config.h"
#include "pins.h"

namespace vtrans_audio {

inline void writeLe16(uint8_t* dst, uint16_t v) {
  dst[0] = static_cast<uint8_t>(v & 0xFF);
  dst[1] = static_cast<uint8_t>((v >> 8) & 0xFF);
}

inline void writeLe32(uint8_t* dst, uint32_t v) {
  dst[0] = static_cast<uint8_t>(v & 0xFF);
  dst[1] = static_cast<uint8_t>((v >> 8) & 0xFF);
  dst[2] = static_cast<uint8_t>((v >> 16) & 0xFF);
  dst[3] = static_cast<uint8_t>((v >> 24) & 0xFF);
}

inline void writePcm16MonoHeader(
    uint8_t* dst44,
    uint32_t sampleCount,
    uint32_t sampleRate = vtrans_cfg::MIC_SAMPLE_RATE) {
  const uint32_t dataBytes = sampleCount * sizeof(int16_t);
  const uint32_t riffSize = 36U + dataBytes;
  const uint32_t byteRate = sampleRate * sizeof(int16_t);

  memcpy(dst44 + 0, "RIFF", 4);
  writeLe32(dst44 + 4, riffSize);
  memcpy(dst44 + 8, "WAVE", 4);
  memcpy(dst44 + 12, "fmt ", 4);
  writeLe32(dst44 + 16, 16);
  writeLe16(dst44 + 20, 1);  // PCM
  writeLe16(dst44 + 22, 1);  // Mono
  writeLe32(dst44 + 24, sampleRate);
  writeLe32(dst44 + 28, byteRate);
  writeLe16(dst44 + 32, 2);  // Block align
  writeLe16(dst44 + 34, 16); // Bits per sample
  memcpy(dst44 + 36, "data", 4);
  writeLe32(dst44 + 40, dataBytes);
}

class MicI2S {
 public:
  MicI2S() : _i2s(I2S_NUM_0) {}

  bool begin() {
    if (_ready) return true;
    _i2s.setPins(
        PIN_I2S_MIC_BCLK,
        PIN_I2S_MIC_WS,
        PIN_I2S_MIC_DOUT,
        PIN_I2S_MIC_DIN,
        PIN_I2S_MIC_MCLK);
    if (!_i2s.begin(
            I2S_MODE_STD,
            vtrans_cfg::MIC_SAMPLE_RATE,
            I2S_DATA_BIT_WIDTH_32BIT,
            I2S_SLOT_MODE_STEREO)) {
      return false;
    }
    gpio_pullup_dis(static_cast<gpio_num_t>(PIN_I2S_MIC_DIN));
    gpio_pulldown_en(static_cast<gpio_num_t>(PIN_I2S_MIC_DIN));
    _ready = true;
    return true;
  }

  void end() {
    if (!_ready) return;
    _i2s.end();
    _ready = false;
  }

  bool isReady() const { return _ready; }

  // Doc 1 khung mono PCM16 (samples <= FRAME_SAMPLES) tu luong I2S 32-bit stereo.
  // Cong 2 kenh L+R giup hoat dong on dinh bat ke chan L/R cua INMP441 noi GND hay 3V3.
  bool readMonoFrame(int16_t* dst, size_t samples, float& outRms) {
    if (!_ready || dst == nullptr || samples == 0 ||
        samples > vtrans_cfg::FRAME_SAMPLES) {
      outRms = 0.0f;
      return false;
    }
    const size_t rawBytes = samples * 2U * sizeof(int32_t);
    const size_t readCount =
        _i2s.readBytes(reinterpret_cast<char*>(_rawStereo), rawBytes);
    if (readCount < rawBytes) {
      outRms = 0.0f;
      return false;
    }

    double sumSq = 0.0;
    for (size_t i = 0; i < samples; ++i) {
      const int32_t left = _rawStereo[i * 2U] >> 16;
      const int32_t right = _rawStereo[i * 2U + 1U] >> 16;
      int32_t mixed = left + right;
      if (mixed > 32767) mixed = 32767;
      if (mixed < -32768) mixed = -32768;

      // Bo loc chan DC bac 1: y[n] = x[n] - x[n-1] + 0.995 * y[n-1]
      const float x = static_cast<float>(mixed);
      const float y = x - _prevX + 0.995f * _prevY;
      _prevX = x;
      _prevY = y;

      int32_t out = static_cast<int32_t>(lroundf(y));
      if (out > 32767) out = 32767;
      if (out < -32768) out = -32768;
      dst[i] = static_cast<int16_t>(out);
      sumSq += static_cast<double>(out) * static_cast<double>(out);
    }
    outRms = static_cast<float>(sqrt(sumSq / static_cast<double>(samples)));
    return true;
  }

 private:
  I2SClass _i2s;
  bool _ready = false;
  int32_t _rawStereo[vtrans_cfg::FRAME_SAMPLES * 2]{};
  float _prevX = 0.0f;
  float _prevY = 0.0f;
};

class SpeakerI2S {
 public:
  SpeakerI2S() : _i2s(I2S_NUM_1) {}

  bool begin() {
    if (_ready) return true;
    _i2s.setPins(
        PIN_I2S_SPK_BCLK,
        PIN_I2S_SPK_WS,
        PIN_I2S_SPK_DOUT,
        PIN_I2S_SPK_DIN,
        PIN_I2S_SPK_MCLK);
    if (!_i2s.begin(
            I2S_MODE_STD,
            vtrans_cfg::SPK_SAMPLE_RATE,
            I2S_DATA_BIT_WIDTH_16BIT,
            I2S_SLOT_MODE_STEREO)) {
      return false;
    }
    _ready = true;
    return true;
  }

  void end() {
    if (!_ready) return;
    _i2s.end();
    _ready = false;
  }

  bool isReady() const { return _ready; }

  void setVolume(uint8_t percent) {
    _volumePercent = (percent > 100U) ? 100U : percent;
  }

  uint8_t getVolume() const { return _volumePercent; }

  void playTone(uint16_t freqHz, uint16_t durationMs, float gain = 0.14f) {
    if (!_ready || durationMs == 0 || _volumePercent == 0) return;
    const float effectiveGain = gain * (static_cast<float>(_volumePercent) / 100.0f);
    const uint32_t sr = vtrans_cfg::SPK_SAMPLE_RATE;
    const uint32_t totalSamples = (sr * durationMs) / 1000U;
    if (totalSamples == 0) return;

    constexpr size_t CHUNK = 240;
    int16_t buf[CHUNK * 2];
    const float twoPiF = 6.283185307f * static_cast<float>(freqHz);
    const uint32_t fadeSamples = max<uint32_t>(1U, min<uint32_t>(totalSamples / 5U, sr / 100U));

    uint32_t pos = 0;
    while (pos < totalSamples) {
      const size_t n = min<size_t>(CHUNK, totalSamples - pos);
      for (size_t i = 0; i < n; ++i) {
        const uint32_t idx = pos + i;
        float env = 1.0f;
        if (idx < fadeSamples) {
          env = static_cast<float>(idx) / static_cast<float>(fadeSamples);
        } else if (idx > totalSamples - fadeSamples) {
          env = static_cast<float>(totalSamples - idx) / static_cast<float>(fadeSamples);
        }
        const float sampleF = (freqHz == 0)
            ? 0.0f
            : sinf(twoPiF * static_cast<float>(idx) / static_cast<float>(sr));
        const int16_t val = static_cast<int16_t>(sampleF * env * effectiveGain * 32767.0f);
        buf[i * 2] = val;
        buf[i * 2 + 1] = val;
      }
      _i2s.write(reinterpret_cast<const uint8_t*>(buf), n * 2U * sizeof(int16_t));
      pos += n;
    }
  }

  void chimeBoot() {
    playTone(587, 75, 0.12f);
    playTone(880, 110, 0.14f);
  }

  void chimeStart() {
    playTone(740, 65, 0.12f);
  }

  void chimeOk() {
    playTone(660, 70, 0.12f);
    playTone(990, 95, 0.14f);
  }

  void chimeWifiSearch() {
    playTone(523, 55, 0.12f);
    playTone(659, 55, 0.12f);
  }

  void chimeMeetingCreated() {
    playTone(587, 60, 0.12f);
    playTone(784, 60, 0.12f);
    playTone(1046, 95, 0.14f);
  }

  void chimeVolume(bool up) {
    playTone(up ? 1046 : 440, 50, 0.14f);
  }

  void chimeError() {
    playTone(340, 110, 0.14f);
    playTone(260, 140, 0.14f);
  }

 private:
  I2SClass _i2s;
  bool _ready = false;
  uint8_t _volumePercent = vtrans_cfg::VOLUME_DEFAULT_PERCENT;
};

}  // namespace vtrans_audio
