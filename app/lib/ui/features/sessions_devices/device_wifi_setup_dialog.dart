import 'package:flutter/material.dart';

import '../../../data/services/device_wifi_portal_client.dart';
import '../../core/l10n.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/morph_icon.dart';

class DeviceWifiSetupDialog extends StatefulWidget {
  const DeviceWifiSetupDialog({
    super.key,
    this.client,
    this.defaultServerUrl = '',
  });

  final DeviceWifiPortalClient? client;
  final String defaultServerUrl;

  @override
  State<DeviceWifiSetupDialog> createState() => _DeviceWifiSetupDialogState();
}

class _DeviceWifiSetupDialogState extends State<DeviceWifiSetupDialog> {
  final _form = GlobalKey<FormState>();
  final _ssid = TextEditingController();
  final _password = TextEditingController();
  final _serverUrl = TextEditingController();
  final _token = TextEditingController();

  late final DeviceWifiPortalClient _client;
  late final bool _ownsClient;

  List<WifiScanNetwork> _networks = const [];
  bool _scanning = false;
  bool _connecting = false;
  bool _showPassword = false;
  bool _connected = false;
  String? _statusMessage;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _ownsClient = widget.client == null;
    _client = widget.client ?? DeviceWifiPortalClient();
    if (widget.defaultServerUrl.trim().isNotEmpty) {
      _serverUrl.text = widget.defaultServerUrl.trim();
    }
  }

  @override
  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
    _ssid.dispose();
    _password.dispose();
    _serverUrl.dispose();
    _token.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    setState(() {
      _scanning = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final results = await _client.scanNetworks();
      if (!mounted) return;
      setState(() {
        _networks = results;
        if (results.isEmpty) {
          _statusMessage = context.l.noWifiFound;
        }
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = context.l.deviceWifiUnreachable;
      });
    } finally {
      if (mounted) {
        setState(() => _scanning = false);
      }
    }
  }

  Future<void> _connect() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _connecting = true;
      _statusMessage = context.l.connectingDeviceWifi;
      _isError = false;
    });
    try {
      final res = await _client.connectWifi(
        ssid: _ssid.text,
        password: _password.text,
        serverUrl: _serverUrl.text,
        token: _token.text,
      );
      if (!mounted) return;
      if (res.ok) {
        setState(() {
          _connected = true;
          _isError = false;
          _statusMessage = context.l.deviceWifiConnected(
            res.ssid.isEmpty ? _ssid.text.trim() : res.ssid,
            res.ip.isEmpty ? '—' : res.ip,
          );
        });
      } else {
        setState(() {
          _isError = true;
          _statusMessage = res.error.isNotEmpty
              ? res.error
              : context.l.deviceWifiConnectFailed;
        });
      }
    } on Object {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = context.l.deviceWifiUnreachable;
      });
    } finally {
      if (mounted) {
        setState(() => _connecting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return AlertDialog(
      key: const Key('device-wifi-setup-dialog'),
      title: Row(
        children: [
          const MorphIcon(icon: MorphIcons.wifi, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(context.l.setupDeviceWifiTitle)),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colors.chipBg,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: colors.chipBorder),
                  ),
                  child: Text(
                    context.l.setupDeviceWifiSteps,
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.l.setupDeviceWifiHttpsNote,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('portal-scan-btn'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: _scanning || _connecting ? null : _scan,
                      icon: const MorphIcon(icon: MorphIcons.refresh, size: 16),
                      label: Text(
                        _scanning
                            ? context.l.scanningWifi
                            : context.l.scanDeviceWifi,
                      ),
                    ),
                  ],
                ),
                if (_networks.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 168),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _networks.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.xs),
                      itemBuilder: (context, index) {
                        final net = _networks[index];
                        final selected = _ssid.text.trim() == net.ssid;
                        return Material(
                          color: selected ? colors.selectedTint : colors.rail,
                          borderRadius: BorderRadius.circular(AppRadii.md),
                          child: InkWell(
                            key: Key('portal-net-${net.ssid}'),
                            borderRadius: BorderRadius.circular(AppRadii.md),
                            onTap: () => setState(() {
                              _ssid.text = net.ssid;
                            }),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm,
                                ),
                                child: Row(
                                  children: [
                                    const MorphIcon(
                                      icon: MorphIcons.wifi,
                                      size: 16,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Text(
                                        net.ssid,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Text(
                                      '${net.rssi} dBm${net.secure ? ' · WPA' : ''}',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('portal-ssid-input'),
                  controller: _ssid,
                  enabled: !_connecting,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: context.l.wifiSsidLabel,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? context.l.wifiSsidRequired
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('portal-password-input'),
                  controller: _password,
                  enabled: !_connecting,
                  obscureText: !_showPassword,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: context.l.wifiPasswordLabel,
                    hintText: context.l.wifiPasswordHint,
                    suffixIcon: IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: context.l.wifiPasswordLabel,
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                      icon: MorphIcon(
                        icon: _showPassword
                            ? MorphIcons.xCircle
                            : MorphIcons.info,
                        size: 18,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  title: Text(
                    context.l.wifiAdvancedOptions,
                    style: theme.textTheme.labelLarge,
                  ),
                  children: [
                    TextFormField(
                      key: const Key('portal-server-input'),
                      controller: _serverUrl,
                      enabled: !_connecting,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        labelText: context.l.apiUrl,
                        hintText: 'http://192.168.1.100:8000',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      key: const Key('portal-token-input'),
                      controller: _token,
                      enabled: !_connecting,
                      decoration: InputDecoration(
                        labelText: context.l.deviceTokenOptional,
                        hintText: 'vtd_...',
                      ),
                    ),
                  ],
                ),
                if (_statusMessage != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Container(
                      key: const Key('portal-status-banner'),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: _isError
                            ? theme.colorScheme.errorContainer
                            : (_connected
                                  ? colors.accentEmeraldBg
                                  : colors.chipBg),
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                      child: Row(
                        children: [
                          MorphIcon(
                            icon: _isError
                                ? MorphIcons.alert
                                : (_connected
                                      ? MorphIcons.checkCircle
                                      : MorphIcons.info),
                            size: 18,
                            color: _isError
                                ? theme.colorScheme.onErrorContainer
                                : (_connected
                                      ? colors.accentEmeraldFg
                                      : colors.chipFg),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              _statusMessage!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: _isError
                                    ? theme.colorScheme.onErrorContainer
                                    : (_connected
                                          ? colors.accentEmeraldFg
                                          : colors.chipFg),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: _connecting ? null : () => Navigator.pop(context, _connected),
          child: Text(_connected ? context.l.close : context.l.cancel),
        ),
        FilledButton(
          key: const Key('portal-connect-btn'),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: _connecting ? null : _connect,
          child: Text(context.l.connectDeviceWifi),
        ),
      ],
    );
  }
}
