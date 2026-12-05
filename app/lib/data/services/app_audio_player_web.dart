import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui' show VoidCallback;

import 'package:web/web.dart' as web;

import 'app_audio_player.dart';

final class _WebAppAudioPlayer implements AppAudioPlayer {
  web.HTMLAudioElement? _element;
  String? _objectUrl;
  void Function(double progress)? _onProgress;

  @override
  Future<void> playBytes(
    Uint8List wavBytes, {
    double initialFraction = 0.0,
    VoidCallback? onEnded,
    void Function(double progress)? onProgress,
  }) async {
    await stop();
    final blob = web.Blob(
      <web.BlobPart>[wavBytes.toJS].toJS,
      web.BlobPropertyBag(type: 'audio/wav'),
    );
    final url = web.URL.createObjectURL(blob);
    _objectUrl = url;
    await _startUrl(
      url,
      initialFraction: initialFraction,
      onEnded: onEnded,
      onProgress: onProgress,
    );
  }

  @override
  Future<void> playUri(
    Uri uri, {
    double initialFraction = 0.0,
    VoidCallback? onEnded,
    void Function(double progress)? onProgress,
  }) async {
    await stop();
    await _startUrl(
      uri.toString(),
      initialFraction: initialFraction,
      onEnded: onEnded,
      onProgress: onProgress,
    );
  }

  Future<void> _startUrl(
    String src, {
    required double initialFraction,
    VoidCallback? onEnded,
    void Function(double progress)? onProgress,
  }) async {
    final element = _element ??= web.HTMLAudioElement();
    _onProgress = onProgress;
    final startFrac = initialFraction.clamp(0.0, 0.99);
    var appliedInitial = startFrac <= 0.0;

    void applyInitialIfReady() {
      if (appliedInitial) return;
      final dur = element.duration;
      if (dur.isFinite && dur > 0) {
        element.currentTime = startFrac * dur;
        appliedInitial = true;
        onProgress?.call(startFrac);
      }
    }

    element.src = src;
    element.onloadedmetadata = ((web.Event _) {
      applyInitialIfReady();
    }).toJS;
    element.ontimeupdate = ((web.Event _) {
      final dur = element.duration;
      if (dur.isFinite && dur > 0) {
        onProgress?.call((element.currentTime / dur).clamp(0.0, 1.0));
      }
    }).toJS;
    element.onended = ((web.Event _) {
      onProgress?.call(1.0);
      onEnded?.call();
    }).toJS;
    await element.play().toDart;
    applyInitialIfReady();
  }

  @override
  Future<void> seek(double fraction) async {
    final element = _element;
    if (element == null) return;
    final clamped = fraction.clamp(0.0, 1.0);
    final dur = element.duration;
    if (dur.isFinite && dur > 0) {
      element.currentTime = clamped * dur;
      _onProgress?.call(clamped);
    }
  }

  @override
  Future<void> stop() async {
    final element = _element;
    if (element != null) {
      element.pause();
      element.currentTime = 0;
      element.onloadedmetadata = null;
      element.ontimeupdate = null;
      element.onended = null;
      element.removeAttribute('src');
      element.load();
    }
    _onProgress = null;
    final url = _objectUrl;
    if (url != null) {
      web.URL.revokeObjectURL(url);
      _objectUrl = null;
    }
  }

  @override
  Future<void> dispose() async {
    await stop();
    _element = null;
  }
}

AppAudioPlayer createAppAudioPlayer() => _WebAppAudioPlayer();
