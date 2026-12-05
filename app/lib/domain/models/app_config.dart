import 'dart:convert';

final class AppConfig {
  static const defaultSupabaseUrl = 'https://rahgtyduxampufklgbbf.supabase.co';
  static const defaultPublishableKey =
      'sb_publishable_cs7bbYW097bhMusdEP3Kyw_3R4tY584';

  const AppConfig({
    this.supabaseUrl = '',
    this.publishableKey = '',
    this.apiUrl = '',
    this.demo = true,
    this.locale = 'vi',
    this.theme = 'system',
  });
  factory AppConfig.environment() => const AppConfig(
    supabaseUrl: String.fromEnvironment(
      'SUPABASE_URL',
      defaultValue: defaultSupabaseUrl,
    ),
    publishableKey: String.fromEnvironment(
      'SUPABASE_PUBLISHABLE_KEY',
      defaultValue: String.fromEnvironment(
        'SUPABASE_ANON_KEY',
        defaultValue: defaultPublishableKey,
      ),
    ),
    apiUrl: String.fromEnvironment('VTRANS_API_URL'),
  );
  final String supabaseUrl, publishableKey, apiUrl, locale, theme;
  final bool demo;
  bool get supabaseReady =>
      validateEndpointUrl(supabaseUrl) == null && isPublicKey(publishableKey);
  bool get apiReady =>
      apiUrl.isNotEmpty && validateEndpointUrl(apiUrl) == null;
  bool get liveReady => supabaseReady;

  static String? validateEndpointUrl(String input) {
    final uri = Uri.tryParse(input.trim());
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        input.trim().contains(RegExp(r'\s'))) {
      return 'invalidUrl';
    }
    if (uri.scheme == 'https') return null;
    if (uri.scheme == 'http' &&
        (uri.host == 'localhost' || uri.host == '127.0.0.1')) {
      return null;
    }
    return 'httpsRequired';
  }

  /// Accept only public project keys; never persist privileged JWTs or secret keys.
  static bool isPublicKey(String value) {
    if (RegExp(r'^sb_publishable_[A-Za-z0-9_-]+$').hasMatch(value)) return true;
    try {
      final pieces = value.split('.');
      if (pieces.length != 3) return false;
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(pieces[1]))),
      );
      return payload is Map<String, dynamic> && payload['role'] == 'anon';
    } on Object {
      return false;
    }
  }

  AppConfig copyWith({
    String? supabaseUrl,
    String? publishableKey,
    String? apiUrl,
    bool? demo,
    String? locale,
    String? theme,
  }) => AppConfig(
    supabaseUrl: supabaseUrl ?? this.supabaseUrl,
    publishableKey: publishableKey ?? this.publishableKey,
    apiUrl: apiUrl ?? this.apiUrl,
    demo: demo ?? this.demo,
    locale: locale ?? this.locale,
    theme: theme ?? this.theme,
  );
  Map<String, dynamic> toJson() => {
    'supabaseUrl': supabaseUrl,
    'publishableKey': publishableKey,
    'apiUrl': apiUrl,
    'demo': demo,
    'locale': locale,
    'theme': theme,
  };
  factory AppConfig.fromJson(Map<String, dynamic> json) {
    for (final key in [
      'supabaseUrl',
      'publishableKey',
      'apiUrl',
      'locale',
      'theme',
    ]) {
      if (json[key] is! String) throw FormatException('Invalid config $key');
    }
    if (json['demo'] is! bool ||
        !['vi', 'en'].contains(json['locale']) ||
        !['system', 'light', 'dark'].contains(json['theme'])) {
      throw const FormatException('Invalid preferences');
    }
    final config = AppConfig(
      supabaseUrl: json['supabaseUrl'] as String,
      publishableKey: json['publishableKey'] as String,
      apiUrl: json['apiUrl'] as String,
      demo: json['demo'] as bool,
      locale: json['locale'] as String,
      theme: json['theme'] as String,
    );
    if ([
          config.supabaseUrl,
          config.apiUrl,
        ].any((url) => url.isNotEmpty && validateEndpointUrl(url) != null) ||
        (config.publishableKey.isNotEmpty &&
            !isPublicKey(config.publishableKey))) {
      throw const FormatException('Unsafe configuration');
    }
    return config;
  }
}
