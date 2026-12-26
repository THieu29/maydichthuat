import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/services/app_audio_recorder.dart';
import '../../../data/services/device_wifi_portal_client.dart';
import '../../../domain/models/models.dart';
import '../../core/l10n.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/morph_icon.dart';
import '../../core/widgets/turn_row.dart';
import '../live_session/workspace_view_model.dart';
import 'device_wifi_setup_dialog.dart';

class DevicesSpeakersScreen extends StatelessWidget {
  const DevicesSpeakersScreen({
    super.key,
    required this.model,
    this.pickWav,
    this.portalClient,
    this.recorder,
  });

  final WorkspaceViewModel model;
  final Future<List<int>?> Function()? pickWav;
  final DeviceWifiPortalClient? portalClient;
  final AppAudioRecorder? recorder;

  Widget _statPill(
    BuildContext context, {
    required String label,
    required Color bg,
    required Color fg,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: model,
      builder: (context, _) {
        final connected = model.isDeviceConnected();
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GlassSurface(
                    strong: true,
                    borderColor: context.colors.bubbleOutgoingBorder,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ExcludeSemantics(
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      context.colors.brandGradientStart,
                                      context.colors.brandGradientEnd,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.md,
                                  ),
                                ),
                                child: const Center(
                                  child: MorphIcon(
                                    icon: MorphIcons.sensorsOn,
                                    size: 18,
                                    color: AppPalette.onPrimaryLight,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  context.l.devicesSpeakersTab,
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            _statPill(
                              context,
                              label:
                                  '${context.l.devices}: ${model.devices.length}',
                              bg: context.colors.accentVioletBg,
                              fg: context.colors.accentVioletFg,
                            ),
                            _statPill(
                              context,
                              label:
                                  '${context.l.speakers}: ${model.speakers.length}',
                              bg: context.colors.badgeBg,
                              fg: context.colors.badgeFg,
                            ),
                            _statPill(
                              context,
                              label: connected
                                  ? context.l.deviceConnected
                                  : context.l.deviceDisconnected,
                              bg: connected
                                  ? context.colors.accentEmeraldBg
                                  : context.colors.accentAmberBg,
                              fg: connected
                                  ? context.colors.accentEmeraldFg
                                  : context.colors.accentAmberFg,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  DevicesSpeakersPanel(
                    model: model,
                    pickWav: pickWav,
                    portalClient: portalClient,
                    recorder: recorder,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class SpeakerEditor extends StatefulWidget {
  const SpeakerEditor({super.key, required this.model});
  final WorkspaceViewModel model;
  @override
  State<SpeakerEditor> createState() => _SpeakerEditorState();
}

class _SpeakerEditorState extends State<SpeakerEditor> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _role = TextEditingController();
  String _lang = 'vi';
  bool _saving = false;
  Object? _error;

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.l.addSpeaker),
    content: SizedBox(
      width: 440,
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('speaker-name'),
                controller: _name,
                maxLength: 100,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: context.l.speakerName),
                validator: (v) =>
                    v == null || v.trim().isEmpty || v.trim().length > 100
                    ? context.l.invalidName
                    : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                key: const Key('speaker-role'),
                controller: _role,
                maxLength: 60,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: context.l.speakerRole,
                  hintText: context.l.speakerRoleHint,
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty || v.trim().length > 60
                    ? context.l.invalidRole
                    : null,
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final suggestion in [
                    context.l.teacher,
                    context.l.student,
                    context.l.roleSuggestionReviewer,
                    context.l.roleSuggestionSecretary,
                  ])
                    ActionChip(
                      key: Key('role-chip-$suggestion'),
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      label: Text(suggestion),
                      onPressed: () {
                        _role.value = TextEditingValue(
                          text: suggestion,
                          selection: TextSelection.collapsed(
                            offset: suggestion.length,
                          ),
                        );
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              DropdownButtonFormField<String>(
                initialValue: _lang,
                isExpanded: true,
                decoration: InputDecoration(labelText: context.l.language),
                items: ['vi', 'en', 'auto']
                    .map(
                      (l) => DropdownMenuItem(
                        value: l,
                        child: Text(
                          l == 'auto' ? context.l.automatic : l.toUpperCase(),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _lang = v!),
              ),
              if (_error != null)
                Semantics(
                  container: true,
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.lg),
                    child: Row(
                      children: [
                        MorphIcon(
                          icon: MorphIcons.alert,
                          color: Theme.of(context).colorScheme.error,
                          size: 18,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            context.apiErrorMessage(_error!),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: Text(context.l.cancel),
      ),
      FilledButton(
        key: const Key('save-speaker'),
        onPressed: _saving
            ? null
            : () async {
                if (!_form.currentState!.validate()) return;
                setState(() {
                  _saving = true;
                  _error = null;
                });
                try {
                  final created = await widget.model.createSpeaker(
                    name: _name.text.trim(),
                    role: _role.text.trim(),
                    lang: _lang,
                  );
                  if (context.mounted) Navigator.pop(context, created);
                } on Object catch (error) {
                  if (mounted) {
                    setState(() {
                      _error = error;
                      _saving = false;
                    });
                  }
                }
              },
        child: Text(_saving ? context.l.loading : context.l.save),
      ),
    ],
  );
}

class SessionEditor extends StatefulWidget {
  const SessionEditor({
    super.key,
    required this.model,
    this.session,
  });
  final WorkspaceViewModel model;
  final Session? session;
  @override
  State<SessionEditor> createState() => _SessionEditorState();
}

class _SessionEditorState extends State<SessionEditor> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.session?.title);
  late String _mode = widget.session?.translateMode ?? 'glossary_history';
  late String _lang = widget.session?.langLock ?? 'auto';
  bool _saving = false, _failed = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.session == null ? context.l.newSession : context.l.editSession,
    ),
    content: SizedBox(
      width: 480,
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const Key('session-title'),
                controller: _title,
                maxLength: 200,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: context.l.titleLabel),
                validator: (v) =>
                    v == null || v.trim().isEmpty || v.trim().length > 200
                    ? context.l.invalidTitle
                    : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              DropdownButtonFormField<String>(
                initialValue: _mode,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: context.l.translationMode,
                ),
                items: ['independent', 'glossary', 'glossary_history']
                    .map(
                      (m) => DropdownMenuItem(
                        value: m,
                        child: Text(modeLabel(context, m)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _mode = v!),
              ),
              const SizedBox(height: AppSpacing.lg),
              DropdownButtonFormField<String>(
                initialValue: _lang,
                isExpanded: true,
                decoration: InputDecoration(labelText: context.l.languageLock),
                items: ['auto', 'vi', 'en']
                    .map(
                      (l) => DropdownMenuItem(
                        value: l,
                        child: Text(
                          l == 'auto' ? context.l.automatic : l.toUpperCase(),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _lang = v!),
              ),
              if (_failed)
                Semantics(
                  container: true,
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.lg),
                    child: Row(
                      children: [
                        MorphIcon(
                          icon: MorphIcons.alert,
                          color: Theme.of(context).colorScheme.error,
                          size: 18,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            context.l.requestFailed,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: Text(context.l.cancel),
      ),
      FilledButton(
        key: const Key('save-session'),
        onPressed: _saving
            ? null
            : () async {
                if (!_form.currentState!.validate()) return;
                setState(() {
                  _saving = true;
                  _failed = false;
                });
                try {
                  final result = await widget.model.repository.saveSession(
                    id: widget.session?.id,
                    title: _title.text.trim(),
                    mode: _mode,
                    historyTurns: widget.session?.historyTurns ?? 6,
                    langLock: _lang == 'auto' ? null : _lang,
                  );
                  if (context.mounted) Navigator.pop(context, result);
                } on Object {
                  if (mounted) {
                    setState(() {
                      _failed = true;
                      _saving = false;
                    });
                  }
                }
              },
        child: Text(_saving ? context.l.loading : context.l.save),
      ),
    ],
  );
}

class DevicesSpeakersPanel extends StatefulWidget {
  const DevicesSpeakersPanel({
    super.key,
    required this.model,
    this.pickWav,
    this.portalClient,
    this.recorder,
  });

  final WorkspaceViewModel model;
  final Future<List<int>?> Function()? pickWav;
  final DeviceWifiPortalClient? portalClient;
  final AppAudioRecorder? recorder;

  @override
  State<DevicesSpeakersPanel> createState() => _DevicesSpeakersPanelState();
}

class _DevicesSpeakersPanelState extends State<DevicesSpeakersPanel> {
  static const int _maxEnrollSeconds = 15;

  late final AppAudioRecorder _recorder;
  late final bool _ownsRecorder;
  Timer? _recordTimer;
  String? _recordingSpeakerId;
  int _recordSeconds = 0;
  bool _submittingEnroll = false;

  WorkspaceViewModel get model => widget.model;
  Future<List<int>?> Function()? get pickWav => widget.pickWav;
  DeviceWifiPortalClient? get portalClient => widget.portalClient;

  @override
  void initState() {
    super.initState();
    _ownsRecorder = widget.recorder == null;
    _recorder = widget.recorder ?? createAppAudioRecorder();
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    if (_ownsRecorder) {
      unawaited(_recorder.dispose());
    }
    super.dispose();
  }

  String _formatTimer(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _toggleMicEnroll(BuildContext context, Speaker speaker) async {
    if (_submittingEnroll) return;
    if (_recordingSpeakerId == speaker.id) {
      await _stopAndEnroll(context, speaker);
      return;
    }
    if (_recordingSpeakerId != null) return;
    if (!_recorder.isSupported) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(context.l.recordingUnsupported)));
      return;
    }
    try {
      await _recorder.start(languageCode: speaker.lang == 'en' ? 'en' : 'vi');
      if (!mounted) {
        await _recorder.cancel();
        return;
      }
      _recordTimer?.cancel();
      setState(() {
        _recordingSpeakerId = speaker.id;
        _recordSeconds = 0;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _recordingSpeakerId != speaker.id) return;
        setState(() => _recordSeconds++);
        if (_recordSeconds >= _maxEnrollSeconds) {
          unawaited(_stopAndEnroll(this.context, speaker));
        }
      });
    } on UnsupportedError {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text(context.l.recordingUnsupported)),
          );
      }
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(context.l.micPermissionError)));
      }
    }
  }

  Future<void> _stopAndEnroll(BuildContext context, Speaker speaker) async {
    if (_recordingSpeakerId != speaker.id || _submittingEnroll) return;
    _recordTimer?.cancel();
    _recordTimer = null;
    setState(() {
      _recordingSpeakerId = null;
      _submittingEnroll = true;
    });
    try {
      final clip = await _recorder.stop();
      if (clip.wavBytes.length <= 44) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(SnackBar(content: Text(context.l.recordingTooShort)));
        }
        return;
      }
      final result = await model.enrollSpeakerAudio(
        speaker.id,
        clip.wavBytes,
        filename: 'enroll-mic.wav',
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(
                context.l.voiceSampleSaved(
                  speaker.name,
                  result.enrollSeconds.toStringAsFixed(1),
                ),
              ),
            ),
          );
      }
    } on UnsupportedError {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text(context.l.recordingUnsupported)),
          );
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text(context.apiErrorMessage(error))),
          );
      }
    } finally {
      if (mounted) {
        setState(() => _submittingEnroll = false);
      }
    }
  }

  Future<void> _openWifiSetup(BuildContext context) async {
    await showDialog<bool>(
      context: context,
      builder: (_) => DeviceWifiSetupDialog(client: portalClient),
    );
  }

  Future<void> _bind(BuildContext context, String id, String? session) async {
    try {
      await model.repository.bindDevice(id, session);
      await model.refresh();
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.apiErrorMessage(error))),
        );
      }
    }
  }

  Future<void> _armEnroll(
    BuildContext context,
    String deviceId,
    String? speakerId,
  ) async {
    try {
      await model.armDeviceEnrollment(deviceId, speakerId);
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.apiErrorMessage(error))),
        );
      }
    }
  }

  Future<void> _attachSpeakerWithPicker(
    BuildContext context,
    Speaker speaker,
  ) async {
    if (model.sessions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l.noSessionToAttach)),
      );
      return;
    }
    var selectedSessionId = model.sessions.any((s) => s.id == model.sessionId)
        ? model.sessionId!
        : model.sessions.first.id;

    final chosenSession = await showDialog<Session>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          key: const Key('attach-speaker-dialog'),
          title: Text(dialogContext.l.selectSessionForSpeakerTitle),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: DropdownButtonFormField<String>(
              key: const Key('attach-speaker-session-dropdown'),
              initialValue: selectedSessionId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: dialogContext.l.selectSessionLabel,
              ),
              items: model.sessions
                  .map(
                    (s) => DropdownMenuItem(
                      value: s.id,
                      child: Text(
                        s.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setDialogState(() => selectedSessionId = value);
                }
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(dialogContext.l.cancel),
            ),
            FilledButton(
              key: const Key('confirm-attach-speaker-btn'),
              onPressed: () {
                final session = model.sessions
                    .where((s) => s.id == selectedSessionId)
                    .firstOrNull;
                Navigator.pop(dialogContext, session);
              },
              child: Text(dialogContext.l.attach),
            ),
          ],
        ),
      ),
    );
    if (chosenSession == null || !context.mounted) return;
    try {
      await model.attachSpeaker(speaker.id, targetSessionId: chosenSession.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(
                context.l.speakerAttachedToSession(
                  speaker.name,
                  chosenSession.title,
                ),
              ),
            ),
          );
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text(context.apiErrorMessage(error))),
          );
      }
    }
  }

  Future<void> _confirmAndDeleteSpeaker(
    BuildContext context,
    Speaker speaker,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l.confirmDeleteSpeakerTitle),
        content: Text(
          dialogContext.l.confirmDeleteSpeakerBody(speaker.name),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.l.cancel),
          ),
          FilledButton(
            key: const Key('confirm-delete-speaker-btn'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(dialogContext.l.deleteAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await model.deleteSpeaker(speaker.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text(context.l.speakerDeleted(speaker.name))),
          );
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text(context.apiErrorMessage(error))),
          );
      }
    }
  }

  Future<void> _enrollFile(BuildContext context, String speakerId) async {
    final picker = pickWav;
    if (picker == null) return;
    try {
      final bytes = await picker();
      if (bytes == null) return;
      await model.enrollSpeakerAudio(speakerId, bytes);
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text(context.apiErrorMessage(error))),
          );
      }
    }
  }

  Future<void> _addSpeaker(BuildContext context) async {
    final created = await showDialog<Speaker>(
      context: context,
      builder: (_) => SpeakerEditor(model: model),
    );
    if (created != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(context.l.speakerAdded(created.name))),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              child: Text(
                context.l.devices,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            OutlinedButton.icon(
              key: const Key('setup-device-wifi'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
              ),
              onPressed: () => _openWifiSetup(context),
              icon: const MorphIcon(icon: MorphIcons.wifi, size: 16),
              label: Text(context.l.setupDeviceWifi),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (model.devices.isEmpty)
          GlassSurface(
            enableBlur: false,
            strong: true,
            borderRadius: BorderRadius.circular(AppRadii.md),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(context.l.emptyDevices),
          ),
        for (final device in model.devices)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: GlassSurface(
              enableBlur: false,
              strong: true,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        device.name ?? device.id,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        model.repository.isDemo
                            ? context.l.sampleDevice
                            : '${context.l.lastSeen}: ${device.lastSeen?.toLocal() ?? '—'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        model.sessions
                                .where((s) => s.id == device.activeSessionId)
                                .firstOrNull
                                ?.title ??
                            context.l.unbound,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    OutlinedButton(
                      onPressed: model.sessionId == null
                          ? null
                          : () => _bind(context, device.id, model.sessionId),
                      child: Text(context.l.bind),
                    ),
                    if (device.activeSessionId != null)
                      TextButton(
                        onPressed: () => _bind(context, device.id, null),
                        child: Text(context.l.unbind),
                      ),
                    if (device.enrollSpeakerId != null)
                      OutlinedButton.icon(
                        key: Key('disarm-enroll-${device.id}'),
                        onPressed: () => _armEnroll(context, device.id, null),
                        icon: const MorphIcon(
                          icon: MorphIcons.xCircle,
                          size: 18,
                        ),
                        label: Text(context.l.stopEnrollment),
                      )
                    else if (model.speakers.isNotEmpty)
                      OutlinedButton.icon(
                        key: Key('arm-enroll-${device.id}'),
                        onPressed: () => _armEnroll(
                          context,
                          device.id,
                          model.speakers.first.id,
                        ),
                        icon: const MorphIcon(icon: MorphIcons.mic, size: 18),
                        label: Text(context.l.startEnrollment),
                      ),
                  ],
                ),
              ],
            ),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        const Divider(),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              child: Text(
                context.l.speakers,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            FilledButton.icon(
              key: const Key('add-speaker'),
              onPressed: () => _addSpeaker(context),
              icon: const MorphIcon(icon: MorphIcons.users, size: 18),
              label: Text(context.l.addSpeaker),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (model.speakers.isEmpty)
          GlassSurface(
            enableBlur: false,
            strong: true,
            borderRadius: BorderRadius.circular(AppRadii.md),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(context.l.emptySpeakers),
          ),
        for (final speaker in model.speakers)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: GlassSurface(
              enableBlur: false,
              strong: true,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                MergeSemantics(
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: context.colors.avatarColorFor(
                              speaker.name,
                              theme.brightness,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            speaker.name.trim().isEmpty
                                ? '?'
                                : String.fromCharCode(
                                    speaker.name.trim().runes.first,
                                  ).toUpperCase(),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: context.colors.avatarForeground(
                                theme.brightness,
                              ),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              speaker.name,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${roleLabel(context, speaker.role)} · ${speaker.lang.toUpperCase()}'
                              '${speaker.enrollSeconds > 0 ? ' · ${speaker.enrollSeconds.toStringAsFixed(1)}s' : ''}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Speaker.isTeacherRole(speaker.role)
                                    ? context.colors.teacher
                                    : context.colors.student,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (model.attachedSpeakerIds.contains(speaker.id))
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.colors.accentEmeraldBg,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                  ),
                                  child: Text(
                                    context.l.attached,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: context.colors.accentEmeraldFg,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      key: Key('attach-speaker-${speaker.id}'),
                      onPressed: () =>
                          _attachSpeakerWithPicker(context, speaker),
                      icon: const MorphIcon(icon: MorphIcons.plus, size: 16),
                      label: Text(context.l.attach),
                    ),
                    OutlinedButton.icon(
                      key: Key('enroll-mic-${speaker.id}'),
                      style: _recordingSpeakerId == speaker.id
                          ? OutlinedButton.styleFrom(
                              foregroundColor: theme.colorScheme.error,
                              side: BorderSide(color: theme.colorScheme.error),
                            )
                          : null,
                      onPressed:
                          _submittingEnroll ||
                              (_recordingSpeakerId != null &&
                                  _recordingSpeakerId != speaker.id)
                          ? null
                          : () => _toggleMicEnroll(context, speaker),
                      icon: MorphIcon(
                        icon: _recordingSpeakerId == speaker.id
                            ? MorphIcons.stop
                            : MorphIcons.mic,
                        size: 16,
                      ),
                      label: Text(
                        _recordingSpeakerId == speaker.id
                            ? '${context.l.stopVoiceSample} (${_formatTimer(_recordSeconds)})'
                            : context.l.recordVoiceSample,
                      ),
                    ),
                    if (pickWav != null)
                      OutlinedButton.icon(
                        key: Key('enroll-file-${speaker.id}'),
                        onPressed: () => _enrollFile(context, speaker.id),
                        icon: const MorphIcon(
                          icon: MorphIcons.activity,
                          size: 18,
                        ),
                        label: Text(context.l.enrollFile),
                      ),
                    OutlinedButton.icon(
                      key: Key('delete-speaker-${speaker.id}'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                        side: BorderSide(
                          color: theme.colorScheme.error.withValues(alpha: 0.45),
                        ),
                      ),
                      onPressed: () =>
                          _confirmAndDeleteSpeaker(context, speaker),
                      icon: const MorphIcon(icon: MorphIcons.trash, size: 16),
                      label: Text(context.l.deleteSpeaker),
                    ),
                  ],
                ),
              ],
            ),
            ),
          ),
      ],
    );
  }
}
