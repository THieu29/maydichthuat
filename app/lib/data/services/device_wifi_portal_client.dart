import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

final class DevicePortalInfo {
  const DevicePortalInfo({
    required this.device,
    required this.apSsid,
    required this.apIp,
    required this.savedSsid,
    required this.serverUrl,
    required this.hasToken,
    required this.tokenMasked,
    required this.staConnected,
    required this.staIp,
  });

  final String device;
  final String apSsid;
  final String apIp;
  final String savedSsid;
  final String serverUrl;
  final bool hasToken;
  final String tokenMasked;
  final bool staConnected;
  final String staIp;

  factory DevicePortalInfo.fromJson(Map<String, dynamic> json) =>
      DevicePortalInfo(
        device: (json['device'] ?? 'VTrans Go 3').toString(),
        apSsid: (json['ap_ssid'] ?? 'VTrans-Go3-Setup').toString(),
        apIp: (json['ap_ip'] ?? '192.168.4.1').toString(),
        savedSsid: (json['saved_ssid'] ?? '').toString(),
        serverUrl: (json['server_url'] ?? '').toString(),
        hasToken: json['has_token'] == true,
        tokenMasked: (json['token_masked'] ?? '').toString(),
        staConnected: json['sta_connected'] == true,
        staIp: (json['sta_ip'] ?? '').toString(),
      );
}

final class WifiScanNetwork {
  const WifiScanNetwork({
    required this.ssid,
    required this.rssi,
    required this.secure,
  });

  final String ssid;
  final int rssi;
  final bool secure;

  factory WifiScanNetwork.fromJson(Map<String, dynamic> json) =>
      WifiScanNetwork(
        ssid: (json['ssid'] ?? '').toString(),
        rssi: (json['rssi'] as num?)?.toInt() ?? -100,
        secure: json['secure'] != false,
      );
}

final class WifiConnectResult {
  const WifiConnectResult({
    required this.ok,
    this.ssid = '',
    this.ip = '',
    this.message = '',
    this.error = '',
  });

  final bool ok;
  final String ssid;
  final String ip;
  final String message;
  final String error;

  factory WifiConnectResult.fromJson(Map<String, dynamic> json) =>
      WifiConnectResult(
        ok: json['ok'] == true,
        ssid: (json['ssid'] ?? '').toString(),
        ip: (json['ip'] ?? '').toString(),
        message: (json['message'] ?? '').toString(),
        error: (json['error'] ?? '').toString(),
      );
}

final class DeviceWifiPortalClient {
  DeviceWifiPortalClient({
    this.baseUrl = defaultPortalUrl,
    http.Client? client,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null;

  static const String defaultApSsid = 'VTrans-Go3-Setup';
  static const String defaultPortalUrl = 'http://192.168.4.1';

  final String baseUrl;
  final http.Client _client;
  final bool _ownsClient;

  Uri _uri(String path) {
    final normalized = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$normalized$path');
  }

  Future<DevicePortalInfo> fetchInfo() async {
    final res = await _client
        .get(_uri('/api/info'))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode != 200) {
      throw http.ClientException('HTTP ${res.statusCode}', _uri('/api/info'));
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return DevicePortalInfo.fromJson(decoded);
  }

  Future<List<WifiScanNetwork>> scanNetworks() async {
    final res = await _client
        .get(_uri('/api/scan'))
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw http.ClientException('HTTP ${res.statusCode}', _uri('/api/scan'));
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final raw = decoded['networks'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(WifiScanNetwork.fromJson)
        .where((n) => n.ssid.trim().isNotEmpty)
        .toList();
  }

  Future<WifiConnectResult> connectWifi({
    required String ssid,
    required String password,
    String serverUrl = '',
    String token = '',
  }) async {
    final res = await _client
        .post(
          _uri('/api/connect'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'ssid': ssid.trim(),
            'password': password,
            'server_url': serverUrl.trim(),
            'token': token.trim(),
          }),
        )
        .timeout(const Duration(seconds: 20));
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return WifiConnectResult.fromJson(decoded);
  }

  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
