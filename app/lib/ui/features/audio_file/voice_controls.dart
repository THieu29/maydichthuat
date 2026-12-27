import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../../data/services/audio_file_picker.dart';
import '../../../domain/models/audio_segment.dart';
import '../../../domain/models/turn.dart';
import '../../core/l10n.dart';
import '../../core/widgets/glass_surface.dart';

typedef VoiceRenderer = Future<Uint8List> Function(Turn, Uint8List, bool);

class VoiceControls extends StatefulWidget {
  const VoiceControls({
    super.key,
    required this.segments,
    required this.render,
    this.pick = AudioClip.pick,
  });
  final List<AudioSegment> segments;
  final VoiceRenderer render;
  final Future<AudioClip?> Function() pick;

  @override
  State<VoiceControls> createState() => _VoiceControlsState();
}

class _VoiceControlsState extends State<VoiceControls> {
  AudioClip? sample;
  AudioPlayer? player;
  bool consent = false, failed = false, preparing = false;
  int current = 0;
  Completer<void>? stopSignal;

  Future<void> choose() async {
    try {
      final next = await widget.pick();
      if (!mounted || next == null) return;
      if (next.seconds < 3 || next.seconds > 8) throw AudioFileTooLong();
      setState(() {
        sample = next;
        consent = false;
        failed = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          sample = null;
          consent = false;
          failed = true;
        });
      }
    }
  }

  void stop() {
    final signal = stopSignal;
    if (signal != null && !signal.isCompleted) signal.complete();
    unawaited(player?.stop());
  }

  @override
  void dispose() {
    stop();
    unawaited(player?.dispose());
    super.dispose();
  }

  Future<void> play() async {
    if (!consent || sample == null || stopSignal != null) return;
    final signal = Completer<void>();
    stopSignal = signal;
    try {
      final turns = widget.segments
          .map((s) => s.turn)
          .where(
            (t) => t.status == 'ok' && (t.translation ?? '').trim().isNotEmpty,
          );
      for (final turn in turns) {
        if (!mounted || signal.isCompleted) break;
        setState(() {
          current++;
          preparing = true;
          failed = false;
        });
        final audio = await Future.any<Uint8List?>([
          widget.render(turn, sample!.bytes, consent),
          signal.future.then((_) => null),
        ]);
        if (!mounted || signal.isCompleted || audio == null) break;
        final output = player ??= AudioPlayer();
        setState(() => preparing = false);
        final finished = Completer<void>();
        final subscription = output.onPlayerComplete.listen((_) {
          if (!finished.isCompleted) finished.complete();
        });
        try {
          await output.play(BytesSource(audio, mimeType: 'audio/wav'));
          if (signal.isCompleted) {
            await output.stop();
            break;
          }
          await Future.any([finished.future, signal.future]);
        } finally {
          await subscription.cancel();
        }
      }
    } catch (_) {
      if (mounted && !signal.isCompleted) failed = true;
    } finally {
      if (mounted) {
        setState(() {
          current = 0;
          stopSignal = null;
          preparing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final active = stopSignal != null;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: GlassSurface(
        strong: true,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.localVoice, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(l.voiceHint),
            const SizedBox(height: 12),
            if (sample == null)
              OutlinedButton(onPressed: choose, child: Text(l.pickVoice))
            else ...[
              Row(
                children: [
                  Expanded(
                    child: Text(sample!.name, overflow: TextOverflow.ellipsis),
                  ),
                  TextButton(
                    onPressed: active
                        ? null
                        : () => setState(() {
                            sample = null;
                            consent = false;
                            failed = false;
                          }),
                    child: Text(l.removeSample),
                  ),
                ],
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(l.voiceConsent),
                value: consent,
                onChanged: active
                    ? null
                    : (v) => setState(() => consent = v ?? false),
              ),
              if (preparing)
                Semantics(
                  liveRegion: true,
                  child: Text('${l.voiceBusy} $current'),
                ),
              FilledButton(
                onPressed: active
                    ? stop
                    : consent
                    ? play
                    : null,
                child: Text(active ? l.stopAudio : l.listenTranslation),
              ),
            ],
            if (failed)
              Text(
                l.voiceFailed,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    );
  }
}
