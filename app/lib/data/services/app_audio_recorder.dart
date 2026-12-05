import 'dart:typed_data';

import 'app_audio_recorder_stub.dart'
    if (dart.library.js_interop) 'app_audio_recorder_web.dart' as impl;

/// Recorded 16 kHz mono PCM16 WAV clip plus optional client speech transcript.
final class RecordedClip {
  const RecordedClip({
    required this.wavBytes,
    required this.durationSeconds,
    this.transcript,
    this.sourceLang,
    this.speechRecognitionAvailable = false,
  });

  final Uint8List wavBytes;
  final double durationSeconds;
  final String? transcript;
  final String? sourceLang;
  final bool speechRecognitionAvailable;
}

/// Platform abstraction for capturing microphone audio directly in the app.
abstract interface class AppAudioRecorder {
  bool get isSupported;
  bool get isRecording;

  Future<void> start({
    String languageCode = 'vi',
    void Function(String transcript)? onTranscript,
  });
  Future<RecordedClip> stop();
  Future<void> cancel();
  Future<void> dispose();
}

AppAudioRecorder createAppAudioRecorder() => impl.createAppAudioRecorder();
