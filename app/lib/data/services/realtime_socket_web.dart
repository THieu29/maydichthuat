import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'supabase_gateway.dart';

Future<RealtimeSocket> connectRealtimeSocket(Uri uri) {
  final socket = web.WebSocket(uri.toString());
  final controller = StreamController<String>.broadcast();
  final opened = Completer<RealtimeSocket>();
  var closed = false;

  late final JSFunction onOpen;
  late final JSFunction onMessage;
  late final JSFunction onError;
  late final JSFunction onClose;

  onOpen = ((web.Event _) {
    if (!opened.isCompleted) {
      opened.complete(_WebRealtimeSocket(socket, controller, () => closed = true));
    }
  }).toJS;

  onMessage = ((web.MessageEvent event) {
    final raw = event.data;
    if (raw.isA<JSString>()) {
      if (!controller.isClosed) {
        controller.add((raw as JSString).toDart);
      }
    }
  }).toJS;

  onError = ((web.Event _) {
    final err = StateError('Realtime WebSocket connection error');
    if (!opened.isCompleted) {
      opened.completeError(err);
    } else if (!controller.isClosed && !closed) {
      controller.addError(err);
    }
  }).toJS;

  onClose = ((web.CloseEvent _) {
    closed = true;
    if (!opened.isCompleted) {
      opened.completeError(StateError('Realtime WebSocket closed before open'));
    }
    if (!controller.isClosed) {
      unawaited(controller.close());
    }
  }).toJS;

  socket.addEventListener('open', onOpen);
  socket.addEventListener('message', onMessage);
  socket.addEventListener('error', onError);
  socket.addEventListener('close', onClose);

  return opened.future.timeout(
    const Duration(seconds: 10),
    onTimeout: () {
      closed = true;
      try {
        socket.close();
      } on Object {
        // Ignore close errors after timeout.
      }
      throw TimeoutException('Realtime WebSocket connection timed out');
    },
  );
}

final class _WebRealtimeSocket implements RealtimeSocket {
  _WebRealtimeSocket(this._socket, this._controller, this._markClosed);

  final web.WebSocket _socket;
  final StreamController<String> _controller;
  final void Function() _markClosed;
  bool _closed = false;

  @override
  Stream<String> get messages => _controller.stream;

  @override
  void send(String data) {
    if (_closed || _socket.readyState != web.WebSocket.OPEN) return;
    _socket.send(data.toJS);
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _markClosed();
    try {
      if (_socket.readyState == web.WebSocket.OPEN ||
          _socket.readyState == web.WebSocket.CONNECTING) {
        _socket.close();
      }
    } on Object {
      // Ignore close errors during teardown.
    }
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }
}
