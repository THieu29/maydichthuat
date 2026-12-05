import 'dart:typed_data';
import 'dart:ui' show VoidCallback;

import 'app_audio_player_stub.dart'
    if (dart.library.js_interop) 'app_audio_player_web.dart' as impl;

/// Platform abstraction for playing and seeking original turn WAV audio or signed URLs.
abstract interface class AppAudioPlayer {
  Future<void> playUri(
    Uri uri, {
    double initialFraction = 0.0,
    VoidCallback? onEnded,
    void Function(double progress)? onProgress,
  });
  Future<void> playBytes(
    Uint8List wavBytes, {
    double initialFraction = 0.0,
    VoidCallback? onEnded,
    void Function(double progress)? onProgress,
  });
  Future<void> seek(double fraction);
  Future<void> stop();
  Future<void> dispose();
}

AppAudioPlayer createAppAudioPlayer() => impl.createAppAudioPlayer();
