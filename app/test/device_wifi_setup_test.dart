import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vtrans_app/data/services/device_wifi_portal_client.dart';
import 'package:vtrans_app/l10n/app_localizations.dart';
import 'package:vtrans_app/ui/core/theme/app_theme.dart';
import 'package:vtrans_app/ui/features/sessions_devices/device_wifi_setup_dialog.dart';

void main() {
  test('DeviceWifiPortalClient parses scan, info, and connect payloads', () async {
    String? postedBody;
    final mock = MockClient((req) async {
      if (req.url.path == '/api/info') {
        return http.Response(
          jsonEncode({
            'device': 'VTrans Go 3',
            'ap_ssid': 'VTrans-Go3-Setup',
            'ap_ip': '192.168.4.1',
            'saved_ssid': 'Home24',
            'server_url': 'http://192.168.1.10:8000',
            'has_token': true,
            'token_masked': 'vtd_...Xk',
            'sta_connected': false,
            'sta_ip': '',
          }),
          200,
        );
      }
      if (req.url.path == '/api/scan') {
        return http.Response(
          jsonEncode({
            'networks': [
              {'ssid': 'Lab_2.4G', 'rssi': -48, 'secure': true},
              {'ssid': 'OpenCafe', 'rssi': -67, 'secure': false},
            ],
          }),
          200,
        );
      }
      if (req.url.path == '/api/connect' && req.method == 'POST') {
        postedBody = req.body;
        return http.Response(
          jsonEncode({
            'ok': true,
            'ssid': 'Lab_2.4G',
            'ip': '192.168.1.42',
            'message': 'ok',
          }),
          200,
        );
      }
      return http.Response('not found', 404);
    });

    final client = DeviceWifiPortalClient(client: mock);
    final info = await client.fetchInfo();
    expect(info.apSsid, 'VTrans-Go3-Setup');
    expect(info.hasToken, isTrue);

    final nets = await client.scanNetworks();
    expect(nets.length, 2);
    expect(nets.first.ssid, 'Lab_2.4G');
    expect(nets.first.secure, isTrue);

    final res = await client.connectWifi(
      ssid: ' Lab_2.4G ',
      password: 'secret',
      serverUrl: 'http://192.168.1.10:8000',
    );
    expect(res.ok, isTrue);
    expect(res.ip, '192.168.1.42');
    expect(jsonDecode(postedBody!)['ssid'], 'Lab_2.4G');
  });

  testWidgets('DeviceWifiSetupDialog scans, selects SSID, connects, and shows error',
      (tester) async {
    var shouldFail = false;
    final mock = MockClient((req) async {
      if (req.url.path == '/api/scan') {
        return http.Response(
          jsonEncode({
            'networks': [
              {'ssid': 'VTrans_Lab_2G', 'rssi': -45, 'secure': true},
            ],
          }),
          200,
        );
      }
      if (req.url.path == '/api/connect') {
        if (shouldFail) {
          return http.Response(
            jsonEncode({'ok': false, 'error': 'Sai mat khau Wi-Fi'}),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'ok': true,
            'ssid': 'VTrans_Lab_2G',
            'ip': '192.168.3.55',
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final client = DeviceWifiPortalClient(client: mock);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: appTheme(Brightness.light),
        home: Scaffold(body: DeviceWifiSetupDialog(client: client)),
      ),
    );
    await tester.pumpAndSettle();

    // Scan and select scanned network
    await tester.tap(find.byKey(const Key('portal-scan-btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('portal-net-VTrans_Lab_2G')), findsOneWidget);

    await tester.tap(find.byKey(const Key('portal-net-VTrans_Lab_2G')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('portal-password-input')),
      '12345678',
    );

    // First verify error display
    shouldFail = true;
    await tester.tap(find.byKey(const Key('portal-connect-btn')));
    await tester.pumpAndSettle();
    expect(find.text('Sai mat khau Wi-Fi'), findsOneWidget);

    // Then verify success display
    shouldFail = false;
    await tester.tap(find.byKey(const Key('portal-connect-btn')));
    await tester.pumpAndSettle();
    expect(find.textContaining('192.168.3.55'), findsOneWidget);
  });
}
