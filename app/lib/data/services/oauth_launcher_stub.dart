import 'oauth_launcher.dart';

OAuthCallbackPayload? consumePendingOAuthCallback() => null;

Future<OAuthCallbackPayload?> launchOAuthFlow(
  Uri Function(Uri redirectTo) buildAuthorizeUri,
) => Future<OAuthCallbackPayload?>.error(
  UnsupportedError('OAuth sign-in is unavailable on this platform'),
);
