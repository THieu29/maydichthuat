import 'app_audio_recorder.dart';

final class _StubAppAudioRecorder implements AppAudioRecorder {
  @override
  bool get isSupported => false;

  @override
  bool get isRecording => false;

  @override
  Future<void> start({
    String languageCode = 'vi',
    void Function(String transcript)? onTranscript,
  }) {
    throw UnsupportedError('In-app recording is unsupported on this platform');
  }

  @override
  Future<RecordedClip> stop() {
    throw UnsupportedError('In-app recording is unsupported on this platform');
  }

  @override
  Future<void> cancel() async {}

  @override
  Future<void> dispose() async {}
}

AppAudioRecorder createAppAudioRecorder() => _StubAppAudioRecorder();
