import 'supabase_gateway.dart';

Future<RealtimeSocket> connectRealtimeSocket(Uri uri) =>
    Future<RealtimeSocket>.error(
      UnsupportedError('Realtime WebSocket is unavailable on this platform'),
    );
