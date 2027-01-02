import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/services/app_audio_recorder.dart';
import '../../../domain/models/speaker.dart';
import '../../core/l10n.dart';
import '../../core/widgets/morph_icon.dart';

class VoiceSampleDialog extends StatefulWidget {
  const VoiceSampleDialog({
    super.key,
    required this.speaker,
    required this.recorder,
  });
  final Speaker speaker;
  final AppAudioRecorder recorder;

  @override
  State<VoiceSampleDialog> createState() => _VoiceSampleDialogState();
}

class _VoiceSampleDialogState extends State<VoiceSampleDialog> {
  static const limit = 15;
  Timer? timer;
  int seconds = 0;
  bool busy = false;
  String? error;

  String get language => widget.speaker.lang == 'auto'
      ? Localizations.localeOf(context).languageCode
      : widget.speaker.lang;

  @override
  void dispose() {
    if (timer != null) {
      timer?.cancel();
      unawaited(widget.recorder.cancel());
    }
    super.dispose();
  }

  Future<void> start() async {
    if (busy || timer != null) return;
    setState(() {
      busy = true;
      error = null;
      seconds = 0;
    });
    try {
      await widget.recorder.start(languageCode: language);
      if (!mounted) {
        await widget.recorder.cancel();
        return;
      }
      timer = Timer.periodic(const Duration(seconds: 1), (clock) {
        if (!mounted) return;
        setState(() => seconds = clock.tick);
        if (seconds >= limit) unawaited(finish(save: true));
      });
    } catch (_) {
      if (mounted) error = context.l.micPermissionError;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> finish({required bool save}) async {
    if (busy) return;
    final recording = timer != null;
    timer?.cancel();
    timer = null;
    setState(() => busy = true);
    try {
      RecordedClip? clip;
      if (recording) {
        if (save) {
          clip = await widget.recorder.stop();
        } else {
          await widget.recorder.cancel();
        }
      }
      if (mounted) Navigator.pop(context, clip);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = context.l.recordingUnsupported;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final recording = timer != null;
    final theme = Theme.of(context);
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(widget.speaker.name),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.readSampleHint),
          const SizedBox(height: 16),
          Text(
            language == 'en' ? l.samplePassageEn : l.samplePassageVi,
            key: const Key('voice-passage'),
            style: theme.textTheme.titleMedium?.copyWith(height: 1.5),
          ),
          if (recording) ...[
            const SizedBox(height: 16),
            Text(
              '00:${seconds.toString().padLeft(2, '0')} / 00:15',
              textAlign: TextAlign.end,
            ),
            const SizedBox(height: 6),
            TweenAnimationBuilder<double>(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              tween: Tween<double>(end: seconds / limit),
              builder: (context, progress, _) => LinearProgressIndicator(
                value: progress,
                semanticsLabel: l.recordVoiceSample,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => finish(save: false),
          child: Text(l.cancel),
        ),
        FilledButton.icon(
          key: const Key('voice-sample-action'),
          onPressed: busy
              ? null
              : recording
              ? () => finish(save: true)
              : start,
          icon: MorphIcon(
            icon: recording ? MorphIcons.stop : MorphIcons.mic,
            size: 18,
          ),
          label: Text(recording ? l.stopVoiceSample : l.startSample),
        ),
      ],
    );
  }
}
