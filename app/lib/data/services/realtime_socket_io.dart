import 'dart:async';
import 'dart:io';

import 'supabase_gateway.dart';

Future<RealtimeSocket> connectRealtimeSocket(Uri uri) async {
  final socket = await WebSocket.connect(
    uri.toString(),
  ).timeout(const Duration(seconds: 10));
  return _IoRealtimeSocket(socket);
}

final class _IoRealtimeSocket implements RealtimeSocket {
  _IoRealtimeSocket(this._socket)
    : _messages = _socket
          .where((event) => event is String)
          .cast<String>()
          .asBroadcastStream();

  final WebSocket _socket;
  final Stream<String> _messages;
  bool _closed = false;

  @override
  Stream<String> get messages => _messages;

  @override
  void send(String data) {
    if (_closed || _socket.readyState != WebSocket.open) return;
    _socket.add(data);
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      await _socket.close();
    } on Object {
      // Ignore socket close errors during teardown.
    }
  }
}
