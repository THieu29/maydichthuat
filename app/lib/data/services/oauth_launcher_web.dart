import 'package:web/web.dart' as web;

import 'oauth_launcher.dart';

const String _storageKey = 'vtrans.oauth_callback.v1';

OAuthCallbackPayload? consumePendingOAuthCallback() {
  try {
    final stored = web.window.sessionStorage.getItem(_storageKey);
    if (stored != null && stored.trim().isNotEmpty) {
      web.window.sessionStorage.removeItem(_storageKey);
      return OAuthCallbackPayload.tryParse(stored);
    }
    final hash = web.window.location.hash;
    final search = web.window.location.search;
    final raw = (hash.contains('access_token=') || hash.contains('error='))
        ? hash
        : (search.contains('access_token=') || search.contains('error='))
        ? search
        : '';
    if (raw.isEmpty) return null;
    web.window.history.replaceState(
      null,
      '',
      '${web.window.location.pathname}#/signin',
    );
    return OAuthCallbackPayload.tryParse(raw);
  } on Object {
    return null;
  }
}

Future<OAuthCallbackPayload?> launchOAuthFlow(
  Uri Function(Uri redirectTo) buildAuthorizeUri,
) async {
  final redirectTo = Uri.parse(
    '${web.window.location.origin}${web.window.location.pathname}',
  );
  final authorizeUri = buildAuthorizeUri(redirectTo);
  web.window.location.assign(authorizeUri.toString());
  return null;
}
