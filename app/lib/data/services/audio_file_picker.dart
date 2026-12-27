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

  static Future<AudioClip?> pick() => _pick(false);
  static Future<AudioClip?> pickMedia() => _pick(true);
  static Future<AudioClip?> _pick(bool media) async {
    final file = await openFile(
      acceptedTypeGroups: [
        if (media)
          const XTypeGroup(
            label: 'Audio',
            extensions: ['wav', 'mp3', 'm4a'],
            uniformTypeIdentifiers: [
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
    if (media) {
      final size = await file.length();
      if (size > 64 * 1024 * 1024) throw AudioFileTooLong();
      if (size == 0 ||
          !RegExp(
            r'\.(wav|mp3|m4a)$',
            caseSensitive: false,
          ).hasMatch(file.name)) {
        throw const VtransApiException(VtransErrorCode.invalidAudio);
      }
      return AudioClip._(file.name, await file.readAsBytes(), 0);
    }
    if (await file.length() > VtransApiClient.maxUploadBytes) {
      throw const VtransApiException(VtransErrorCode.audioTooLarge);
    }
    return parse(file.name, await file.readAsBytes());
  }

  static AudioClip parse(String name, Uint8List bytes) {
    VtransApiClient.validateWavBytes(bytes);
    final duration = WavCodec.estimateDurationSeconds(bytes);
    if (duration == null || duration <= 0) {
      throw const VtransApiException(VtransErrorCode.invalidAudio);
    }
    if (duration > 60) throw AudioFileTooLong();
    return AudioClip._(name, bytes, duration);
  }
}
