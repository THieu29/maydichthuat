import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/wav_codec.dart';
import '../l10n.dart';
import '../theme/app_tokens.dart';

/// Interactive minimalist waveform scrubber shown when inspecting an individual turn.
class AudioWaveformChart extends StatelessWidget {
  const AudioWaveformChart({
    super.key,
    required this.waveform,
    this.playing = false,
    this.progress = 0.0,
    this.onSeek,
  });

  final WaveformData waveform;
  final bool playing;
  final double progress;
  final ValueChanged<double>? onSeek;

  String _formatDuration(double seconds) {
    final safe = math.max(0.0, seconds);
    if (safe < 60) return '${safe.toStringAsFixed(1)}s';
    final total = safe.round();
    final mins = total ~/ 60;
    final secs = (total % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _handlePointerOffset(double localX, double width) {
    final seek = onSeek;
    if (seek == null || width <= 0) return;
    seek((localX / width).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clampedProgress = progress.clamp(0.0, 1.0);
    final currentSeconds = waveform.durationSeconds * clampedProgress;
    final startLabel = clampedProgress > 0
        ? _formatDuration(currentSeconds)
        : '0.0s';
    final midLabel = _formatDuration(waveform.durationSeconds / 2);
    final durationLabel = _formatDuration(waveform.durationSeconds);

    return Semantics(
      container: true,
      slider: onSeek != null,
      label: context.l.waveformSeekLabel(startLabel, durationLabel),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: context.colors.glassSurface,
          border: Border.all(color: context.colors.glassStroke),
          borderRadius: BorderRadius.circular(AppRadii.md),
          boxShadow: [
            BoxShadow(
              color: context.colors.glassShadow,
              blurRadius: 12,
              offset: const Offset(0, 4),
              spreadRadius: -4,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final paintCanvas = SizedBox(
                    height: 64,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _WaveformPainter(
                        bins: waveform.bins,
                        activeColor: theme.colorScheme.primary,
                        idleColor: theme.colorScheme.onSurfaceVariant
                            .withValues(alpha: waveform.isMeasured ? 0.45 : 0.34),
                        axisColor: theme.colorScheme.outlineVariant,
                        progress: clampedProgress,
                        showPlayhead: playing || clampedProgress > 0,
                      ),
                    ),
                  );
                  if (onSeek == null) return paintCanvas;
                  return MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (d) =>
                          _handlePointerOffset(d.localPosition.dx, width),
                      onHorizontalDragStart: (d) =>
                          _handlePointerOffset(d.localPosition.dx, width),
                      onHorizontalDragUpdate: (d) =>
                          _handlePointerOffset(d.localPosition.dx, width),
                      child: paintCanvas,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  startLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: clampedProgress > 0
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    fontWeight: clampedProgress > 0
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
                Text(
                  midLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  durationLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final class _WaveformPainter extends CustomPainter {
  const _WaveformPainter({
    required this.bins,
    required this.activeColor,
    required this.idleColor,
    required this.axisColor,
    required this.progress,
    required this.showPlayhead,
  });

  final List<double> bins;
  final Color activeColor;
  final Color idleColor;
  final Color axisColor;
  final double progress;
  final bool showPlayhead;

  @override
  void paint(Canvas canvas, Size size) {
    final centerY = size.height / 2;
    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(0, centerY), Offset(size.width, centerY), axisPaint);

    if (bins.isEmpty || size.width <= 0 || size.height <= 0) return;

    final count = bins.length;
    final step = size.width / count;
    final barWidth = math.max(1.5, step * 0.62);
    final maxHalfHeight = math.max(2.0, centerY - 2.0);
    final radius = Radius.circular(barWidth / 2);

    final activePaint = Paint()..color = activeColor;
    final idlePaint = Paint()..color = idleColor;

    for (var i = 0; i < count; i++) {
      final amp = bins[i].clamp(0.02, 1.0);
      final halfHeight = math.max(2.0, amp * maxHalfHeight);
      final left = i * step + (step - barWidth) / 2;
      final barCenterRatio = (i + 0.5) / count;
      final isHighlighted =
          showPlayhead && progress > 0 && barCenterRatio <= progress;

      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, centerY - halfHeight, barWidth, halfHeight * 2),
        radius,
      );
      canvas.drawRRect(rrect, isHighlighted ? activePaint : idlePaint);
    }

    if (showPlayhead && progress > 0) {
      final playheadX = progress.clamp(0.0, 1.0) * size.width;
      final playheadPaint = Paint()
        ..color = activeColor
        ..strokeWidth = 1.5;
      canvas.drawLine(
        Offset(playheadX, 2),
        Offset(playheadX, size.height - 2),
        playheadPaint,
      );
      canvas.drawCircle(Offset(playheadX, centerY), 4.0, activePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) =>
      oldDelegate.bins != bins ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.idleColor != idleColor ||
      oldDelegate.axisColor != axisColor ||
      oldDelegate.progress != progress ||
      oldDelegate.showPlayhead != showPlayhead;
}

/// Interactive Voice Activity Detection (Speech vs. Noise) chart with color-coded legend.
class VoiceActivityChart extends StatelessWidget {
  const VoiceActivityChart({
    super.key,
    required this.activity,
    this.playing = false,
    this.progress = 0.0,
    this.onSeek,
  });

  final VoiceActivityData activity;
  final bool playing;
  final double progress;
  final ValueChanged<double>? onSeek;

  String _formatDuration(double seconds) {
    final safe = math.max(0.0, seconds);
    if (safe < 60) return '${safe.toStringAsFixed(1)}s';
    final total = safe.round();
    final mins = total ~/ 60;
    final secs = (total % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _handlePointerOffset(double localX, double width) {
    final seek = onSeek;
    if (seek == null || width <= 0) return;
    seek((localX / width).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final clampedProgress = progress.clamp(0.0, 1.0);
    final currentSeconds = activity.durationSeconds * clampedProgress;
    final startLabel = clampedProgress > 0
        ? _formatDuration(currentSeconds)
        : '0.0s';
    final midLabel = _formatDuration(activity.durationSeconds / 2);
    final durationLabel = _formatDuration(activity.durationSeconds);
    final speechPct = (activity.speechRatio * 100).round().clamp(0, 100);
    final noisePct = 100 - speechPct;

    return Semantics(
      container: true,
      slider: onSeek != null,
      label: context.l.vadSummaryLabel(speechPct, noisePct),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: context.colors.glassSurface,
          border: Border.all(color: context.colors.glassStroke),
          borderRadius: BorderRadius.circular(AppRadii.md),
          boxShadow: [
            BoxShadow(
              color: context.colors.glassShadow,
              blurRadius: 12,
              offset: const Offset(0, 4),
              spreadRadius: -4,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final paintCanvas = SizedBox(
                    height: 64,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _VoiceActivityPainter(
                        bins: activity.bins,
                        kinds: activity.kinds,
                        threshold: activity.threshold,
                        speechColor: colors.vadSpeech,
                        noiseColor: colors.vadNoise,
                        axisColor: theme.colorScheme.outlineVariant,
                        playheadColor: theme.colorScheme.primary,
                        progress: clampedProgress,
                        showPlayhead: playing || clampedProgress > 0,
                      ),
                    ),
                  );
                  if (onSeek == null) return paintCanvas;
                  return MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (d) =>
                          _handlePointerOffset(d.localPosition.dx, width),
                      onHorizontalDragStart: (d) =>
                          _handlePointerOffset(d.localPosition.dx, width),
                      onHorizontalDragUpdate: (d) =>
                          _handlePointerOffset(d.localPosition.dx, width),
                      child: paintCanvas,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    startLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: clampedProgress > 0
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      fontWeight: clampedProgress > 0
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                  Text(
                    midLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    durationLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _VadLegendItem(
                  color: colors.vadSpeech,
                  label: '${context.l.vadSpeechLabel} ($speechPct%)',
                ),
                _VadLegendItem(
                  color: colors.vadNoise,
                  label: '${context.l.vadNoiseLabel} ($noisePct%)',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final class _VadLegendItem extends StatelessWidget {
  const _VadLegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

final class _VoiceActivityPainter extends CustomPainter {
  const _VoiceActivityPainter({
    required this.bins,
    required this.kinds,
    required this.threshold,
    required this.speechColor,
    required this.noiseColor,
    required this.axisColor,
    required this.playheadColor,
    required this.progress,
    required this.showPlayhead,
  });

  final List<double> bins;
  final List<VoiceSegmentKind> kinds;
  final double threshold;
  final Color speechColor;
  final Color noiseColor;
  final Color axisColor;
  final Color playheadColor;
  final double progress;
  final bool showPlayhead;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final maxHeight = math.max(8.0, size.height - 4.0);
    final baselineY = size.height - 2.0;

    final baselinePaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(0, baselineY),
      Offset(size.width, baselineY),
      baselinePaint,
    );

    if (bins.isEmpty || kinds.length != bins.length) return;

    final count = bins.length;
    final step = size.width / count;
    final barWidth = math.max(1.5, step * 0.65);
    final radius = Radius.circular(barWidth / 2);

    // Highlight contiguous detected speech regions softly behind bars.
    final speechBandPaint = Paint()
      ..color = speechColor.withValues(alpha: 0.12);
    var segStart = -1;
    for (var i = 0; i <= count; i++) {
      final isSpeech = i < count && kinds[i] == VoiceSegmentKind.speech;
      if (isSpeech && segStart < 0) {
        segStart = i;
      } else if (!isSpeech && segStart >= 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              segStart * step,
              2.0,
              (i - segStart) * step,
              maxHeight,
            ),
            const Radius.circular(4),
          ),
          speechBandPaint,
        );
        segStart = -1;
      }
    }

    // Subtle VAD energy threshold guide line.
    final thresholdY = (baselineY - threshold.clamp(0.05, 0.95) * maxHeight)
        .clamp(2.0, baselineY);
    final thresholdPaint = Paint()
      ..color = axisColor.withValues(alpha: 0.8)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(0, thresholdY),
      Offset(size.width, thresholdY),
      thresholdPaint,
    );

    final speechPaint = Paint()..color = speechColor;
    final speechDimPaint = Paint()..color = speechColor.withValues(alpha: 0.72);
    final noisePaint = Paint()..color = noiseColor.withValues(alpha: 0.78);

    for (var i = 0; i < count; i++) {
      final amp = bins[i].clamp(0.05, 1.0);
      final barHeight = math.max(3.0, amp * maxHeight);
      final left = i * step + (step - barWidth) / 2;
      final isSpeech = kinds[i] == VoiceSegmentKind.speech;
      final ratio = (i + 0.5) / count;
      final passedPlayhead = showPlayhead && progress > 0 && ratio <= progress;

      final paint = isSpeech
          ? (passedPlayhead || !showPlayhead || progress <= 0
                ? speechPaint
                : speechDimPaint)
          : noisePaint;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, baselineY - barHeight, barWidth, barHeight),
          radius,
        ),
        paint,
      );
    }

    if (showPlayhead && progress > 0) {
      final playheadX = progress.clamp(0.0, 1.0) * size.width;
      final playheadPaint = Paint()
        ..color = playheadColor
        ..strokeWidth = 1.5;
      canvas.drawLine(
        Offset(playheadX, 2),
        Offset(playheadX, baselineY),
        playheadPaint,
      );
      canvas.drawCircle(
        Offset(playheadX, baselineY - 3),
        3.5,
        Paint()..color = playheadColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VoiceActivityPainter oldDelegate) =>
      oldDelegate.bins != bins ||
      oldDelegate.kinds != kinds ||
      oldDelegate.threshold != threshold ||
      oldDelegate.speechColor != speechColor ||
      oldDelegate.noiseColor != noiseColor ||
      oldDelegate.axisColor != axisColor ||
      oldDelegate.playheadColor != playheadColor ||
      oldDelegate.progress != progress ||
      oldDelegate.showPlayhead != showPlayhead;
}
