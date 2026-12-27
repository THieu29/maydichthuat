import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/app_config.dart';
import '../../domain/models/models.dart';
import '../../domain/turn_feed_merger.dart';
import '../repositories/auth_repository.dart';
import 'vtrans_api_client.dart';

abstract interface class RealtimeSocket {
  Stream<String> get messages;
  void send(String data);
  Future<void> close();
}

typedef RealtimeSocketConnector = Future<RealtimeSocket> Function(Uri uri);

final class SupabaseGateway implements AuthRepository {
  SupabaseGateway({
    required String supabaseUrl,
    required String publishableKey,
    http.Client? client,
    this.realtimeConnector,
  }) : _baseUri = _parseBaseUri(supabaseUrl),
       _publishableKey = _validateKey(publishableKey),
       _client = client ?? http.Client();

  static const sessionColumns =
      'id,owner,title,translate_mode,history_turns,lang_lock,created_at,'
      'ended_at,summary,minutes_md,summarized_at';
  static const speakerColumns =
      'id,owner,name,role,lang,emb_model,enroll_seconds,created_at';
  static const deviceColumns =
      'id,owner,name,active_session_id,enroll_speaker_id,last_seen';
  static const turnColumns =
      'id,session_id,idx,device_id,speaker_id,speaker_name,speaker_role,'
      'spk_score,spk_margin,src_lang,'
      'tgt_lang,lid_method,audio_path,duration_s,asr_text,translation,mode,'
      'stt_model,llm_model,glossary_hits,t_vad_ms,t_spk_ms,t_stt_ms,t_mt_ms,'
      't_total_ms,status,error,reply_to_turn_id,created_at';
  static const glossaryColumns =
      'id,vi,en,abbr,aliases_vi,aliases_en,category,note,owner';

  final Uri _baseUri;
  final String _publishableKey;
  final http.Client _client;
  final RealtimeSocketConnector? realtimeConnector;
  final _userController = StreamController<String?>.broadcast();

  String? _accessToken;
  String? _refreshToken;
  String? _userId;
  String? _mySpeakerId;
  String? get mySpeakerId => _mySpeakerId;

  void _readIdentity(Object? user) {
    final metadata = user is Map<String, dynamic> ? user['user_metadata'] : null;
    final value = metadata is Map<String, dynamic> ? metadata['vtrans_speaker_id'] : null;
    _mySpeakerId = value is String && value.isNotEmpty ? value : null;
  }

  Future<void> setMySpeaker(String? id) async {
    final account = _userId;
    final response = await _send(
      () => _client.put(
        _uri('/auth/v1/user'),
        headers: _headers(jsonBody: true),
        body: jsonEncode({'data': {'vtrans_speaker_id': id}}),
      ),
    );
    final user = _decodeObject(response);
    if (account == null || _userId != account || user['id'] != account) {
      throw const VtransApiException(VtransErrorCode.sessionExpired);
    }
    _readIdentity(user);
    if (_mySpeakerId != id) {
      throw const VtransApiException(VtransErrorCode.requestFailed);
    }
  }

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;

  @override
  String? get userId => _userId;

  @override
  Stream<String?> get userChanges => _userController.stream;

  static Uri _parseBaseUri(String raw) {
    if (AppConfig.validateEndpointUrl(raw) != null) {
      throw const FormatException('Unsafe Supabase URL');
    }
    return Uri.parse(raw.trim().replaceAll(RegExp(r'/+$'), ''));
  }

  static String _validateKey(String raw) {
    final trimmed = raw.trim();
    if (!AppConfig.isPublicKey(trimmed)) {
      throw const FormatException('Unsafe Supabase key');
    }
    return trimmed;
  }

  Uri _uri(String path, [Map<String, String>? query]) => _baseUri.replace(
    path: '${_baseUri.path}$path',
    queryParameters: query == null || query.isEmpty ? null : query,
  );

  Map<String, String> _headers({
    bool requireAuth = true,
    bool jsonBody = false,
    String? prefer,
  }) {
    final token = _accessToken;
    if (requireAuth && (token == null || token.isEmpty)) {
      throw const VtransApiException(
        VtransErrorCode.sessionExpired,
        statusCode: 401,
      );
    }
    return {
      'apikey': _publishableKey,
      'Authorization': 'Bearer ${token ?? _publishableKey}',
      'Accept': 'application/json',
      if (jsonBody) 'Content-Type': 'application/json',
      'Prefer': ?prefer,
    };
  }

  @override
  Future<void> signIn(String email, String password) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@') || password.isEmpty) {
      throw const VtransApiException(
        VtransErrorCode.sessionExpired,
        statusCode: 400,
      );
    }
    final response = await _send(
      () => _client.post(
        _uri('/auth/v1/token', const {'grant_type': 'password'}),
        headers: _headers(requireAuth: false, jsonBody: true),
        body: jsonEncode({'email': cleanEmail, 'password': password}),
      ),
    );
    final map = _decodeObject(response);
    final token = map['access_token'];
    final refresh = map['refresh_token'];
    final user = map['user'];
    final uid = user is Map<String, dynamic> ? user['id'] : null;
    if (token is! String ||
        token.trim().isEmpty ||
        uid is! String ||
        uid.trim().isEmpty) {
      throw VtransApiException(
        VtransErrorCode.requestFailed,
        statusCode: response.statusCode,
      );
    }
    _accessToken = token.trim();
    _refreshToken = refresh is String && refresh.trim().isNotEmpty
        ? refresh.trim()
        : null;
    _userId = uid.trim();
    _readIdentity(user);
    _userController.add(_userId);
  }

  @override
  Future<bool> signUp(String email, String password) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@') || password.isEmpty) {
      throw const VtransApiException(
        VtransErrorCode.sessionExpired,
        statusCode: 400,
      );
    }
    final response = await _send(
      () => _client.post(
        _uri('/auth/v1/signup'),
        headers: _headers(requireAuth: false, jsonBody: true),
        body: jsonEncode({'email': cleanEmail, 'password': password}),
      ),
    );
    final map = _decodeObject(response);
    final token = map['access_token'];
    final refresh = map['refresh_token'];
    final user = map['user'];
    final uid = user is Map<String, dynamic> ? user['id'] : null;
    if (token is String &&
        token.trim().isNotEmpty &&
        uid is String &&
        uid.trim().isNotEmpty) {
      _accessToken = token.trim();
      _refreshToken = refresh is String && refresh.trim().isNotEmpty
          ? refresh.trim()
          : null;
      _userId = uid.trim();
      _readIdentity(user);
      _userController.add(_userId);
      return true;
    }
    return false;
  }

  Future<bool> restoreSession({required String refreshToken}) async {
    final clean = refreshToken.trim();
    if (clean.isEmpty) return false;
    try {
      final response = await _send(
        () => _client.post(
          _uri('/auth/v1/token', const {'grant_type': 'refresh_token'}),
          headers: _headers(requireAuth: false, jsonBody: true),
          body: jsonEncode({'refresh_token': clean}),
        ),
      );
      final map = _decodeObject(response);
      final token = map['access_token'];
      final user = map['user'];
      final uid = user is Map<String, dynamic> ? user['id'] : null;
      if (token is! String ||
          token.trim().isEmpty ||
          uid is! String ||
          uid.trim().isEmpty) {
        return false;
      }
      final nextRefresh = map['refresh_token'];
      _accessToken = token.trim();
      _refreshToken = nextRefresh is String && nextRefresh.trim().isNotEmpty
          ? nextRefresh.trim()
          : clean;
      _userId = uid.trim();
      _readIdentity(user);
      _userController.add(_userId);
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> signInWithOAuth(OAuthProvider provider) =>
      throw UnsupportedError('Use AppSessionCoordinator for OAuth redirects');

  Uri buildOAuthAuthorizeUri(
    OAuthProvider provider, {
    required Uri redirectTo,
  }) {
    final target = redirectTo.toString().trim();
    if (AppConfig.validateEndpointUrl(target) != null) {
      throw const FormatException('Unsafe OAuth redirect URL');
    }
    return _uri('/auth/v1/authorize', {
      'provider': provider.name,
      'redirect_to': target,
    });
  }

  Future<bool?> isOAuthProviderEnabled(OAuthProvider provider) async {
    try {
      final response = await _send(
        () => _client.get(
          _uri('/auth/v1/settings'),
          headers: _headers(requireAuth: false),
        ),
      );
      final map = _decodeObject(response);
      final external = map['external'];
      if (external is Map<String, dynamic>) {
        final flag = external[provider.name];
        if (flag is bool) return flag;
      }
      return null;
    } on Object {
      return null;
    }
  }

  Future<bool> completeOAuthSession({
    required String accessToken,
    String? refreshToken,
  }) async {
    final cleanAccess = accessToken.trim();
    final cleanRefresh = refreshToken?.trim();
    if (cleanAccess.isNotEmpty) {
      try {
        final response = await _send(
          () => _client.get(
            _uri('/auth/v1/user'),
            headers: {
              'apikey': _publishableKey,
              'Authorization': 'Bearer $cleanAccess',
              'Accept': 'application/json',
            },
          ),
        );
        final map = _decodeObject(response);
        final uid = map['id'];
        if (uid is String && uid.trim().isNotEmpty) {
          _accessToken = cleanAccess;
          _refreshToken =
              (cleanRefresh != null && cleanRefresh.isNotEmpty)
                  ? cleanRefresh
                  : null;
          _userId = uid.trim();
          _readIdentity(map);
          _userController.add(_userId);
          return true;
        }
      } on Object {
        // Fall through to refresh-token recovery if available.
      }
    }
    if (cleanRefresh != null && cleanRefresh.isNotEmpty) {
      return restoreSession(refreshToken: cleanRefresh);
    }
    return false;
  }

  @override
  Future<void> signOut() async {
    final hadToken = _accessToken != null;
    final headers = hadToken
        ? _headers(requireAuth: true)
        : _headers(requireAuth: false);
    _accessToken = null;
    _refreshToken = null;
    _userId = null;
    _mySpeakerId = null;
    _userController.add(null);
    if (hadToken) {
      try {
        await _client.post(_uri('/auth/v1/logout'), headers: headers);
      } on Object {
        // Local session state is already cleared.
      }
    }
  }

  Future<List<Session>> sessions() async {
    final response = await _send(
      () => _client.get(
        _uri('/rest/v1/sessions', const {
          'select': sessionColumns,
          'order': 'created_at.desc',
        }),
        headers: _headers(),
      ),
    );
    return _decodeList(response, Session.fromJson);
  }

  Future<List<Device>> devices() async {
    final response = await _send(
      () => _client.get(
        _uri('/rest/v1/devices', const {
          'select': deviceColumns,
          'order': 'last_seen.desc.nullslast',
        }),
        headers: _headers(),
      ),
    );
    return _decodeList(response, Device.fromJson);
  }

  Future<List<Speaker>> speakers() async {
    final response = await _send(
      () => _client.get(
        _uri('/rest/v1/speakers', const {
          'select': speakerColumns,
          'order': 'created_at.asc',
        }),
        headers: _headers(),
      ),
    );
    return _decodeList(response, Speaker.fromJson);
  }

  Future<Set<String>> sessionSpeakerIds(String sessionId) async {
    final response = await _send(
      () => _client.get(
        _uri('/rest/v1/session_speakers', {
          'select': 'speaker_id',
          'session_id': 'eq.${sessionId.trim()}',
        }),
        headers: _headers(),
      ),
    );
    final rows = _decodeRawList(response);
    return Set<String>.unmodifiable(
      rows.map((row) {
        final id = row['speaker_id'];
        if (id is! String || id.isEmpty) {
          throw const FormatException('Invalid speaker_id');
        }
        return id;
      }),
    );
  }

  Future<void> attachSpeaker(String sessionId, String speakerId) async {
    await _send(
      () => _client.post(
        _uri('/rest/v1/session_speakers'),
        headers: _headers(
          jsonBody: true,
          prefer: 'resolution=ignore-duplicates,return=minimal',
        ),
        body: jsonEncode({
          'session_id': sessionId.trim(),
          'speaker_id': speakerId.trim(),
        }),
      ),
    );
  }

  Future<Speaker> createSpeaker({
    required String name,
    required String role,
    required String lang,
  }) async {
    final cleanName = name.trim();
    final cleanRole = role.trim();
    if (cleanName.isEmpty ||
        cleanName.length > 100 ||
        cleanRole.isEmpty ||
        cleanRole.length > 60 ||
        !const ['vi', 'en', 'auto'].contains(lang)) {
      throw const FormatException('Invalid speaker fields');
    }
    final response = await _send(
      () => _client.post(
        _uri('/rest/v1/speakers', const {'select': speakerColumns}),
        headers: _headers(jsonBody: true, prefer: 'return=representation'),
        body: jsonEncode({
          'name': cleanName,
          'role': cleanRole,
          'lang': lang,
        }),
      ),
    );
    final list = _decodeList(response, Speaker.fromJson);
    if (list.isEmpty) {
      throw VtransApiException(
        VtransErrorCode.requestFailed,
        statusCode: response.statusCode,
      );
    }
    return list.first;
  }

  Future<void> deleteSpeaker(String speakerId) async {
    final cleanId = speakerId.trim();
    if (cleanId.isEmpty || RegExp(r'[\s,()]').hasMatch(cleanId)) {
      throw const FormatException('Invalid speaker id');
    }
    await _send(
      () => _client.delete(
        _uri('/rest/v1/speakers', {'id': 'eq.$cleanId'}),
        headers: _headers(prefer: 'return=minimal'),
      ),
    );
  }

  Future<Session> saveSession({
    String? id,
    required String title,
    required String mode,
    required int historyTurns,
    String? langLock,
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty ||
        cleanTitle.length > 200 ||
        !const ['independent', 'glossary', 'glossary_history'].contains(mode) ||
        historyTurns < 0 ||
        (langLock != null && !const ['vi', 'en'].contains(langLock))) {
      throw const FormatException('Invalid session fields');
    }
    // RLS grant allows only (title, translate_mode, history_turns, lang_lock).
    final payload = jsonEncode({
      'title': cleanTitle,
      'translate_mode': mode,
      'history_turns': historyTurns,
      'lang_lock': langLock,
    });
    final response = await _send(
      () => id == null
          ? _client.post(
              _uri('/rest/v1/sessions', const {'select': sessionColumns}),
              headers: _headers(
                jsonBody: true,
                prefer: 'return=representation',
              ),
              body: payload,
            )
          : _client.patch(
              _uri('/rest/v1/sessions', {
                'id': 'eq.${id.trim()}',
                'select': sessionColumns,
              }),
              headers: _headers(
                jsonBody: true,
                prefer: 'return=representation',
              ),
              body: payload,
            ),
    );
    final list = _decodeList(response, Session.fromJson);
    if (list.isEmpty) {
      throw VtransApiException(
        VtransErrorCode.notFound,
        statusCode: response.statusCode,
      );
    }
    return list.first;
  }

  Future<void> deleteSessions(List<String> sessionIds) async {
    final cleaned = <String>[];
    final seen = <String>{};
    for (final raw in sessionIds) {
      final id = raw.trim();
      if (id.isEmpty) continue;
      if (RegExp(r'[\s,()]').hasMatch(id)) {
        throw const FormatException('Invalid session id');
      }
      if (seen.add(id)) cleaned.add(id);
    }
    if (cleaned.isEmpty) return;
    const batchSize = 50;
    for (var start = 0; start < cleaned.length; start += batchSize) {
      final end = start + batchSize < cleaned.length
          ? start + batchSize
          : cleaned.length;
      final chunk = cleaned.sublist(start, end);
      final filter = chunk.length == 1
          ? 'eq.${chunk.first}'
          : 'in.(${chunk.join(',')})';
      await _send(
        () => _client.delete(
          _uri('/rest/v1/sessions', {'id': filter}),
          headers: _headers(prefer: 'return=minimal'),
        ),
      );
    }
  }

  Future<Session> saveSessionMinutes({
    required String sessionId,
    required String summary,
    required String minutesMd,
    required DateTime summarizedAt,
  }) => _patchSessionColumns(sessionId, {
    'summary': summary,
    'minutes_md': minutesMd,
    'summarized_at': summarizedAt.toUtc().toIso8601String(),
  });

  Future<Session> clearSessionMinutes(String sessionId) =>
      _patchSessionColumns(sessionId, const {
        'summary': null,
        'minutes_md': null,
        'summarized_at': null,
      });

  Future<Session> _patchSessionColumns(
    String sessionId,
    Map<String, Object?> patch,
  ) async {
    final cleanId = sessionId.trim();
    if (cleanId.isEmpty) {
      throw const FormatException('Missing session id');
    }
    final response = await _send(
      () => _client.patch(
        _uri('/rest/v1/sessions', {
          'id': 'eq.$cleanId',
          'select': sessionColumns,
        }),
        headers: _headers(jsonBody: true, prefer: 'return=representation'),
        body: jsonEncode(patch),
      ),
    );
    final list = _decodeList(response, Session.fromJson);
    if (list.isEmpty) {
      throw VtransApiException(
        VtransErrorCode.notFound,
        statusCode: response.statusCode,
      );
    }
    return list.first;
  }

  Future<List<Turn>> turns(
    String sessionId, {
    int? beforeIndex,
    int limit = 50,
  }) async {
    final query = <String, String>{
      'select': turnColumns,
      'session_id': 'eq.${sessionId.trim()}',
      if (beforeIndex != null) 'idx': 'lt.$beforeIndex',
      'order': 'idx.desc',
      'limit': '$limit',
    };
    final response = await _send(
      () => _client.get(_uri('/rest/v1/turns', query), headers: _headers()),
    );
    final rows = _decodeList(response, Turn.fromJson);
    return TurnFeedMerger.merge(const [], rows);
  }

  Future<Turn> createTurn({
    required String sessionId,
    required int idx,
    String? deviceId,
    String? speakerId,
    String? srcLang,
    String? tgtLang,
    String? lidMethod,
    double? durationS,
    String? asrText,
    String? translation,
    String? mode,
    List<List<String>> glossaryHits = const [],
    int? tMtMs,
    int? tTotalMs,
    required String status,
    String? error,
    String? replyToTurnId,
  }) async {
    final cleanSession = sessionId.trim();
    if (cleanSession.isEmpty || idx < 0) {
      throw const FormatException('Invalid turn fields');
    }
    // Only send columns explicitly granted to `authenticated` on `public.turns`.
    final payload = <String, Object?>{
      'session_id': cleanSession,
      'idx': idx,
      'device_id': deviceId,
      'speaker_id': speakerId,
      'src_lang': srcLang,
      'tgt_lang': tgtLang,
      'lid_method': lidMethod,
      'duration_s': durationS,
      'asr_text': asrText,
      'translation': translation,
      'mode': mode,
      'glossary_hits': glossaryHits,
      't_mt_ms': tMtMs,
      't_total_ms': tTotalMs,
      'status': status,
      'error': error,
      if (replyToTurnId != null && replyToTurnId.trim().isNotEmpty)
        'reply_to_turn_id': replyToTurnId.trim(),
    };
    final response = await _send(
      () => _client.post(
        _uri('/rest/v1/turns', const {'select': turnColumns}),
        headers: _headers(jsonBody: true, prefer: 'return=representation'),
        body: jsonEncode(payload),
      ),
    );
    final list = _decodeList(response, Turn.fromJson);
    if (list.isEmpty) {
      throw VtransApiException(
        VtransErrorCode.requestFailed,
        statusCode: response.statusCode,
      );
    }
    return list.first;
  }

  Future<void> deleteTurn(String turnId) async {
    final cleanId = turnId.trim();
    if (cleanId.isEmpty || RegExp(r'[\s,()]').hasMatch(cleanId)) {
      throw const FormatException('Invalid turn id');
    }
    await _send(
      () => _client.delete(
        _uri('/rest/v1/turns', {'id': 'eq.$cleanId'}),
        headers: _headers(prefer: 'return=minimal'),
      ),
    );
  }

  Future<List<GlossaryTerm>> glossary() async {
    final response = await _send(
      () => _client.get(
        _uri('/rest/v1/glossary_terms', const {
          'select': glossaryColumns,
          'order': 'id.asc',
          'limit': '1000',
        }),
        headers: _headers(),
      ),
    );
    return _decodeList(response, GlossaryTerm.fromJson);
  }

  Future<GlossaryTerm> createGlossaryTerm({
    String? abbreviation,
    required String en,
    required String vi,
  }) async {
    final valid = GlossaryTerm.validateInput(
      abbreviation: abbreviation,
      en: en,
      vi: vi,
    );
    final response = await _send(
      () => _client.post(
        _uri('/rest/v1/glossary_terms', const {'select': glossaryColumns}),
        headers: _headers(jsonBody: true, prefer: 'return=representation'),
        body: jsonEncode({
          'vi': valid.vi,
          'en': valid.en,
          'abbr': valid.abbr,
          'aliases_en': valid.abbr == null ? const <String>[] : [valid.abbr],
          'aliases_vi': const <String>[],
          'category': null,
          'note': null,
        }),
      ),
    );
    final list = _decodeList(response, GlossaryTerm.fromJson);
    if (list.isEmpty) {
      throw VtransApiException(
        VtransErrorCode.requestFailed,
        statusCode: response.statusCode,
      );
    }
    return list.first;
  }

  Future<GlossaryTerm> updateGlossaryTerm(
    int id, {
    String? abbreviation,
    required String en,
    required String vi,
  }) async {
    if (id <= 0) {
      throw const FormatException('Invalid glossary term id');
    }
    final valid = GlossaryTerm.validateInput(
      abbreviation: abbreviation,
      en: en,
      vi: vi,
    );
    final response = await _send(
      () => _client.patch(
        _uri('/rest/v1/glossary_terms', {
          'id': 'eq.$id',
          'select': glossaryColumns,
        }),
        headers: _headers(jsonBody: true, prefer: 'return=representation'),
        body: jsonEncode({
          'vi': valid.vi,
          'en': valid.en,
          'abbr': valid.abbr,
          'aliases_en': valid.abbr == null ? const <String>[] : [valid.abbr],
        }),
      ),
    );
    final list = _decodeList(response, GlossaryTerm.fromJson);
    if (list.isEmpty) {
      throw VtransApiException(
        VtransErrorCode.notFound,
        statusCode: response.statusCode,
      );
    }
    return list.first;
  }

  Future<void> deleteGlossaryTerm(int id) async {
    if (id <= 0) {
      throw const FormatException('Invalid glossary term id');
    }
    await _send(
      () => _client.delete(
        _uri('/rest/v1/glossary_terms', {'id': 'eq.$id'}),
        headers: _headers(),
      ),
    );
  }

  Future<List<Turn>> searchTurns(String query, {String? sessionId}) async {
    final clean = query.trim();
    if (clean.isEmpty) return const [];
    final response = await _send(
      () => _client.post(
        _uri('/rest/v1/rpc/search_turns'),
        headers: _headers(jsonBody: true),
        body: jsonEncode({
          'q': clean,
          'p_session': sessionId,
          'p_limit': 50,
        }),
      ),
    );
    return _decodeList(response, Turn.fromJson);
  }

  Future<Uri> signAudioUrl(String audioPath, {int expiresIn = 300}) async {
    final clean = audioPath.trim().replaceAll(RegExp(r'^/+'), '');
    final segments = clean.split('/');
    if (clean.isEmpty ||
        segments.any((s) => s.isEmpty || s == '.' || s == '..')) {
      throw const FormatException('Invalid audio path');
    }
    final encoded = segments.map(Uri.encodeComponent).join('/');
    final response = await _send(
      () => _client.post(
        _uri('/storage/v1/object/sign/audio/$encoded'),
        headers: _headers(jsonBody: true),
        body: jsonEncode({'expiresIn': expiresIn}),
      ),
    );
    final map = _decodeObject(response);
    final signed = map['signedURL'] ?? map['signedUrl'];
    if (signed is! String || signed.trim().isEmpty) {
      throw VtransApiException(
        VtransErrorCode.requestFailed,
        statusCode: response.statusCode,
      );
    }
    final relative = signed.startsWith('/storage/v1/')
        ? signed
        : signed.startsWith('/')
        ? '/storage/v1$signed'
        : '/storage/v1/$signed';
    final parsed = Uri.parse(relative);
    return _baseUri.replace(
      path: '${_baseUri.path}${parsed.path}',
      query: parsed.hasQuery ? parsed.query : null,
    );
  }

  Uri realtimeUri() => _baseUri.replace(
    scheme: _baseUri.scheme == 'https' ? 'wss' : 'ws',
    path: '${_baseUri.path}/realtime/v1/websocket',
    queryParameters: {
      'apikey': _publishableKey,
      'vsn': '1.0.0',
    },
  );

  static String buildRealtimeJoinPayload({
    required String sessionId,
    required String accessToken,
    String ref = '1',
  }) => jsonEncode({
    'topic': 'realtime:public:turns:session_id=eq.$sessionId',
    'event': 'phx_join',
    'payload': {
      'config': {
        'broadcast': {'self': false},
        'presence': {'key': ''},
        'postgres_changes': [
          {
            'event': 'INSERT',
            'schema': 'public',
            'table': 'turns',
            'filter': 'session_id=eq.$sessionId',
          },
          {
            'event': 'UPDATE',
            'schema': 'public',
            'table': 'turns',
            'filter': 'session_id=eq.$sessionId',
          },
        ],
      },
      'access_token': accessToken,
    },
    'ref': ref,
  });

  static String buildRealtimeHeartbeatPayload({String ref = 'hb'}) => jsonEncode({
    'topic': 'phoenix',
    'event': 'heartbeat',
    'payload': const <String, Object?>{},
    'ref': ref,
  });

  static Turn? tryParseRealtimeTurn(String rawMessage) {
    final decoded = jsonDecode(rawMessage);
    if (decoded is! Map<String, dynamic>) return null;
    if (decoded['event'] != 'postgres_changes') return null;
    final payload = decoded['payload'];
    if (payload is! Map<String, dynamic>) return null;
    final data = payload['data'];
    final record = data is Map<String, dynamic>
        ? data['record']
        : payload['record'];
    if (record is! Map<String, dynamic>) return null;
    return Turn.fromJson(record);
  }

  Stream<Turn> watchTurns(String sessionId) {
    final connector = realtimeConnector;
    final token = _accessToken;
    if (connector == null || token == null || token.isEmpty) {
      return const Stream<Turn>.empty();
    }
    late final StreamController<Turn> controller;
    RealtimeSocket? socket;
    StreamSubscription<String>? sub;
    Timer? heartbeat;
    var heartbeatSeq = 0;
    controller = StreamController<Turn>(
      onListen: () async {
        try {
          socket = await connector(realtimeUri());
          socket!.send(
            buildRealtimeJoinPayload(
              sessionId: sessionId,
              accessToken: token,
            ),
          );
          heartbeat = Timer.periodic(const Duration(seconds: 25), (_) {
            socket?.send(
              buildRealtimeHeartbeatPayload(ref: 'hb-${++heartbeatSeq}'),
            );
          });
          sub = socket!.messages.listen(
            (frame) {
              try {
                final turn = tryParseRealtimeTurn(frame);
                if (turn != null &&
                    turn.sessionId == sessionId &&
                    !controller.isClosed) {
                  controller.add(turn);
                }
              } on Object catch (error, stackTrace) {
                if (!controller.isClosed) {
                  controller.addError(error, stackTrace);
                }
              }
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!controller.isClosed) {
                controller.addError(error, stackTrace);
              }
            },
          );
        } on Object catch (error, stackTrace) {
          if (!controller.isClosed) {
            controller.addError(error, stackTrace);
          }
        }
      },
      onCancel: () async {
        heartbeat?.cancel();
        heartbeat = null;
        await sub?.cancel();
        await socket?.close();
      },
    );
    return controller.stream;
  }

  Future<void> dispose() async {
    await _userController.close();
  }

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    final http.Response response;
    try {
      response = await call();
    } on VtransApiException {
      rethrow;
    } on Object {
      throw const VtransApiException(VtransErrorCode.requestFailed);
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }
    throw VtransApiException(
      switch (response.statusCode) {
        401 || 403 => VtransErrorCode.sessionExpired,
        404 => VtransErrorCode.notFound,
        409 => VtransErrorCode.deviceConflict,
        _ => VtransErrorCode.requestFailed,
      },
      statusCode: response.statusCode,
    );
  }

  static Map<String, dynamic> _decodeObject(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) return decoded;
    } on Object {
      // Handled below.
    }
    throw VtransApiException(
      VtransErrorCode.requestFailed,
      statusCode: response.statusCode,
    );
  }

  static List<Map<String, dynamic>> _decodeRawList(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is List<dynamic> &&
          decoded.every((Object? item) => item is Map<String, dynamic>)) {
        return decoded.cast<Map<String, dynamic>>();
      }
    } on Object {
      // Handled below.
    }
    throw VtransApiException(
      VtransErrorCode.requestFailed,
      statusCode: response.statusCode,
    );
  }

  static List<T> _decodeList<T>(
    http.Response response,
    T Function(Map<String, dynamic>) parse,
  ) {
    final raw = _decodeRawList(response);
    try {
      return List<T>.unmodifiable(raw.map(parse));
    } on FormatException {
      throw VtransApiException(
        VtransErrorCode.requestFailed,
        statusCode: response.statusCode,
      );
    }
  }
}
