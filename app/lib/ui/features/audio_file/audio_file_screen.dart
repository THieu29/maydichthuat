import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../data/services/audio_file_picker.dart';
import '../../../data/services/file_exporter.dart';
import '../../../data/services/vtrans_api_client.dart';
import '../../../domain/audio_document_exporter.dart';
import '../../../domain/models/app_config.dart';
import '../../../domain/models/audio_segment.dart';
import '../../../domain/models/audio_translation_result.dart';
import '../../../domain/models/speaker.dart';
import '../../../domain/models/speaker_identity.dart';
import '../../core/l10n.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/morph_icon.dart';
import '../live_session/workspace_view_model.dart';
import '../settings/settings_view_model.dart';
import 'voice_controls.dart';

typedef AudioFileExporterCallback = Future<bool> Function({
  required String filename,
  required Uint8List bytes,
  required String mimeType,
});

class AudioFileScreen extends StatelessWidget {
  const AudioFileScreen({
    super.key,
    required this.model,
    this.settings,
  });

  final WorkspaceViewModel model;
  final SettingsViewModel? settings;

  Future<AudioTranslationResult> _translateViaServer(
    AudioClip clip,
    String locale,
  ) async {
    final repoApi = model.repository.audioApi;
    if (repoApi != null) {
      if (model.sessionId != null) {
        return model.importAudio(clip.name, clip.bytes, locale: locale);
      }
      return repoApi.translateAudioFile(
        clip.name,
        clip.bytes,
        locale: locale,
      );
    }

    final configuredUrl = settings?.config.apiUrl.trim() ?? '';
    if (configuredUrl.isNotEmpty &&
        AppConfig.validateEndpointUrl(configuredUrl) == null) {
      final client = VtransApiClient(
        baseUrl: configuredUrl,
        accessToken: () => null,
      );
      return client.translateAudioFile(
        clip.name,
        clip.bytes,
        locale: locale,
      );
    }

    final localClient = VtransApiClient(
      baseUrl: VtransApiClient.defaultLocalApiUrl,
      accessToken: () => null,
    );
    var localHealthy = false;
    try {
      final health = await localClient.healthz().timeout(
        const Duration(seconds: 2),
      );
      localHealthy = health.ok;
    } on Object {
      // Fall through to cloud FastAPI when local server is unreachable.
    }
    if (localHealthy) {
      return localClient.translateAudioFile(
        clip.name,
        clip.bytes,
        locale: locale,
      );
    }

    final cloudClient = VtransApiClient(
      baseUrl: VtransApiClient.defaultCloudApiUrl,
      accessToken: () => null,
    );
    return cloudClient.translateAudioFile(
      clip.name,
      clip.bytes,
      locale: locale,
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      model,
      ?settings,
    ]),
    builder: (context, _) => AudioFileForm(
      key: ValueKey((model.repository, model.sessionId)),
      destination: model.session?.title,
      identity: model.identity,
      speakers: model.speakers,
      pick: AudioClip.pickAudio,
      voice: model.repository.localAudioApi == null
          ? null
          : (turn, bytes, consent) => model.repository.localAudioApi!
                .renderVoice(turn.sessionId, turn.id, bytes, consent: consent),
      translate: (clip) {
        final locale = Localizations.localeOf(context).languageCode;
        return _translateViaServer(clip, locale);
      },
    ),
  );
}

class AudioFileForm extends StatefulWidget {
  const AudioFileForm({
    super.key,
    required this.translate,
    this.destination,
    this.identity = const SpeakerIdentity.demo(),
    this.speakers = const [],
    this.pick = AudioClip.pickAudio,
    this.voice,
    this.onExport = exportBytesFile,
  });

  final String? destination;
  final SpeakerIdentity identity;
  final List<Speaker> speakers;
  final VoiceRenderer? voice;
  final Future<AudioTranslationResult> Function(AudioClip) translate;
  final Future<AudioClip?> Function() pick;
  final AudioFileExporterCallback onExport;

  @override
  State<AudioFileForm> createState() => _AudioFileFormState();
}

class _AudioFileFormState extends State<AudioFileForm> {
  AudioClip? clip;
  AudioTranslationResult? result;
  String? selectedSelfKey;
  Object? failure;
  bool picking = false;
  bool sending = false;
  bool exporting = false;

  static String _formatSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MiB';
    }
    return '${(bytes / 1024).ceil()} KiB';
  }

  Future<void> choose() async {
    setState(() {
      picking = true;
      failure = null;
    });
    try {
      final next = await widget.pick();
      if (mounted && next != null) {
        clip = next;
        result = null;
        selectedSelfKey = null;
      }
    } catch (error) {
      failure = error;
      clip = null;
      result = null;
      selectedSelfKey = null;
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> submit() async {
    if (sending || picking || clip == null) return;
    setState(() {
      sending = true;
      failure = null;
    });
    try {
      final translated = await widget.translate(clip!);
      if (!mounted) return;
      result = translated;
      selectedSelfKey = AudioTranslationResult.defaultSelfKey(
        translated.segments,
        identity: widget.identity,
        speakers: widget.speakers,
      );
    } catch (error) {
      if (mounted) failure = error;
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  bool _isMine(AudioSegment segment) => AudioTranslationResult.isMineSegment(
    segment,
    selectedSelfKey: selectedSelfKey,
    identity: widget.identity,
    speakers: widget.speakers,
  );

  String _speakerLabel(AudioSegment segment, String fallback) {
    final name = segment.turn.speakerName?.trim();
    if (name != null && name.isNotEmpty) return name;
    if (segment.turn.speakerId != null) {
      final matched = widget.speakers
          .where((s) => s.id == segment.turn.speakerId)
          .firstOrNull;
      if (matched != null && matched.name.trim().isNotEmpty) {
        return matched.name.trim();
      }
    }
    return fallback;
  }

  Future<void> _exportFile({
    required String filename,
    required String mimeType,
    required FutureOr<Uint8List> Function() build,
  }) async {
    if (exporting || result == null) return;
    setState(() => exporting = true);
    try {
      final bytes = await build();
      final saved = await widget.onExport(
        filename: filename,
        bytes: bytes,
        mimeType: mimeType,
      );
      if (!mounted) return;
      if (saved) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text(context.l.exportedFileNotice(filename))),
          );
      }
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(context.l.exportFailed)));
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  String _errorMessage(BuildContext context, Object error) {
    final l = context.l;
    if (error is VtransApiException) {
      if (error.code == VtransErrorCode.invalidAudio) return l.mediaInvalid;
      if (error.code == VtransErrorCode.requestFailed &&
          error.statusCode == null) {
        return l.serverUnavailableAudio;
      }
    }
    return context.apiErrorMessage(error);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).languageCode;
    final currentResult = result;
    final segments = currentResult?.segments;
    final busy = sending || picking;
    final speakerOptions = segments == null
        ? const <AudioSpeakerOption>[]
        : AudioTranslationResult.speakerOptions(
            segments,
            fallbackLabel: l.unidentified,
          );
    final stem = currentResult == null
        ? 'audio_translation'
        : AudioDocumentExporter.baseFileStem(currentResult.sourceFileName);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.md),
              Semantics(
                header: true,
                child: Text(l.audioFileTitle, style: text.headlineSmall),
              ),
              const SizedBox(height: AppSpacing.lg),
              GlassSurface(
                strong: true,
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (clip != null) ...[
                      Row(
                        children: [
                          MorphIcon(
                            icon: MorphIcons.file,
                            size: 28,
                            color: colors.primary,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  clip!.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.titleMedium,
                                ),
                                Text(
                                  clip!.seconds > 0
                                      ? '${clip!.seconds.toStringAsFixed(1)} s · ${_formatSize(clip!.bytes.length)}'
                                      : _formatSize(clip!.bytes.length),
                                  style: text.bodyMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    OutlinedButton.icon(
                      key: const Key('pick-audio-btn'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: busy ? null : choose,
                      icon: const MorphIcon(icon: MorphIcons.upload, size: 20),
                      label: Text(
                        clip == null ? l.pickMedia : l.changeFile,
                      ),
                    ),
                    if (clip != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      FilledButton.icon(
                        key: const Key('translate-audio-btn'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: busy ? null : submit,
                        icon: MorphIcon(
                          icon: sending
                              ? MorphIcons.clock
                              : MorphIcons.languages,
                          size: 20,
                        ),
                        label: Semantics(
                          liveRegion: true,
                          child: Text(
                            sending ? l.translatingFile : l.translateButton,
                          ),
                        ),
                      ),
                    ],
                    if (failure != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.md),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            _errorMessage(context, failure!),
                            style: TextStyle(color: colors.error),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (currentResult != null && segments != null) ...[
                const SizedBox(height: AppSpacing.lg),
                GlassSurface(
                  key: const Key('audio-export-card'),
                  strong: true,
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          l.exportResultsTitle,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (speakerOptions.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          l.selectMyVoiceLabel,
                          style: text.labelLarge?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            for (final option in speakerOptions)
                              ChoiceChip(
                                key: Key('self-chip-${option.key}'),
                                label: Text(
                                  '${option.label} (${option.turnCount})',
                                ),
                                selected: selectedSelfKey == option.key,
                                onSelected: (selected) => setState(
                                  () => selectedSelfKey =
                                      selected ? option.key : null,
                                ),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      Wrap(
                        spacing: AppSpacing.md,
                        runSpacing: AppSpacing.md,
                        children: [
                          FilledButton.icon(
                            key: const Key('export-translation-pdf'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: exporting
                                ? null
                                : () => _exportFile(
                                    filename: '${stem}_ban_dich.pdf',
                                    mimeType: 'application/pdf',
                                    build: () =>
                                        AudioDocumentExporter.buildTranslationPdf(
                                          result: currentResult,
                                          isMine: _isMine,
                                          speakerLabel: (seg) => _speakerLabel(
                                            seg,
                                            l.unidentified,
                                          ),
                                          locale: locale,
                                        ),
                                  ),
                            icon: const MorphIcon(
                              icon: MorphIcons.file,
                              size: 18,
                            ),
                            label: Text(l.exportTranslationPdf),
                          ),
                          OutlinedButton.icon(
                            key: const Key('export-translation-docx'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: exporting
                                ? null
                                : () => _exportFile(
                                    filename: '${stem}_ban_dich.docx',
                                    mimeType:
                                        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
                                    build: () =>
                                        AudioDocumentExporter.buildTranslationDocx(
                                          result: currentResult,
                                          isMine: _isMine,
                                          speakerLabel: (seg) => _speakerLabel(
                                            seg,
                                            l.unidentified,
                                          ),
                                          locale: locale,
                                        ),
                                  ),
                            icon: const MorphIcon(
                              icon: MorphIcons.book,
                              size: 18,
                            ),
                            label: Text(l.exportTranslationWord),
                          ),
                          OutlinedButton.icon(
                            key: const Key('export-minutes-docx'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: exporting
                                ? null
                                : () => _exportFile(
                                    filename: '${stem}_bien_ban_tom_tat.docx',
                                    mimeType:
                                        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
                                    build: () =>
                                        AudioDocumentExporter.buildMinutesDocx(
                                          result: currentResult,
                                          locale: locale,
                                        ),
                                  ),
                            icon: const MorphIcon(
                              icon: MorphIcons.sparkles,
                              size: 18,
                            ),
                            label: Text(l.exportMinutesFile),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (currentResult.summary.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  GlassSurface(
                    key: const Key('audio-summary-card'),
                    strong: true,
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: SelectionArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              l.audioFileSummaryTitle,
                              style: text.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            currentResult.summary.trim(),
                            style: text.bodyMedium?.copyWith(height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (segments.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(l.noSpeechDetected),
                  ),
                if (widget.voice != null &&
                    segments.any(
                      (s) =>
                          s.turn.status == 'ok' &&
                          (s.turn.translation ?? '').isNotEmpty,
                    ))
                  VoiceControls(
                    key: ObjectKey(segments),
                    segments: segments,
                    render: widget.voice!,
                  ),
                for (final segment in segments) ...[
                  const SizedBox(height: AppSpacing.md),
                  _TranslatedSegmentTile(
                    segment: segment,
                    mine: _isMine(segment),
                    speakerName: _speakerLabel(segment, l.unidentified),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TranslatedSegmentTile extends StatelessWidget {
  const _TranslatedSegmentTile({
    required this.segment,
    required this.mine,
    required this.speakerName,
  });

  final AudioSegment segment;
  final bool mine;
  final String speakerName;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final appColors = context.colors;
    final badge = mine ? l.meLabel : '${l.otherParticipantsLabel} · $speakerName';

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: mine ? appColors.bubbleOutgoing : appColors.glassSurfaceStrong,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(
              color: mine
                  ? appColors.bubbleOutgoingBorder
                  : appColors.glassStroke,
            ),
          ),
          child: SelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      badge,
                      style: text.titleSmall?.copyWith(
                        color: mine ? colors.primary : colors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      segment.range,
                      style: text.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                if (segment.turn.status == 'error')
                  Text(l.requestFailed)
                else if (segment.turn.status == 'no_speech')
                  Text(l.noSpeechDetected)
                else ...[
                  Text(l.original, style: text.labelLarge),
                  const SizedBox(height: 4),
                  Text(segment.turn.asrText ?? '—'),
                  const Divider(height: AppSpacing.xl),
                  Text(
                    l.translation,
                    style: text.labelLarge?.copyWith(color: colors.primary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    (segment.turn.translation ?? '').trim().isEmpty
                        ? l.translationUnavailable
                        : segment.turn.translation!,
                    style: text.titleMedium,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
