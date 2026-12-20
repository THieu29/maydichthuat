import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'oauth_launcher.dart';

OAuthCallbackPayload? consumePendingOAuthCallback() => null;

const String _callbackHtml = '''<!DOCTYPE html>
<html>
<head><meta charset="utf-8"><title>Vi - En Translate</title></head>
<body style="font-family:system-ui,sans-serif;text-align:center;padding:48px;">
<p id="msg">Completing sign-in...</p>
<script>
(function () {
  var raw = window.location.hash || window.location.search || '';
  fetch('/token', {
    method: 'POST',
    headers: {'Content-Type': 'text/plain'},
    body: raw
  }).then(function () {
    document.getElementById('msg').textContent = 'Sign-in complete. You can close this tab.';
  }).catch(function () {
    document.getElementById('msg').textContent = 'Could not complete sign-in. Return to the app and retry.';
  });
})();
</script>
</body>
</html>''';

Future<void> _openSystemBrowser(Uri uri) async {
  final target = uri.toString();
  if (Platform.isWindows) {
    await Process.start('rundll32', ['url.dll,FileProtocolHandler', target]);
  } else if (Platform.isMacOS) {
    await Process.start('open', [target]);
  } else {
    await Process.start('xdg-open', [target]);
  }
}

Future<OAuthCallbackPayload?> launchOAuthFlow(
  Uri Function(Uri redirectTo) buildAuthorizeUri,
) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final completer = Completer<OAuthCallbackPayload?>();
  final sub = server.listen((request) async {
    try {
      if (request.uri.path == '/callback') {
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.html
          ..write(_callbackHtml);
        await request.response.close();
        return;
      }
      if (request.uri.path == '/token' && request.method == 'POST') {
        final body = await utf8.decoder.bind(request).join();
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.text
          ..write('ok');
        await request.response.close();
        if (!completer.isCompleted) {
          completer.complete(
            OAuthCallbackPayload.tryParse(body) ??
                const OAuthCallbackPayload(error: 'missing_oauth_token'),
          );
        }
        return;
      }
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
    } on Object {
      try {
        await request.response.close();
      } on Object {
        // Ignore response close errors.
      }
    }
  });

  try {
    final redirectTo = Uri.parse('http://127.0.0.1:${server.port}/callback');
    final authorizeUri = buildAuthorizeUri(redirectTo);
    await _openSystemBrowser(authorizeUri);
    return await completer.future.timeout(const Duration(minutes: 3));
  } finally {
    await sub.cancel();
    await server.close(force: true);
  }
}
