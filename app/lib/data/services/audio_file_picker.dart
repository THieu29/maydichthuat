import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

import '../../domain/wav_codec.dart';
import 'vtrans_api_client.dart';

class AudioFileTooLong implements Exception {}

class AudioClip {
  const AudioClip._(this.name, this.bytes, this.seconds);
  final String name;
  final Uint8List bytes;
  final double seconds;

  static const _audioExtensions = [
    'wav',
    'mp3',
    'm4a',
    'mp4',
    'ogg',
    'opus',
    'flac',
    'webm',
    'aac',
  ];

  /// Picks any supported audio file without file size or duration limits.
  static Future<AudioClip?> pickAudio() => _pick(true);

  /// Alias kept for existing callers expecting broad audio selection.
  static Future<AudioClip?> pickMedia() => _pick(true);

  /// Picks a WAV file (used for local voice reference samples).
  static Future<AudioClip?> pick() => _pick(false);

  static Future<AudioClip?> _pick(bool anyAudio) async {
    final file = await openFile(
      acceptedTypeGroups: [
        if (anyAudio)
          const XTypeGroup(
            label: 'Audio',
            extensions: _audioExtensions,
            uniformTypeIdentifiers: [
              'public.audio',
              'com.microsoft.waveform-audio',
              'public.mp3',
              'public.mpeg-4-audio',
            ],
          )
        else
          const XTypeGroup(
            label: 'WAV',
            extensions: ['wav'],
            uniformTypeIdentifiers: ['com.microsoft.waveform-audio'],
          ),
      ],
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (anyAudio) {
      return fromBytes(file.name, bytes);
    }
    return parse(file.name, bytes);
  }

  /// Creates an [AudioClip] from raw audio bytes without size or duration caps.
  static AudioClip fromBytes(String name, Uint8List bytes) {
    if (bytes.isEmpty) {
      throw const VtransApiException(VtransErrorCode.invalidAudio);
    }
    final duration = WavCodec.estimateDurationSeconds(bytes);
    return AudioClip._(
      name,
      bytes,
      (duration != null && duration > 0) ? duration : 0,
    );
  }

  /// Validates RIFF/WAVE header without rejecting large or long audio files.
  static AudioClip parse(String name, Uint8List bytes) {
    if (bytes.length < 44) {
      throw const VtransApiException(
        VtransErrorCode.invalidAudio,
        statusCode: 400,
      );
    }
    final duration = WavCodec.estimateDurationSeconds(bytes);
    if (duration == null || duration <= 0) {
      throw const VtransApiException(
        VtransErrorCode.invalidAudio,
        statusCode: 400,
      );
    }
    return AudioClip._(name, bytes, duration);
  }
}
