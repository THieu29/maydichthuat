import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/services/audio_file_picker.dart';
import '../../../domain/models/audio_segment.dart';
import '../../../data/services/vtrans_api_client.dart';
import 'voice_controls.dart';
import '../../core/l10n.dart';

import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/morph_icon.dart';
import '../live_session/workspace_view_model.dart';

class AudioFileScreen extends StatelessWidget {
  const AudioFileScreen({super.key, required this.model});
  final WorkspaceViewModel model;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) => AudioFileForm(
      key: ValueKey((model.repository, model.sessionId)),
      destination: model.session?.title,
      pick: model.repository.localAudioApi == null
          ? AudioClip.pick
          : AudioClip.pickMedia,
      voice: model.repository.localAudioApi == null
          ? null
          : (turn, bytes, consent) => model.repository.localAudioApi!
                .renderVoice(turn.sessionId, turn.id, bytes, consent: consent),
      translate: model.repository.localAudioApi != null
          ? (clip) => model.importAudio(clip.name, clip.bytes)
          : model.repository.canTranslateAudioFile
          ? (clip) async => [
              AudioSegment(
                await model.uploadTurnAudio(clip.bytes, filename: 'audio.wav'),
                Duration.zero,
                Duration(milliseconds: (clip.seconds * 1000).round()),
              ),
            ]
          : null,
    ),
  );
}

class AudioFileForm extends StatefulWidget {
  const AudioFileForm({
    super.key,
    required this.destination,
    required this.translate,
    this.pick = AudioClip.pick,
    this.voice,
  });
  final String? destination;
  final VoiceRenderer? voice;
  final Future<List<AudioSegment>> Function(AudioClip)? translate;
  final Future<AudioClip?> Function() pick;

  @override
  State<AudioFileForm> createState() => _AudioFileFormState();
}

class _AudioFileFormState extends State<AudioFileForm> {
  AudioClip? clip;
  List<AudioSegment>? result;
  Object? failure;
  bool picking = false;
  bool sending = false;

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
      }
    } catch (error) {
      failure = error;
      clip = null;
      result = null;
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> submit() async {
    if (sending || picking || clip == null || result != null) return;
    setState(() {
      sending = true;
      failure = null;
    });
    try {
      result = await widget.translate!(clip!);
    } catch (error) {
      failure = error;
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final ready = widget.translate != null;
    final segments = result;
    final local = widget.voice != null;
    final busy = sending || picking;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Semantics(
                header: true,
                child: Text(l.audioFileTitle, style: text.headlineSmall),
              ),
              const SizedBox(height: 16),
              GlassSurface(
                strong: true,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        MorphIcon(
                          icon: MorphIcons.file,
                          size: 32,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (clip != null)
                                Text(
                                  clip!.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.titleMedium,
                                ),
                              Text(
                                clip == null
                                    ? (local ? l.mediaLimits : l.wavLimits)
                                    : local
                                    ? '${(clip!.bytes.length / 1024).ceil()} KiB'
                                    : '${clip!.seconds.toStringAsFixed(1)} s · ${(clip!.bytes.length / 1024).ceil()} KiB',
                                style: text.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: busy ? null : choose,
                      icon: const MorphIcon(icon: MorphIcons.upload, size: 20),
                      label: Text(
                        clip == null
                            ? (local ? l.pickMedia : l.chooseWavFile)
                            : l.changeFile,
                      ),
                    ),
                    if (!local && ready)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(l.localOnly),
                      ),
                    if (failure != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            local &&
                                    (failure is AudioFileTooLong ||
                                        failure is VtransApiException &&
                                            (failure as VtransApiException)
                                                    .statusCode ==
                                                413)
                                ? l.mediaLimits
                                : local &&
                                      failure is VtransApiException &&
                                      (failure as VtransApiException)
                                              .statusCode ==
                                          400
                                ? l.mediaInvalid
                                : failure is AudioFileTooLong
                                ? l.fileTooLong
                                : context.apiErrorMessage(failure!),
                            style: TextStyle(color: colors.error),
                          ),
                        ),
                      ),
                    const Divider(height: 32),
                    if (!ready || widget.destination == null) ...[
                      Text(!ready ? l.fileNeedsApi : l.fileNeedsSession),
                      const SizedBox(height: 12),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: () =>
                            context.go(!ready ? '/settings' : '/live'),
                        child: Text(!ready ? l.settings : l.home),
                      ),
                    ] else ...[
                      Text(l.fileDestination, style: text.bodySmall),
                      Text(widget.destination!, style: text.titleMedium),
                      if (segments == null) ...[
                        const SizedBox(height: 16),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                          onPressed: busy || clip == null ? null : submit,
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              sending
                                  ? l.translatingFile
                                  : l.translateAudioFile,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              if (segments != null && segments.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l.noSpeechDetected),
                ),
              if (segments != null &&
                  widget.voice != null &&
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
              for (final segment in segments ?? const <AudioSegment>[]) ...[
                const SizedBox(height: 16),
                GlassSurface(
                  strong: true,
                  padding: const EdgeInsets.all(20),
                  child: SelectionArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${segment.range}  ·  ${segment.turn.speakerName ?? l.unidentified}',
                          style: text.titleSmall?.copyWith(
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (segment.turn.status == 'error')
                          Text(l.requestFailed)
                        else if (segment.turn.status == 'no_speech')
                          Text(l.noSpeechDetected)
                        else ...[
                          Text(l.original, style: text.labelLarge),
                          const SizedBox(height: 6),
                          Text(segment.turn.asrText ?? '—'),
                          const Divider(height: 32),
                          Text(
                            l.translation,
                            style: text.labelLarge?.copyWith(
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(height: 6),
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
              ],
            ],
          ),
        ),
      ),
    );
  }
}
