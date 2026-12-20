import 'oauth_launcher_stub.dart'
    if (dart.library.io) 'oauth_launcher_io.dart'
    if (dart.library.js_interop) 'oauth_launcher_web.dart' as platform;

final class OAuthCallbackPayload {
  const OAuthCallbackPayload({
    this.accessToken,
    this.refreshToken,
    this.error,
    this.errorDescription,
  });

  final String? accessToken;
  final String? refreshToken;
  final String? error;
  final String? errorDescription;

  bool get hasSession =>
      (accessToken?.trim().isNotEmpty ?? false) ||
      (refreshToken?.trim().isNotEmpty ?? false);

  bool get hasError =>
      (error?.trim().isNotEmpty ?? false) ||
      (errorDescription?.trim().isNotEmpty ?? false);

  static OAuthCallbackPayload? tryParse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final query = trimmed.startsWith('#') || trimmed.startsWith('?')
        ? trimmed.substring(1)
        : trimmed;
    if (query.isEmpty ||
        (!query.contains('access_token=') &&
            !query.contains('refresh_token=') &&
            !query.contains('error='))) {
      return null;
    }
    final params = Uri.splitQueryString(query);
    final payload = OAuthCallbackPayload(
      accessToken: params['access_token'],
      refreshToken: params['refresh_token'],
      error: params['error'],
      errorDescription: params['error_description'],
    );
    return (payload.hasSession || payload.hasError) ? payload : null;
  }
}

OAuthCallbackPayload? consumePendingOAuthCallback() =>
    platform.consumePendingOAuthCallback();

Future<OAuthCallbackPayload?> launchOAuthFlow(
  Uri Function(Uri redirectTo) buildAuthorizeUri,
) => platform.launchOAuthFlow(buildAuthorizeUri);
