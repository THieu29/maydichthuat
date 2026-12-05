import 'dart:math' as math;
import 'dart:typed_data';

/// Amplitude envelope and technical telemetry extracted from an audio clip.
final class WaveformData {
  const WaveformData({
    required this.bins,
    required this.sampleRate,
    required this.channels,
    required this.bitsPerSample,
    required this.durationSeconds,
    required this.peakDbfs,
    required this.rmsDbfs,
    required this.isMeasured,
  });

  final List<double> bins;
  final int sampleRate;
  final int channels;
  final int bitsPerSample;
  final double durationSeconds;
  final double peakDbfs;
  final double rmsDbfs;
  final bool isMeasured;
}

/// Segment classification for Voice Activity Detection (VAD) visualization.
enum VoiceSegmentKind { speech, noise }

/// Per-bin voice activity classification and summary derived from a waveform.
final class VoiceActivityData {
  const VoiceActivityData({
    required this.bins,
    required this.kinds,
    required this.threshold,
    required this.speechRatio,
    required this.durationSeconds,
  });

  final List<double> bins;
  final List<VoiceSegmentKind> kinds;
  final double threshold;
  final double speechRatio;
  final double durationSeconds;
}

/// Pure-Dart 16 kHz mono PCM16 RIFF/WAVE encoder and waveform inspector.
abstract final class WavCodec {
  static const int defaultSampleRate = 16000;
  static const int headerBytes = 44;

  /// Encodes normalized [-1.0, 1.0] mono float samples as 16-bit PCM WAV.
  static Uint8List encodePcm16Mono(
    List<double> samples, {
    int sourceSampleRate = defaultSampleRate,
    int targetSampleRate = defaultSampleRate,
  }) {
    if (sourceSampleRate <= 0 || targetSampleRate <= 0) {
      throw ArgumentError('Sample rates must be positive.');
    }
    final resampled = sourceSampleRate == targetSampleRate || samples.isEmpty
        ? samples
        : _resampleLinear(samples, sourceSampleRate, targetSampleRate);

    final sampleCount = resampled.length;
    final dataBytes = sampleCount * 2;
    final bytes = Uint8List(headerBytes + dataBytes);
    final view = ByteData.view(bytes.buffer);

    _writeAscii(bytes, 0, 'RIFF');
    view.setUint32(4, 36 + dataBytes, Endian.little);
    _writeAscii(bytes, 8, 'WAVE');
    _writeAscii(bytes, 12, 'fmt ');
    view.setUint32(16, 16, Endian.little); // PCM header size
    view.setUint16(20, 1, Endian.little); // AudioFormat = PCM
    view.setUint16(22, 1, Endian.little); // NumChannels = 1
    view.setUint32(24, targetSampleRate, Endian.little);
    view.setUint32(28, targetSampleRate * 2, Endian.little); // ByteRate
    view.setUint16(32, 2, Endian.little); // BlockAlign
    view.setUint16(34, 16, Endian.little); // BitsPerSample
    _writeAscii(bytes, 36, 'data');
    view.setUint32(40, dataBytes, Endian.little);

    for (var i = 0; i < sampleCount; i++) {
      final clamped = resampled[i].clamp(-1.0, 1.0);
      final pcm = (clamped * 32767.0).round().clamp(-32768, 32767);
      view.setInt16(headerBytes + (i * 2), pcm, Endian.little);
    }
    return bytes;
  }

  /// Parses RIFF/WAVE subchunks and extracts real PCM16 amplitude bins.
  static WaveformData? extractWaveform(List<int> wavBytes, {int bins = 56}) {
    if (bins < 4) {
      throw ArgumentError('Waveform bins must be at least 4.');
    }
    if (wavBytes.length < headerBytes) return null;
    if (!_hasAscii(wavBytes, 0, 'RIFF') || !_hasAscii(wavBytes, 8, 'WAVE')) {
      return null;
    }
    final raw = wavBytes is Uint8List
        ? wavBytes
        : Uint8List.fromList(wavBytes);
    final view = ByteData.sublistView(raw);

    var audioFormat = 0;
    var channels = 0;
    var sampleRate = 0;
    var bitsPerSample = 0;
    var dataStart = -1;
    var dataLength = 0;

    var offset = 12;
    while (offset + 8 <= raw.length) {
      final chunkId = String.fromCharCodes(raw, offset, offset + 4);
      final chunkSize = view.getUint32(offset + 4, Endian.little);
      final chunkDataStart = offset + 8;
      if (chunkDataStart > raw.length) break;

      if (chunkId == 'fmt ' &&
          chunkSize >= 16 &&
          chunkDataStart + 16 <= raw.length) {
        audioFormat = view.getUint16(chunkDataStart, Endian.little);
        channels = view.getUint16(chunkDataStart + 2, Endian.little);
        sampleRate = view.getUint32(chunkDataStart + 4, Endian.little);
        bitsPerSample = view.getUint16(chunkDataStart + 14, Endian.little);
      } else if (chunkId == 'data' && dataStart < 0) {
        dataStart = chunkDataStart;
        dataLength = math.min(chunkSize, raw.length - chunkDataStart);
      }

      if (chunkSize > raw.length - chunkDataStart) {
        break;
      }
      offset = chunkDataStart + chunkSize + (chunkSize.isOdd ? 1 : 0);
    }

    if (audioFormat != 1 ||
        bitsPerSample != 16 ||
        channels < 1 ||
        sampleRate <= 0 ||
        dataStart < 0 ||
        dataLength < channels * 2) {
      return null;
    }

    final frameBytes = channels * 2;
    final frameCount = dataLength ~/ frameBytes;
    if (frameCount <= 0) return null;

    final rawBins = List<double>.filled(bins, 0.0);
    var sumSq = 0.0;
    var globalPeak = 0.0;

    for (var f = 0; f < frameCount; f++) {
      final frameOffset = dataStart + f * frameBytes;
      var mono = 0.0;
      for (var c = 0; c < channels; c++) {
        mono += view.getInt16(frameOffset + c * 2, Endian.little) / 32768.0;
      }
      if (channels > 1) mono /= channels;
      final mag = mono.abs();
      sumSq += mono * mono;
      if (mag > globalPeak) globalPeak = mag;
      final bucket = math.min(bins - 1, (f * bins) ~/ frameCount);
      if (mag > rawBins[bucket]) rawBins[bucket] = mag;
    }

    final rms = math.sqrt(sumSq / frameCount);
    final scale = math.max(globalPeak, 0.12);
    final normalized = List<double>.unmodifiable([
      for (var i = 0; i < bins; i++) (rawBins[i] / scale).clamp(0.02, 1.0),
    ]);

    return WaveformData(
      bins: normalized,
      sampleRate: sampleRate,
      channels: channels,
      bitsPerSample: bitsPerSample,
      durationSeconds: frameCount / sampleRate,
      peakDbfs: _toDbfs(globalPeak),
      rmsDbfs: _toDbfs(rms),
      isMeasured: true,
    );
  }

  /// Returns true when PCM16 audio energy stays below speech floor threshold.
  static bool isSilentWav(
    List<int> wavBytes, {
    double rmsDbfsThreshold = -55.0,
  }) {
    final wf = extractWaveform(wavBytes, bins: 16);
    return wf != null && wf.rmsDbfs < rmsDbfsThreshold;
  }

  /// Builds a deterministic non-measured preview envelope for Demo turns lacking WAV bytes.
  static WaveformData buildPreviewWaveform({
    required String seed,
    double? durationSeconds,
    int bins = 56,
  }) {
    var state = 0x811c9dc5;
    for (final code in seed.codeUnits) {
      state ^= code;
      state = (state * 0x01000193) & 0x7fffffff;
    }
    if (state == 0) state = 0x13579bdf;

    final envelope = <double>[];
    for (var i = 0; i < bins; i++) {
      state = (state * 1103515245 + 12345) & 0x7fffffff;
      final rand = (state & 0xffff) / 65535.0;
      final phrasePos = (i / (bins - 1)) * math.pi * 3.0;
      final phraseEnv = (0.35 + 0.65 * math.sin(phrasePos).abs()).clamp(
        0.15,
        1.0,
      );
      final value = (0.10 + rand * 0.85 * phraseEnv).clamp(0.06, 0.96);
      envelope.add(value);
    }

    return WaveformData(
      bins: List<double>.unmodifiable(envelope),
      sampleRate: defaultSampleRate,
      channels: 1,
      bitsPerSample: 16,
      durationSeconds: (durationSeconds != null && durationSeconds > 0)
          ? durationSeconds
          : 3.0,
      peakDbfs: -6.0,
      rmsDbfs: -18.5,
      isMeasured: false,
    );
  }

  /// Classifies each waveform bin into speech vs. background noise using smoothed energy.
  static VoiceActivityData analyzeVoiceActivity(
    WaveformData waveform, {
    bool forceNoSpeech = false,
  }) {
    final rawBins = waveform.bins;
    if (rawBins.isEmpty) {
      return VoiceActivityData(
        bins: const <double>[],
        kinds: const <VoiceSegmentKind>[],
        threshold: 0.35,
        speechRatio: 0.0,
        durationSeconds: waveform.durationSeconds,
      );
    }

    if (forceNoSpeech ||
        (waveform.isMeasured && waveform.rmsDbfs < -55.0)) {
      return VoiceActivityData(
        bins: List<double>.unmodifiable(rawBins),
        kinds: List<VoiceSegmentKind>.unmodifiable(
          List<VoiceSegmentKind>.filled(rawBins.length, VoiceSegmentKind.noise),
        ),
        threshold: 0.35,
        speechRatio: 0.0,
        durationSeconds: waveform.durationSeconds,
      );
    }

    final n = rawBins.length;
    final smoothed = List<double>.generate(n, (i) {
      final prev = rawBins[math.max(0, i - 1)];
      final curr = rawBins[i];
      final next = rawBins[math.min(n - 1, i + 1)];
      return ((prev + (curr * 2.0) + next) / 4.0).clamp(0.0, 1.0);
    }, growable: false);

    final sorted = List<double>.from(smoothed)..sort();
    final p25 = sorted[((n - 1) * 0.25).floor()];
    final p90 = sorted[((n - 1) * 0.90).floor()];
    final threshold = (p25 + (p90 - p25) * 0.38).clamp(0.18, 0.58);

    var speechCount = 0;
    final kinds = List<VoiceSegmentKind>.generate(n, (i) {
      final isSpeech = smoothed[i] >= threshold;
      if (isSpeech) speechCount++;
      return isSpeech ? VoiceSegmentKind.speech : VoiceSegmentKind.noise;
    }, growable: false);

    return VoiceActivityData(
      bins: List<double>.unmodifiable(smoothed),
      kinds: List<VoiceSegmentKind>.unmodifiable(kinds),
      threshold: threshold,
      speechRatio: speechCount / n,
      durationSeconds: waveform.durationSeconds,
    );
  }

  /// Estimates audio duration in seconds from a RIFF/WAVE payload.
  static double? estimateDurationSeconds(List<int> wavBytes) {
    final parsed = extractWaveform(wavBytes, bins: 4);
    if (parsed != null) return parsed.durationSeconds;
    if (wavBytes.length < headerBytes) return null;
    if (!_hasAscii(wavBytes, 0, 'RIFF') || !_hasAscii(wavBytes, 8, 'WAVE')) {
      return null;
    }
    final byteRate =
        wavBytes[28] |
        (wavBytes[29] << 8) |
        (wavBytes[30] << 16) |
        (wavBytes[31] << 24);
    final effectiveRate = byteRate > 0 ? byteRate : defaultSampleRate * 2;
    return (wavBytes.length - headerBytes) / effectiveRate;
  }

  /// Generates a valid silent WAV clip for deterministic unit and widget tests.
  static Uint8List createSilentWav({
    double seconds = 1.0,
    int sampleRate = defaultSampleRate,
  }) {
    final count = math.max(1, (seconds * sampleRate).round());
    return encodePcm16Mono(
      List<double>.filled(count, 0.0),
      sourceSampleRate: sampleRate,
      targetSampleRate: sampleRate,
    );
  }

  /// Generates a non-silent modulated sine tone WAV clip for waveform and STT tests.
  static Uint8List createToneWav({
    double seconds = 1.2,
    double frequencyHz = 440.0,
    double amplitude = 0.45,
    int sampleRate = defaultSampleRate,
  }) {
    final count = math.max(1, (seconds * sampleRate).round());
    final samples = List<double>.generate(count, (i) {
      final t = i / sampleRate;
      final env = 0.5 + 0.5 * math.sin(2.0 * math.pi * 2.5 * t).abs();
      return amplitude * env * math.sin(2.0 * math.pi * frequencyHz * t);
    }, growable: false);
    return encodePcm16Mono(
      samples,
      sourceSampleRate: sampleRate,
      targetSampleRate: sampleRate,
    );
  }

  static double _toDbfs(double linear) {
    if (linear <= 1e-5) return -96.0;
    return (20.0 * (math.log(linear) / math.ln10)).clamp(-96.0, 0.0);
  }

  static bool _hasAscii(List<int> bytes, int offset, String ascii) {
    if (offset + ascii.length > bytes.length) return false;
    for (var i = 0; i < ascii.length; i++) {
      if (bytes[offset + i] != ascii.codeUnitAt(i)) return false;
    }
    return true;
  }

  static List<double> _resampleLinear(
    List<double> input,
    int sourceRate,
    int targetRate,
  ) {
    final outCount = math.max(
      1,
      (input.length * targetRate / sourceRate).round(),
    );
    final out = List<double>.filled(outCount, 0.0);
    final scale = input.length / outCount;
    for (var i = 0; i < outCount; i++) {
      final pos = i * scale;
      final idx = pos.floor().clamp(0, input.length - 1);
      final next = math.min(idx + 1, input.length - 1);
      final frac = pos - idx;
      out[i] = input[idx] + (input[next] - input[idx]) * frac;
    }
    return out;
  }

  static void _writeAscii(Uint8List target, int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      target[offset + i] = value.codeUnitAt(i);
    }
  }
}
