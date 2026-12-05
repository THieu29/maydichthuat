import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../../domain/wav_codec.dart';
import 'app_audio_recorder.dart';

final class _WebAppAudioRecorder implements AppAudioRecorder {
  web.MediaStream? _stream;
  web.MediaRecorder? _recorder;
  JSObject? _recognition;
  final List<web.BlobPart> _chunks = [];
  final List<String> _committedChunks = [];
  String _sessionFinalText = '';
  String _sessionInterimText = '';
  String _languageCode = 'vi';
  bool _speechAvailable = false;
  bool _recording = false;
  Completer<void>? _speechEndCompleter;
  void Function(String transcript)? _onTranscript;

  @override
  bool get isSupported => web.window.isSecureContext;

  @override
  bool get isRecording => _recording;

  static JSFunction? _speechRecognitionCtor() {
    final win = web.window as JSObject;
    if (win.has('SpeechRecognition')) {
      final ctor = win['SpeechRecognition'];
      if (ctor.isA<JSFunction>()) return ctor as JSFunction;
    }
    if (win.has('webkitSpeechRecognition')) {
      final ctor = win['webkitSpeechRecognition'];
      if (ctor.isA<JSFunction>()) return ctor as JSFunction;
    }
    return null;
  }

  @override
  Future<void> start({
    String languageCode = 'vi',
    void Function(String transcript)? onTranscript,
  }) async {
    if (_recording) return;
    if (!isSupported) {
      throw UnsupportedError('Microphone recording requires a secure context');
    }
    _chunks.clear();
    _committedChunks.clear();
    _sessionFinalText = '';
    _sessionInterimText = '';
    _languageCode = languageCode == 'en' ? 'en' : 'vi';
    _onTranscript = onTranscript;
    _speechAvailable = false;

    final stream = await web.window.navigator.mediaDevices
        .getUserMedia(web.MediaStreamConstraints(audio: true.toJS))
        .toDart;
    final recorder = web.MediaRecorder(stream);
    recorder.ondataavailable = ((web.BlobEvent event) {
      if (event.data.size > 0) {
        _chunks.add(event.data);
      }
    }).toJS;
    _stream = stream;
    _recorder = recorder;
    _recording = true;
    recorder.start();

    _startSpeechRecognition();
  }

  void _startSpeechRecognition() {
    final ctor = _speechRecognitionCtor();
    if (ctor == null || !_recording) return;
    try {
      final recognition = ctor.callAsConstructor<JSObject>();
      recognition['continuous'] = true.toJS;
      recognition['interimResults'] = true.toJS;
      recognition['maxAlternatives'] = 1.toJS;
      recognition['lang'] =
          (_languageCode == 'en' ? 'en-US' : 'vi-VN').toJS;

      recognition['onresult'] = ((JSObject event) {
        _handleSpeechResult(event);
      }).toJS;

      recognition['onerror'] = ((JSObject event) {
        final err = (event['error'] as JSString?)?.toDart ?? '';
        if (err == 'not-allowed' ||
            err == 'service-not-allowed' ||
            err == 'language-not-supported') {
          _recognition = null;
          _speechAvailable = false;
        }
      }).toJS;

      recognition['onend'] = ((JSObject _) {
        _commitSessionSegments();
        if (_recording && identical(_recognition, recognition)) {
          // Chrome stops continuous recognition after brief silence; resume seamlessly.
          Future<void>.delayed(const Duration(milliseconds: 60), () {
            if (_recording) _startSpeechRecognition();
          });
          return;
        }
        final completer = _speechEndCompleter;
        if (completer != null && !completer.isCompleted) {
          completer.complete();
        }
      }).toJS;

      _recognition = recognition;
      _speechAvailable = true;
      recognition.callMethod<JSAny?>('start'.toJS);
    } on Object {
      _recognition = null;
      _speechAvailable = false;
    }
  }

  void _handleSpeechResult(JSObject event) {
    final resultsAny = event['results'];
    if (!resultsAny.isA<JSObject>()) return;
    final results = resultsAny as JSObject;
    final length = (results['length'] as JSNumber?)?.toDartInt ?? 0;
    final finalParts = <String>[];
    final interimParts = <String>[];

    for (var i = 0; i < length; i++) {
      final itemAny = results[i.toString()];
      if (!itemAny.isA<JSObject>()) continue;
      final item = itemAny as JSObject;
      final firstAltAny = item['0'];
      if (!firstAltAny.isA<JSObject>()) continue;
      final firstAlt = firstAltAny as JSObject;
      final chunk = (firstAlt['transcript'] as JSString?)?.toDart.trim() ?? '';
      if (chunk.isEmpty) continue;
      final isFinal = (item['isFinal'] as JSBoolean?)?.toDart ?? false;
      if (isFinal) {
        finalParts.add(chunk);
      } else {
        interimParts.add(chunk);
      }
    }

    _sessionFinalText = finalParts.join(' ').trim();
    _sessionInterimText = interimParts.join(' ').trim();
    final combined = _combinedTranscript(includeInterim: true);
    if (combined.isNotEmpty) {
      _onTranscript?.call(combined);
    }
  }

  void _commitSessionSegments() {
    final piece = _sessionFinalText.isNotEmpty
        ? _sessionFinalText
        : _sessionInterimText;
    if (piece.isNotEmpty) {
      _committedChunks.add(piece);
    }
    _sessionFinalText = '';
    _sessionInterimText = '';
  }

  String _combinedTranscript({required bool includeInterim}) {
    final parts = <String>[
      ..._committedChunks,
      if (_sessionFinalText.isNotEmpty) _sessionFinalText,
      if (includeInterim &&
          _sessionFinalText.isEmpty &&
          _sessionInterimText.isNotEmpty)
        _sessionInterimText
      else if (includeInterim &&
          _sessionFinalText.isNotEmpty &&
          _sessionInterimText.isNotEmpty)
        _sessionInterimText,
    ];
    return parts.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  @override
  Future<RecordedClip> stop() async {
    final recorder = _recorder;
    if (recorder == null || !_recording) {
      throw StateError('Recorder is not active');
    }
    final stopped = Completer<void>();
    recorder.onstop = ((web.Event _) {
      if (!stopped.isCompleted) stopped.complete();
    }).toJS;
    recorder.onerror = ((web.Event _) {
      if (!stopped.isCompleted) {
        stopped.completeError(StateError('Recording failed'));
      }
    }).toJS;

    _recording = false;

    final recognition = _recognition;
    if (recognition != null) {
      _speechEndCompleter = Completer<void>();
      try {
        recognition.callMethod<JSAny?>('stop'.toJS);
      } on Object {
        if (!_speechEndCompleter!.isCompleted) {
          _speechEndCompleter!.complete();
        }
      }
    }

    if (recorder.state != 'inactive') {
      recorder.stop();
      await stopped.future;
    }

    if (_speechEndCompleter != null && !_speechEndCompleter!.isCompleted) {
      await _speechEndCompleter!.future.timeout(
        const Duration(milliseconds: 650),
        onTimeout: () {},
      );
    }
    _commitSessionSegments();
    final transcript = _combinedTranscript(includeInterim: true);

    _releaseMedia();

    final mime = recorder.mimeType.isEmpty ? 'audio/webm' : recorder.mimeType;
    final blob = web.Blob(_chunks.toJS, web.BlobPropertyBag(type: mime));
    _chunks.clear();
    final arrayBuffer = await blob.arrayBuffer().toDart;

    final ctx = web.AudioContext();
    try {
      final decoded = await ctx.decodeAudioData(arrayBuffer).toDart;
      final channels = decoded.numberOfChannels;
      final frames = decoded.length;
      if (channels <= 0 || frames <= 0) {
        throw const FormatException('Recorded clip is empty');
      }
      final mono = Float64List(frames);
      for (var ch = 0; ch < channels; ch++) {
        final data = decoded.getChannelData(ch).toDart;
        for (var i = 0; i < frames; i++) {
          mono[i] += data[i];
        }
      }
      if (channels > 1) {
        for (var i = 0; i < frames; i++) {
          mono[i] /= channels;
        }
      }
      final wav = WavCodec.encodePcm16Mono(
        mono,
        sourceSampleRate: decoded.sampleRate.round(),
        targetSampleRate: WavCodec.defaultSampleRate,
      );
      if (wav.length <= WavCodec.headerBytes) {
        throw const FormatException('Recorded clip is empty');
      }
      return RecordedClip(
        wavBytes: wav,
        durationSeconds: decoded.duration,
        transcript: transcript.isEmpty ? null : transcript,
        sourceLang: _languageCode,
        speechRecognitionAvailable: _speechAvailable,
      );
    } finally {
      await ctx.close().toDart;
    }
  }

  @override
  Future<void> cancel() async {
    _recording = false;
    final recorder = _recorder;
    if (recorder != null && recorder.state != 'inactive') {
      try {
        recorder.stop();
      } on Object {
        // Best-effort shutdown.
      }
    }
    final recognition = _recognition;
    _recognition = null;
    if (recognition != null) {
      try {
        recognition.callMethod<JSAny?>('abort'.toJS);
      } on Object {
        // Best-effort shutdown.
      }
    }
    _chunks.clear();
    _committedChunks.clear();
    _sessionFinalText = '';
    _sessionInterimText = '';
    _onTranscript = null;
    _speechEndCompleter = null;
    _releaseMedia();
  }

  void _releaseMedia() {
    final stream = _stream;
    _stream = null;
    _recorder = null;
    _recognition = null;
    _onTranscript = null;
    _speechEndCompleter = null;
    if (stream == null) return;
    for (final track in stream.getTracks().toDart) {
      track.stop();
    }
  }

  @override
  Future<void> dispose() => cancel();
}

AppAudioRecorder createAppAudioRecorder() => _WebAppAudioRecorder();
