import 'dart:typed_data';
import 'dart:ui' show VoidCallback;

import 'app_audio_player.dart';

final class _StubAppAudioPlayer implements AppAudioPlayer {
  @override
  Future<void> playUri(
    Uri uri, {
    double initialFraction = 0.0,
    VoidCallback? onEnded,
    void Function(double progress)? onProgress,
  }) async {}

  @override
  Future<void> playBytes(
    Uint8List wavBytes, {
    double initialFraction = 0.0,
    VoidCallback? onEnded,
    void Function(double progress)? onProgress,
  }) async {}

  @override
  Future<void> seek(double fraction) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

AppAudioPlayer createAppAudioPlayer() => _StubAppAudioPlayer();
