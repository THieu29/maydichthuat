import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/services/app_audio_player.dart';
import '../../../data/services/app_audio_recorder.dart';
import '../../../domain/models/models.dart';
import '../../core/l10n.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/adaptive_scaffold.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/meeting_minutes_dialog.dart';
import '../../core/widgets/morph_icon.dart';
import '../../core/widgets/state_view.dart';
import '../../core/widgets/turn_row.dart';
import 'workspace_view_model.dart';

class LiveSessionScreen extends StatefulWidget {
  const LiveSessionScreen({
    super.key,
    required this.model,
    this.pickWav,
    this.onPlayAudio,
    this.recorder,
    this.audioPlayer,
    this.embeddedInHome = false,
    this.onBack,
  });
  final WorkspaceViewModel model;
  final Future<List<int>?> Function()? pickWav;
  final Future<void> Function(Uri uri)? onPlayAudio;
  final AppAudioRecorder? recorder;
  final AppAudioPlayer? audioPlayer;
  final bool embeddedInHome;
  final VoidCallback? onBack;
  @override
  State<LiveSessionScreen> createState() => _LiveSessionScreenState();
}

class _LiveSessionScreenState extends State<LiveSessionScreen> {
  static const int _maxRecordSeconds = 60;

  final _scroll = ScrollController();
  final _replyController = TextEditingController();
  late final AppLifecycleListener _lifecycle;
  late final AppAudioRecorder _recorder =
      widget.recorder ?? createAppAudioRecorder();
  late final bool _ownsRecorder = widget.recorder == null;
  late final AppAudioPlayer _audioPlayer =
      widget.audioPlayer ?? createAppAudioPlayer();
  late final bool _ownsAudioPlayer = widget.audioPlayer == null;
  bool _newTurns = false;
  bool _recording = false;
  bool _submittingRecording = false;
  bool _sendingReply = false;
  int _recordSeconds = 0;
  String _recordLang = 'vi';
  String _liveTranscript = '';
  String? _lastSessionId;
  Turn? _replyingTo;
  Timer? _recordTimer;
  int _count = 0;
  @override
  void initState() {
    super.initState();
    _count = widget.model.turns.length;
    _lastSessionId = widget.model.sessionId;
    if (widget.model.session?.langLock == 'en') {
      _recordLang = 'en';
    }
    widget.model.addListener(_changed);
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted && !widget.model.loading) {
          widget.model.refresh();
        }
      },
    );
  }

  void _changed() {
    final currentSessionId = widget.model.sessionId;
    if (currentSessionId != _lastSessionId) {
      _lastSessionId = currentSessionId;
      _replyingTo = null;
      _replyController.clear();
      final lock = widget.model.session?.langLock;
      if (lock == 'vi' || lock == 'en') {
        _recordLang = lock!;
      }
    }
    if (_replyingTo != null &&
        !widget.model.turns.any((t) => t.id == _replyingTo!.id)) {
      _replyingTo = null;
    }
    final count = widget.model.turns.length;
    if (_count > 0 &&
        count > _count &&
        !widget.model.loading &&
        !widget.model.loadingOlder) {
      final nearEnd = _scroll.hasClients && _scroll.position.extentAfter < 80;
      if (nearEnd) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _jump());
      } else {
        _newTurns = true;
      }
    }
    _count = count;
    if (mounted) setState(() {});
  }

  void _jump() {
    if (!mounted) return;
    if (_newTurns) {
      setState(() => _newTurns = false);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final offset = _scroll.position.maxScrollExtent;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(offset);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted &&
              _scroll.hasClients &&
              _scroll.position.extentAfter > 1) {
            _scroll.jumpTo(_scroll.position.maxScrollExtent);
          }
        });
      } else {
        unawaited(
          _scroll
              .animateTo(
                offset,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
              )
              .then((_) {
                if (!mounted || !_scroll.hasClients) return;
                if (_scroll.position.extentAfter > 1) {
                  _scroll.jumpTo(_scroll.position.maxScrollExtent);
                }
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted &&
                      _scroll.hasClients &&
                      _scroll.position.extentAfter > 1) {
                    _scroll.jumpTo(_scroll.position.maxScrollExtent);
                  }
                });
              }),
        );
      }
    });
  }

  Future<void> _checkHealth() async {
    try {
      final status = await widget.model.checkHealth();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status.ok ? context.l.healthy : context.l.requestFailed,
            ),
          ),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.apiErrorMessage(error))),
        );
      }
    }
  }

  Future<void> _uploadWav() async {
    final picker = widget.pickWav;
    if (picker == null) return;
    try {
      final bytes = await picker();
      if (bytes == null) return;
      await widget.model.uploadTurnAudio(bytes);
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.apiErrorMessage(error))),
        );
      }
    }
  }

  VoidCallback? _inspectorAudioAction(Turn? turn) {
    if (turn == null || !widget.model.hasPlayableAudio(turn)) {
      return null;
    }
    return () => _playTurnAudio(turn);
  }

  Future<void> _playTurnAudio(Turn turn, {double initialFraction = 0.0}) async {
    if (!widget.model.hasPlayableAudio(turn)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l.audioUnavailable)),
        );
      }
      return;
    }
    try {
      await widget.model.toggleAudio(
        turn,
        initialFraction: initialFraction,
        onPlay: widget.onPlayAudio != null
            ? (uri, _) => widget.onPlayAudio!(uri)
            : (uri, init) => _audioPlayer.playUri(
                uri,
                initialFraction: init,
                onProgress: (p) => widget.model.updateAudioProgress(turn.id, p),
                onEnded: () => widget.model.finishAudioPlayback(turn.id),
              ),
        onPlayBytes: (bytes, init) => _audioPlayer.playBytes(
          bytes,
          initialFraction: init,
          onProgress: (p) => widget.model.updateAudioProgress(turn.id, p),
          onEnded: () => widget.model.finishAudioPlayback(turn.id),
        ),
        onStop: _audioPlayer.stop,
      );
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l.playbackError)),
        );
      }
    }
  }

  Future<void> _seekTurnAudio(Turn turn, double fraction) async {
    if (!widget.model.hasPlayableAudio(turn)) return;
    try {
      await widget.model.seekAudio(
        turn,
        fraction,
        onSeek: _audioPlayer.seek,
        onPlay: widget.onPlayAudio != null
            ? (uri, _) => widget.onPlayAudio!(uri)
            : (uri, init) => _audioPlayer.playUri(
                uri,
                initialFraction: init,
                onProgress: (p) => widget.model.updateAudioProgress(turn.id, p),
                onEnded: () => widget.model.finishAudioPlayback(turn.id),
              ),
        onPlayBytes: (bytes, init) => _audioPlayer.playBytes(
          bytes,
          initialFraction: init,
          onProgress: (p) => widget.model.updateAudioProgress(turn.id, p),
          onEnded: () => widget.model.finishAudioPlayback(turn.id),
        ),
        onStop: _audioPlayer.stop,
      );
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l.playbackError)),
        );
      }
    }
  }

  String _formatRecordTimer(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _startRecording() async {
    if (_recording || _submittingRecording || !mounted) return;
    if (!_recorder.isSupported) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l.recordingUnsupported)),
      );
      return;
    }
    _liveTranscript = '';
    try {
      await _recorder.start(
        languageCode: _recordLang,
        onTranscript: (text) {
          if (!mounted || _submittingRecording || text == _liveTranscript) {
            return;
          }
          setState(() => _liveTranscript = text);
        },
      );
      if (!mounted) {
        await _recorder.cancel();
        return;
      }
      _recordTimer?.cancel();
      setState(() {
        _recording = true;
        _recordSeconds = 0;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || !_recording) return;
        setState(() => _recordSeconds++);
        if (_recordSeconds >= _maxRecordSeconds) {
          unawaited(_stopAndSendRecording());
        }
      });
    } on UnsupportedError {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l.recordingUnsupported)),
        );
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l.micPermissionError)),
        );
      }
    }
  }

  Future<void> _stopAndSendRecording() async {
    if (!_recording || _submittingRecording) return;
    _recordTimer?.cancel();
    _recordTimer = null;
    setState(() {
      _recording = false;
      _submittingRecording = true;
    });
    try {
      final clip = await _recorder.stop();
      if (clip.wavBytes.length <= 44) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l.recordingTooShort)),
          );
        }
        return;
      }
      final turn = await widget.model.uploadTurnAudio(
        clip.wavBytes,
        filename: 'app-mic.wav',
        transcript: clip.transcript,
        sourceLang: clip.sourceLang ?? _recordLang,
        replyToTurnId: _replyingTo?.id,
      );
      widget.model.selectTurn(turn.id);
      if (mounted && _replyingTo != null) {
        setState(() {
          _replyingTo = null;
          _replyController.clear();
        });
      }
      if (mounted) {
        if (turn.status == 'no_speech') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                clip.speechRecognitionAvailable
                    ? context.l.noSpeechDetected
                    : context.l.speechRecognitionUnavailable,
              ),
            ),
          );
        } else if (turn.status == 'error' &&
            turn.error == 'translation_unavailable') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l.translationUnavailable)),
          );
        }
      }
    } on FormatException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l.recordingTooShort)),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.apiErrorMessage(error))),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _recording = false;
          _submittingRecording = false;
          _liveTranscript = '';
        });
      }
    }
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    _recordTimer = null;
    if (mounted) {
      setState(() {
        _recording = false;
        _recordSeconds = 0;
        _liveTranscript = '';
      });
    }
    await _recorder.cancel();
  }

  Future<bool> _confirmAndDeleteTurn(BuildContext context, Turn turn) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l.confirmDeleteTurnTitle),
        content: Text(dialogContext.l.confirmDeleteTurnBody(turn.idx)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.l.cancel),
          ),
          FilledButton(
            key: const Key('confirm-delete-turn-btn'),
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
    if (confirmed != true || !context.mounted) return false;
    try {
      if (widget.model.playingTurnId == turn.id) {
        await _audioPlayer.stop();
      }
      await widget.model.deleteTurn(turn.id);
      if (mounted && _replyingTo?.id == turn.id) {
        setState(() {
          _replyingTo = null;
          _replyController.clear();
        });
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l.deletedTurn(turn.idx))),
        );
      }
      return true;
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.apiErrorMessage(error))),
        );
      }
      return false;
    }
  }

  Future<void> _sendReply() async {
    final target = _replyingTo;
    final text = _replyController.text.trim();
    if (target == null || text.isEmpty || _sendingReply) return;
    setState(() => _sendingReply = true);
    try {
      final created = await widget.model.createReplyTurn(
        text: text,
        replyToTurnId: target.id,
        sourceLang: _recordLang,
      );
      if (mounted) {
        setState(() {
          _replyingTo = null;
          _replyController.clear();
        });
        widget.model.selectTurn(created.id);
        _jump();
        if (created.status == 'error' &&
            created.error == 'translation_unavailable') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l.translationUnavailable)),
          );
        }
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.apiErrorMessage(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _sendingReply = false);
    }
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _replyController.dispose();
    unawaited(_recorder.cancel());
    if (_ownsRecorder) {
      unawaited(_recorder.dispose());
    }
    unawaited(_audioPlayer.stop());
    if (_ownsAudioPlayer) {
      unawaited(_audioPlayer.dispose());
    }
    _lifecycle.dispose();
    widget.model.removeListener(_changed);
    _scroll.dispose();
    super.dispose();
  }

  Widget _metaPill(
    BuildContext context,
    String text, {
    bool tabular = false,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.colors.rail,
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
          fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
        ),
      ),
    );
  }

  Widget _buildSessionAvatar(BuildContext context, String title, bool active) {
    final theme = Theme.of(context);
    final trimmed = title.trim();
    final initial = trimmed.isEmpty
        ? '?'
        : String.fromCharCode(trimmed.runes.first).toUpperCase();
    return ExcludeSemantics(
      child: Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active
              ? context.colors.avatarColorFor(title, theme.brightness)
              : context.colors.badgeBg,
          shape: BoxShape.circle,
        ),
        child: Text(
          initial,
          style: theme.textTheme.titleSmall?.copyWith(
            color: active
                ? context.colors.avatarForeground(theme.brightness)
                : context.colors.badgeFg,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildConversationSidebar(BuildContext context, WorkspaceViewModel vm) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 240,
      child: GlassSurface(
        borderRadius: BorderRadius.zero,
        elevated: false,
        border: Border(right: BorderSide(color: context.colors.glassStroke)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        context.l.workspace,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.rail,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      '${vm.sessions.length}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(AppSpacing.sm),
                itemCount: vm.sessions.length,
                itemBuilder: (context, index) {
                  final s = vm.sessions[index];
                  final active = s.id == vm.sessionId;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Material(
                      color: active
                          ? context.colors.selectedTint
                          : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: vm.loading
                            ? null
                            : () {
                                _newTurns = false;
                                _count = 0;
                                vm.refresh(selectSession: s.id);
                              },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.sm,
                          ),
                          child: Row(
                            children: [
                              _buildSessionAvatar(context, s.title, active),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: active
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                            color: active
                                                ? theme.colorScheme.primary
                                                : theme.colorScheme.onSurface,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        if (s.summary != null) ...[
                                          ExcludeSemantics(
                                            child: MorphIcon(
                                              icon: MorphIcons.file,
                                              size: 12,
                                              color: theme.colorScheme.primary,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                        ],
                                        Expanded(
                                          child: Text(
                                            modeLabel(context, s.translateMode),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color: theme
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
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
        ),
      ),
    );
  }

  Widget _buildHeaderRightActions(
    BuildContext context,
    WorkspaceViewModel vm,
  ) {
    final hasSession = vm.sessionId != null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: const Key('open-summary'),
          tooltip: context.l.summaryTabTitle,
          style: IconButton.styleFrom(
            backgroundColor: context.colors.accentVioletBg,
            foregroundColor: context.colors.accentVioletFg,
            shape: const CircleBorder(),
          ),
          onPressed: !hasSession
              ? null
              : () => showDialog<void>(
                  context: context,
                  builder: (_) => MeetingMinutesDialog(
                    model: vm,
                    sessionId: vm.sessionId!,
                    section: MeetingDocumentSection.summary,
                  ),
                ),
          icon: const MorphIcon(icon: MorphIcons.sparkles, size: 20),
        ),
        const SizedBox(width: 6),
        IconButton(
          key: const Key('open-minutes'),
          tooltip: context.l.minutesTabTitle,
          style: IconButton.styleFrom(
            backgroundColor: context.colors.badgeBg,
            foregroundColor: context.colors.badgeFg,
            shape: const CircleBorder(),
          ),
          onPressed: !hasSession
              ? null
              : () => showDialog<void>(
                  context: context,
                  builder: (_) => MeetingMinutesDialog(
                    model: vm,
                    sessionId: vm.sessionId!,
                    section: MeetingDocumentSection.minutes,
                  ),
                ),
          icon: const MorphIcon(icon: MorphIcons.file, size: 20),
        ),
      ],
    );
  }

  Widget _buildHeader(
    BuildContext context,
    WorkspaceViewModel vm, {
    required bool hasSidebar,
    required bool includeRecorderInHeader,
  }) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final theme = Theme.of(context);
    final deviceConnected = vm.isDeviceConnected();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassSurface(
          strong: true,
          borderRadius: BorderRadius.zero,
          elevated: false,
          border: Border(bottom: BorderSide(color: context.colors.glassStroke)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Padding(
                padding: widget.embeddedInHome
                    ? const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.sm,
                      )
                    : EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        hasSidebar ? AppSpacing.md : AppSpacing.lg,
                        AppSpacing.lg,
                        AppSpacing.md,
                      ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.onBack != null) ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          key: const Key('back-to-conversations'),
                          onPressed: widget.onBack,
                          icon: const MorphIcon(
                            icon: MorphIcons.arrowLeft,
                            size: 18,
                          ),
                          label: Text(context.l.backToConversations),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                    if ((hasSidebar || widget.embeddedInHome) &&
                        vm.session != null)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                _buildSessionAvatar(
                                  context,
                                  vm.session!.title,
                                  true,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    vm.session!.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _buildHeaderRightActions(context, vm),
                        ],
                      )
                    else if (!widget.embeddedInHome) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(
                                context.l.workspace,
                                style: theme.textTheme.headlineSmall,
                              ),
                            ),
                          ),
                          _buildHeaderRightActions(context, vm),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<String>(
                        key: ValueKey('session-${vm.sessionId}'),
                        initialValue: vm.sessionId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: context.l.chooseSession,
                        ),
                        items: vm.sessions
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
                        onChanged: vm.loading
                            ? null
                            : (id) {
                                _newTurns = false;
                                _count = 0;
                                vm.refresh(selectSession: id);
                              },
                      ),
                    ]
                    else
                      Align(
                        alignment: Alignment.centerRight,
                        child: _buildHeaderRightActions(context, vm),
                      ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (vm.session != null)
                          _metaPill(
                            context,
                            modeLabel(context, vm.session!.translateMode),
                          ),
                        if (!vm.repository.isDemo) ...[
                          OutlinedButton.icon(
                            key: const Key('check-health'),
                            onPressed: vm.loading ? null : _checkHealth,
                            icon: const MorphIcon(
                              icon: MorphIcons.activity,
                              size: 18,
                            ),
                            label: Text(context.l.health),
                          ),
                          OutlinedButton.icon(
                            key: const Key('upload-wav'),
                            onPressed:
                                vm.loading ||
                                    vm.sessionId == null ||
                                    widget.pickWav == null
                                ? null
                                : _uploadWav,
                            icon: const MorphIcon(
                              icon: MorphIcons.upload,
                              size: 18,
                            ),
                            label: Text(context.l.upload),
                          ),
                        ],
                      ],
                    ),
                    if (includeRecorderInHeader &&
                        !deviceConnected &&
                        vm.sessionId != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _buildRecorderPanel(context, vm),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        if (vm.loading && vm.turns.isNotEmpty)
          LinearProgressIndicator(
            value: reducedMotion ? 0.65 : null,
            semanticsLabel: context.l.loading,
          ),
        if (vm.failed && vm.turns.isNotEmpty)
          Semantics(
            container: true,
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: TextButton.icon(
                onPressed: vm.refresh,
                icon: MorphIcon(
                  icon: MorphIcons.alert,
                  size: 18,
                  color: theme.colorScheme.error,
                ),
                label: Text(context.l.offline),
              ),
            ),
          ),
        if (_newTurns)
          Semantics(
            container: true,
            liveRegion: true,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: FilledButton.tonalIcon(
                  key: const Key('new-turns'),
                  onPressed: _jump,
                  icon: const MorphIcon(icon: MorphIcons.arrowDown, size: 18),
                  label: Text(context.l.newTurns),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRecorderPanel(BuildContext context, WorkspaceViewModel vm) {
    final theme = Theme.of(context);
    return Container(
      key: const Key('app-recorder-panel'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: context.colors.glassSurface,
        border: Border.all(
          color: _recording
              ? theme.colorScheme.error
              : context.colors.glassStroke,
        ),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        boxShadow: [
          BoxShadow(
            color: context.colors.glassShadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: -4,
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final compactRecorder = constraints.maxWidth < 540 * scale;
          final statusLabel = Semantics(
            container: true,
            liveRegion: true,
            child: Row(
              children: [
                ExcludeSemantics(
                  child: MorphIcon(
                    icon: _recording ? MorphIcons.stop : MorphIcons.mic,
                    size: 18,
                    color: _recording
                        ? theme.colorScheme.error
                        : theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    _recording
                        ? (_liveTranscript.isNotEmpty
                              ? context.l.listeningLive(_liveTranscript)
                              : context.l.recordingInProgress)
                        : context.l.recordingFallbackNotice,
                    maxLines: compactRecorder ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          );
          final recorderActions = Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!_recording) ...[
                OutlinedButton.icon(
                  key: const Key('record-lang-toggle'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: _submittingRecording
                      ? null
                      : () => setState(
                          () =>
                              _recordLang = _recordLang == 'en' ? 'vi' : 'en',
                        ),
                  icon: const MorphIcon(icon: MorphIcons.globe, size: 16),
                  label: Text(
                    _recordLang == 'en'
                        ? context.l.recordLangEn
                        : context.l.recordLangVi,
                  ),
                ),
                FilledButton.icon(
                  key: const Key('record-app-audio'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: _submittingRecording || vm.loading
                      ? null
                      : _startRecording,
                  icon: MorphIcon(
                    icon: _submittingRecording
                        ? MorphIcons.clock
                        : MorphIcons.mic,
                    size: 18,
                  ),
                  label: Text(
                    _submittingRecording
                        ? context.l.sendingAudio
                        : context.l.recordInApp,
                  ),
                ),
              ] else ...[
                FilledButton.icon(
                  key: const Key('stop-app-recording'),
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                    foregroundColor: theme.colorScheme.onError,
                  ),
                  onPressed: _stopAndSendRecording,
                  icon: const MorphIcon(icon: MorphIcons.stop, size: 18),
                  label: Text(
                    context.l.stopAndSend(_formatRecordTimer(_recordSeconds)),
                  ),
                ),
                OutlinedButton.icon(
                  key: const Key('cancel-app-recording'),
                  onPressed: _cancelRecording,
                  icon: const MorphIcon(icon: MorphIcons.x, size: 18),
                  label: Text(context.l.cancelRecording),
                ),
              ],
            ],
          );
          if (compactRecorder) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                statusLabel,
                const SizedBox(height: AppSpacing.xs),
                recorderActions,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: statusLabel),
              const SizedBox(width: AppSpacing.sm),
              recorderActions,
            ],
          );
        },
      ),
    );
  }

  Widget _buildBottomDock(
    BuildContext context,
    WorkspaceViewModel vm, {
    required bool showRecorder,
  }) {
    final showReply = _replyingTo != null;
    if (!showReply && !showRecorder) return const SizedBox.shrink();
    return GlassSurface(
      strong: true,
      borderRadius: BorderRadius.zero,
      elevated: false,
      border: Border(top: BorderSide(color: context.colors.glassStroke)),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showReply) _buildReplyComposerFields(context, vm, _replyingTo!),
              if (showReply && showRecorder) const SizedBox(height: AppSpacing.sm),
              if (showRecorder) _buildRecorderPanel(context, vm),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReplyComposerFields(
    BuildContext context,
    WorkspaceViewModel vm,
    Turn target,
  ) {
    final theme = Theme.of(context);
    final speaker = vm.speaker(target.speakerId);
    final speakerName = speakerShortLabel(context, target, speaker);
    return KeyedSubtree(
      key: const Key('turn-reply-composer'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: context.colors.selectedTint,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: MorphIcon(
                    icon: MorphIcons.reply,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    context.l.replyingTo(target.idx, speakerName),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('cancel-reply'),
                  tooltip: context.l.cancel,
                  onPressed: _sendingReply
                      ? null
                      : () => setState(() {
                          _replyingTo = null;
                          _replyController.clear();
                        }),
                  icon: const MorphIcon(icon: MorphIcons.x, size: 18),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('reply-input'),
                  controller: _replyController,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendReply(),
                  decoration: InputDecoration(
                    hintText: context.l.replyHint,
                    isDense: true,
                    fillColor: context.colors.inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadii.xl),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadii.xl),
                      borderSide: BorderSide(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadii.xl),
                      borderSide: BorderSide(
                        color: theme.colorScheme.primary,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton.icon(
                key: const Key('send-reply'),
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.xl),
                  ),
                ),
                onPressed: _sendingReply ? null : _sendReply,
                icon: MorphIcon(
                  icon: _sendingReply ? MorphIcons.clock : MorphIcons.send,
                  size: 18,
                ),
                label: Text(context.l.sendReply),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReplyComposer(
    BuildContext context,
    WorkspaceViewModel vm,
    Turn target,
  ) {
    return GlassSurface(
      strong: true,
      borderRadius: BorderRadius.zero,
      elevated: false,
      border: Border(top: BorderSide(color: context.colors.glassStroke)),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: _buildReplyComposerFields(context, vm, target),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.model;
    final wide = AdaptiveScope.wideOf(context);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final deviceConnected = vm.isDeviceConnected();
    final showInternalSidebar =
        !widget.embeddedInHome &&
        wide &&
        MediaQuery.sizeOf(context).width >= 1120;
    return Row(
      children: [
        if (showInternalSidebar) _buildConversationSidebar(context, vm),
        Expanded(
          child: FocusTraversalGroup(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1);
                final pinChrome =
                    constraints.maxWidth >= 560 &&
                    textScale <= 1.25 &&
                    constraints.maxHeight >= 560;
                final hasSidebar = showInternalSidebar;
                final showBottomRecorder =
                    pinChrome && !deviceConnected && vm.sessionId != null;

                final slivers = <Widget>[
                  if (!pinChrome)
                    SliverToBoxAdapter(
                      child: _buildHeader(
                        context,
                        vm,
                        hasSidebar: hasSidebar,
                        includeRecorderInHeader: true,
                      ),
                    ),
                  if (vm.loading && vm.turns.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: StateView(
                        title: context.l.loading,
                        loading: true,
                      ),
                    )
                  else if (vm.failed && vm.turns.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: StateView(
                        title: context.l.loadError,
                        onRetry: vm.refresh,
                      ),
                    )
                  else if (vm.sessionId == null)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: StateView(
                        title: context.l.noSession,
                        message: context.l.noConversationSelected,
                      ),
                    )
                  else if (vm.turns.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: StateView(
                        title: context.l.emptyTurns,
                        message: context.l.emptyTurnsBody,
                      ),
                    )
                  else ...[
                    const SliverToBoxAdapter(
                      child: SizedBox(height: AppSpacing.md),
                    ),
                    SliverList.builder(
                      itemCount: vm.turns.length + (vm.hasOlder ? 1 : 0),
                      itemBuilder: (context, index) {
                        final Widget content;
                        if (vm.hasOlder && index == 0) {
                          content = Center(
                            child: TextButton(
                              onPressed: vm.loadingOlder ? null : vm.loadOlder,
                              child: Text(context.l.older),
                            ),
                          );
                        } else {
                          final turn =
                              vm.turns[index - (vm.hasOlder ? 1 : 0)];
                          final replyTarget = vm.turnById(turn.replyToTurnId);
                          content = TurnRow(
                            key: ValueKey(turn.id),
                            turn: turn,
                            speaker: vm.speaker(turn.speakerId),
                            replyTarget: replyTarget,
                            replyTargetSpeaker: replyTarget == null
                                ? null
                                : vm.speaker(replyTarget.speakerId),
                            selected: vm.selectedTurnId == turn.id,
                            onReply: () => setState(() => _replyingTo = turn),
                            onTap: () {
                              vm.selectTurn(turn.id);
                              if (!wide) {
                                showModalBottomSheet<void>(
                                  context: context,
                                  isScrollControlled: true,
                                  showDragHandle: true,
                                  sheetAnimationStyle: reducedMotion
                                      ? AnimationStyle.noAnimation
                                      : null,
                                  builder: (sheetContext) => SizedBox(
                                    height:
                                        MediaQuery.sizeOf(sheetContext).height *
                                        .75,
                                    child: ListenableBuilder(
                                      listenable: vm,
                                      builder: (context, _) {
                                        final activeTurn =
                                            vm.selectedTurn ?? turn;
                                        return TurnInspector(
                                          turn: activeTurn,
                                          waveform: vm.waveformForTurn(
                                            activeTurn,
                                          ),
                                          playbackProgress:
                                              vm.playingTurnId == activeTurn.id
                                              ? vm.playbackProgress
                                              : 0.0,
                                          playing:
                                              vm.playingTurnId == activeTurn.id,
                                          onAudio: _inspectorAudioAction(
                                            activeTurn,
                                          ),
                                          onSeek:
                                              vm.hasPlayableAudio(activeTurn)
                                              ? (f) => _seekTurnAudio(
                                                  activeTurn,
                                                  f,
                                                )
                                              : null,
                                          onDelete: () async {
                                            final deleted =
                                                await _confirmAndDeleteTurn(
                                                  this.context,
                                                  activeTurn,
                                                );
                                            if (deleted &&
                                                sheetContext.mounted) {
                                              Navigator.pop(sheetContext);
                                            }
                                          },
                                          onClose: () =>
                                              Navigator.pop(sheetContext),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              }
                            },
                          );
                        }
                        return Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 920),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                                vertical: AppSpacing.xs,
                              ),
                              child: content,
                            ),
                          ),
                        );
                      },
                    ),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: AppSpacing.lg),
                    ),
                  ],
                ];

                return Column(
                  children: [
                    if (pinChrome)
                      _buildHeader(
                        context,
                        vm,
                        hasSidebar: hasSidebar,
                        includeRecorderInHeader: false,
                      ),
                    Expanded(
                      child: CustomScrollView(
                        key: const Key('turn-feed'),
                        controller: _scroll,
                        slivers: slivers,
                      ),
                    ),
                    if (pinChrome)
                      _buildBottomDock(
                        context,
                        vm,
                        showRecorder: showBottomRecorder,
                      )
                    else if (_replyingTo != null)
                      _buildReplyComposer(context, vm, _replyingTo!),
                  ],
                );
              },
            ),
          ),
        ),
        if (wide && vm.selectedTurn != null)
          FocusTraversalGroup(
            child: SizedBox(
              width: widget.embeddedInHome ? 276 : 308,
              child: GlassSurface(
                borderRadius: BorderRadius.zero,
                elevated: false,
                border: Border(
                  left: BorderSide(color: context.colors.glassStroke),
                ),
                child: TurnInspector(
                  key: const Key('turn-inspector'),
                  turn: vm.selectedTurn,
                  waveform: vm.selectedTurn == null
                      ? null
                      : vm.waveformForTurn(vm.selectedTurn!),
                  playbackProgress:
                      vm.selectedTurn != null &&
                          vm.playingTurnId == vm.selectedTurn!.id
                      ? vm.playbackProgress
                      : 0.0,
                  playing: vm.playingTurnId == vm.selectedTurn?.id,
                  onAudio: _inspectorAudioAction(vm.selectedTurn),
                  onSeek:
                      vm.selectedTurn != null &&
                          vm.hasPlayableAudio(vm.selectedTurn!)
                      ? (f) => _seekTurnAudio(vm.selectedTurn!, f)
                      : null,
                  onDelete: vm.selectedTurn == null
                      ? null
                      : () => _confirmAndDeleteTurn(context, vm.selectedTurn!),
                  onClose: () => vm.selectTurn(null),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
