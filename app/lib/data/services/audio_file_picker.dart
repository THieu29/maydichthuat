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

  static Future<AudioClip?> pick() async {
    final file = await openFile(
      acceptedTypeGroups: [
        const XTypeGroup(
          label: 'WAV',
          extensions: ['wav'],
          uniformTypeIdentifiers: ['com.microsoft.waveform-audio'],
        ),
      ],
    );
    if (file == null) return null;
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
