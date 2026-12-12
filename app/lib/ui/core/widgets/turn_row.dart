import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/formal_translation_formatter.dart';
import '../../../domain/models/models.dart';
import '../../../domain/wav_codec.dart';
import '../l10n.dart';
import '../theme/app_tokens.dart';
import 'audio_waveform_chart.dart';
import 'morph_icon.dart';

bool isSelfSpeaker(Speaker? speaker) => Speaker.isSelfRole(speaker?.role);

String? effectiveSpeakerName(Turn turn, Speaker? speaker) {
  final name = (speaker?.name ?? turn.speakerName)?.trim();
  if (name == null || name.isEmpty) return null;
  return name;
}

String? effectiveSpeakerRole(Turn turn, Speaker? speaker) {
  final role = (speaker?.role ?? turn.speakerRole)?.trim();
  if (role == null || role.isEmpty) return null;
  return role;
}

bool isSelfForTurn(Turn turn, Speaker? speaker) =>
    isSelfSpeaker(speaker) ||
    Speaker.isSelfRole(turn.speakerRole) ||
    turn.deviceId == 'app-mic' ||
    turn.deviceId == 'app-reply';

String speakerShortLabel(BuildContext context, Turn turn, Speaker? speaker) {
  if (isSelfForTurn(turn, speaker)) return context.l.meLabel;
  return effectiveSpeakerName(turn, speaker) ?? context.l.other;
}

String roleLabel(BuildContext c, String? role) {
  final trimmed = role?.trim() ?? '';
  return switch (trimmed.toLowerCase()) {
    'teacher' => c.l.teacher,
    'student' => c.l.student,
    'other' || '' => c.l.other,
    _ => trimmed,
  };
}

String statusLabel(BuildContext c, String status) => switch (status) {
  'ok' => c.l.ok,
  'processing' => c.l.processing,
  'no_speech' => c.l.noSpeech,
  _ => c.l.error,
};

String modeLabel(BuildContext c, String mode) => switch (mode) {
  'independent' => c.l.independent,
  'glossary' => c.l.glossaryMode,
  _ => c.l.glossaryHistory,
};

class TurnRow extends StatefulWidget {
  const TurnRow({
    super.key,
    required this.turn,
    this.speaker,
    this.replyTarget,
    this.replyTargetSpeaker,
    this.selected = false,
    required this.onTap,
    this.onReply,
    this.initiallyExpanded = false,
    this.useChatAlignment = true,
  });

  final Turn turn;
  final Speaker? speaker;
  final Turn? replyTarget;
  final Speaker? replyTargetSpeaker;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onReply;
  final bool initiallyExpanded;
  final bool useChatAlignment;

  @override
  State<TurnRow> createState() => _TurnRowState();
}

class _TurnRowState extends State<TurnRow> {
  bool _focused = false;
  late bool _showTranslation = widget.initiallyExpanded;

  String _speakerDisplay(
    BuildContext context,
    Turn turn,
    Speaker? speaker,
  ) {
    if (isSelfForTurn(turn, speaker)) {
      return context.l.meLabel;
    }
    final name = effectiveSpeakerName(turn, speaker);
    final role = effectiveSpeakerRole(turn, speaker);
    if (name != null) {
      return role != null ? '$name · ${roleLabel(context, role)}' : name;
    }
    if (role != null && role.toLowerCase() != 'other') {
      return roleLabel(context, role);
    }
    return context.l.other;
  }

  String _speakerInitial(String? name) {
    final trimmed = name?.trim() ?? '';
    if (trimmed.isEmpty) return '?';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final turn = widget.turn;
    final speaker = widget.speaker;
    final selected = widget.selected;
    final isSelf = isSelfForTurn(turn, speaker);
    final resolvedName = effectiveSpeakerName(turn, speaker);
    final resolvedRole = effectiveSpeakerRole(turn, speaker);
    final theme = Theme.of(context);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final roleColor = isSelf
        ? theme.colorScheme.primary
        : Speaker.isTeacherRole(resolvedRole)
        ? context.colors.teacher
        : context.colors.student;
    final statusColor = switch (turn.status) {
      'ok' => context.colors.ok,
      'processing' => context.colors.processing,
      _ => context.colors.error,
    };
    final statusIcon = switch (turn.status) {
      'ok' => MorphIcons.checkCircle,
      'processing' => MorphIcons.clock,
      'error' => MorphIcons.alert,
      _ => MorphIcons.info,
    };
    final srcLabel = turn.srcLang?.toUpperCase() ?? '?';
    final tgtLabel = turn.tgtLang?.toUpperCase() ?? '?';

    final bubbleRadius = isSelf
        ? const BorderRadius.only(
            topLeft: Radius.circular(AppRadii.xl),
            topRight: Radius.circular(AppRadii.xl),
            bottomLeft: Radius.circular(AppRadii.xl),
            bottomRight: Radius.circular(4),
          )
        : const BorderRadius.only(
            topLeft: Radius.circular(AppRadii.xl),
            topRight: Radius.circular(AppRadii.xl),
            bottomRight: Radius.circular(AppRadii.xl),
            bottomLeft: Radius.circular(4),
          );

    final fillColor = isSelf
        ? context.colors.bubbleOutgoing
        : selected
        ? context.colors.selectedTint
        : context.colors.bubbleIncoming;
    final baseBorderColor = isSelf
        ? context.colors.bubbleOutgoingBorder
        : context.colors.bubbleIncomingBorder;
    final bubbleShape = _focused
        ? RoundedRectangleBorder(
            side: BorderSide(color: theme.colorScheme.primary, width: 2),
            borderRadius: bubbleRadius,
          )
        : RoundedRectangleBorder(
            side: BorderSide(
              color: selected ? theme.colorScheme.primary : baseBorderColor,
              width: selected ? 1.5 : 1,
            ),
            borderRadius: bubbleRadius,
          );

    final translationText = turn.translation != null
        ? FormalTranslationFormatter.format(
            turn.translation!,
            targetLang: turn.tgtLang ?? 'vi',
            sourceText: turn.asrText,
            glossaryHits: turn.glossaryHits,
          )
        : (turn.status == 'processing'
              ? context.l.waiting
              : turn.status == 'no_speech'
              ? context.l.noSpeech
              : turn.error == 'translation_unavailable'
              ? context.l.translationUnavailable
              : context.l.error);
    final sourceText =
        turn.asrText ??
        (turn.status == 'no_speech'
            ? context.l.noSpeech
            : turn.status == 'error'
            ? context.l.error
            : context.l.processing);

    final card = Semantics(
      container: true,
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: bubbleRadius,
          boxShadow: [
            BoxShadow(
              color: context.colors.glassShadow,
              blurRadius: 16,
              offset: const Offset(0, 6),
              spreadRadius: -4,
            ),
          ],
        ),
        child: Material(
          color: fillColor,
          shape: bubbleShape,
          clipBehavior: Clip.antiAlias,
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              selected: selected,
              onTapHint: context.l.inspect,
              child: InkWell(
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(AppRadii.xl),
                  bottom: _showTranslation
                      ? Radius.zero
                      : const Radius.circular(AppRadii.sm),
                ),
                onTap: widget.onTap,
                onFocusChange: (focused) {
                  if (_focused != focused) setState(() => _focused = focused);
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (selected)
                            ExcludeSemantics(
                              child: MorphIcon(
                                icon: MorphIcons.chevronRight,
                                size: 15,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          Text(
                            _speakerDisplay(context, turn, speaker),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: roleColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.badgeBg,
                              borderRadius: BorderRadius.circular(AppRadii.pill),
                            ),
                            child: Text(
                              '${turn.srcLang?.toUpperCase() ?? '…'} → ${turn.tgtLang?.toUpperCase() ?? '…'}',
                              semanticsLabel: '$srcLabel to $tgtLabel',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: context.colors.badgeFg,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          if (turn.status != 'ok')
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ExcludeSemantics(
                                  child: MorphIcon(
                                    icon: statusIcon,
                                    size: 14,
                                    color: statusColor,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  statusLabel(context, turn.status),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: statusColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (widget.replyTarget != null) ...[
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: isSelf
                                ? context.colors.voiceChipOutgoing
                                : context.colors.rail,
                            border: Border.all(
                              color: isSelf
                                  ? context.colors.bubbleOutgoingBorder
                                  : context.colors.bubbleIncomingBorder,
                            ),
                            borderRadius: BorderRadius.circular(AppRadii.md),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  ExcludeSemantics(
                                    child: MorphIcon(
                                      icon: MorphIcons.reply,
                                      size: 13,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      context.l.replyingTo(
                                        widget.replyTarget!.idx,
                                        _speakerDisplay(
                                          context,
                                          widget.replyTarget!,
                                          widget.replyTargetSpeaker,
                                        ),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: theme.colorScheme.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              if ((widget.replyTarget!.asrText ??
                                      widget.replyTarget!.translation) !=
                                  null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  (widget.replyTarget!.asrText ??
                                      widget.replyTarget!.translation)!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      Text(sourceText, style: theme.textTheme.bodyLarge),
                    ],
                  ),
                ),
              ),
            ),
            GestureDetector(
              excludeFromSemantics: true,
              behavior: HitTestBehavior.translucent,
              onTap: widget.onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  0,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        TextButton.icon(
                          key: Key('toggle-translation-${turn.id}'),
                          onPressed: () => setState(
                            () => _showTranslation = !_showTranslation,
                          ),
                          icon: MorphIcon(
                            icon: _showTranslation
                                ? MorphIcons.chevronUp
                                : MorphIcons.chevronDown,
                            size: 18,
                          ),
                          label: Text(
                            _showTranslation
                                ? context.l.hideTranslation
                                : context.l.showTranslation,
                          ),
                        ),
                        if (widget.onReply != null)
                          TextButton.icon(
                            key: Key('reply-turn-${turn.id}'),
                            onPressed: widget.onReply,
                            icon: const MorphIcon(
                              icon: MorphIcons.reply,
                              size: 17,
                            ),
                            label: Text(context.l.replyTurn),
                          ),
                      ],
                    ),
                    AnimatedSize(
                      duration: reducedMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      alignment: Alignment.topLeft,
                      child: !_showTranslation
                          ? const SizedBox.shrink()
                          : Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.sm,
                                AppSpacing.xs,
                                0,
                                AppSpacing.xs,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Divider(height: 12),
                                  Text(
                                    context.l.translation,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    translationText,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (turn.glossaryHits.isNotEmpty) ...[
                                    const SizedBox(height: AppSpacing.sm),
                                    Wrap(
                                      spacing: AppSpacing.sm,
                                      runSpacing: 6,
                                      children: [
                                        for (final hit in turn.glossaryHits)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: context.colors.chipBg,
                                              border: Border.all(
                                                color: context.colors.chipBorder,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadii.sm,
                                                  ),
                                            ),
                                            child: Text(
                                              hit.first,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color:
                                                        context.colors.chipFg,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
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
    );

    if (!widget.useChatAlignment) return card;

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final fraction = constraints.maxWidth >= 640
            ? 0.78
            : scale > 1.5
            ? 0.96
            : 0.88;
        final maxWidth = math.min(constraints.maxWidth * fraction, 640.0);
        return Align(
          alignment: isSelf ? Alignment.centerRight : Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: !isSelf && scale <= 1.6
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExcludeSemantics(
                        child: Container(
                          width: 34,
                          height: 34,
                          margin: const EdgeInsets.only(bottom: 2),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: context.colors.avatarColorFor(
                              resolvedName ?? '?',
                              theme.brightness,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            _speakerInitial(resolvedName),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: context.colors.avatarForeground(
                                theme.brightness,
                              ),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(child: card),
                    ],
                  )
                : card,
          ),
        );
      },
    );
  }
}

class TurnInspector extends StatelessWidget {
  const TurnInspector({
    super.key,
    required this.turn,
    this.waveform,
    this.playbackProgress = 0.0,
    this.onClose,
    this.onAudio,
    this.onSeek,
    this.onDelete,
    this.playing = false,
  });
  final Turn? turn;
  final WaveformData? waveform;
  final double playbackProgress;
  final VoidCallback? onClose, onAudio, onDelete;
  final ValueChanged<double>? onSeek;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final t = turn;
    final theme = Theme.of(context);
    final effectiveWaveform = t == null
        ? null
        : (waveform ??
              WavCodec.buildPreviewWaveform(
                seed: '${t.id}:${t.idx}',
                durationSeconds: t.durationS,
              ));
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: MorphIcon(
                  icon: MorphIcons.activity,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    context.l.inspect,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if (onClose != null)
                IconButton(
                  onPressed: onClose,
                  tooltip: context.l.close,
                  icon: const MorphIcon(icon: MorphIcons.x, size: 20),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (t == null)
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: context.colors.glassSurface,
                border: Border.all(color: context.colors.glassStroke),
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
              child: Text(
                context.l.inspectHint,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else ...[
            if (t.status != 'ok') ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: context.colors.glassSurface,
                  border: Border.all(color: context.colors.glassStroke),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Text(
                  statusLabel(context, t.status),
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (effectiveWaveform != null) ...[
              Semantics(
                header: true,
                child: Text(
                  context.l.originalAudio,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AudioWaveformChart(
                key: const Key('turn-waveform-chart'),
                waveform: effectiveWaveform,
                playing: playing,
                progress: playbackProgress,
                onSeek: onSeek,
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('play-audio'),
                  onPressed: onAudio,
                  icon: MorphIcon(
                    icon: playing ? MorphIcons.stop : MorphIcons.play,
                    size: 18,
                  ),
                  label: Text(
                    playing ? context.l.stopAudio : context.l.audio,
                  ),
                ),
              ),
              if (onAudio == null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    context.l.audioUnavailable,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.xl),
              Semantics(
                header: true,
                child: Text(
                  context.l.voiceActivityTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              VoiceActivityChart(
                key: const Key('voice-activity-chart'),
                activity: WavCodec.analyzeVoiceActivity(
                  effectiveWaveform,
                  forceNoSpeech: t.status == 'no_speech',
                ),
                playing: playing,
                progress: playbackProgress,
                onSeek: onSeek,
              ),
            ],
            if (t.glossaryHits.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xl),
              Semantics(
                header: true,
                child: Text(
                  context.l.glossary,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final hit in t.glossaryHits)
                Container(
                  margin: const EdgeInsets.only(top: AppSpacing.sm),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        GlossaryTerm.capitalizeFirst(hit[0]),
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        GlossaryTerm.capitalizeFirst(hit[1]),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: AppSpacing.xl),
            const Divider(),
            const SizedBox(height: AppSpacing.xl),
            Semantics(
              header: true,
              child: Text(
                context.l.latency,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (t.tTotalMs == null)
              Text(
                context.l.notMeasured,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else
              Container(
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
                  children: [
                    for (final entry in {
                      'VAD': t.tVadMs,
                      'Speaker': t.tSpkMs,
                      'STT': t.tSttMs,
                      'MT': t.tMtMs,
                      'Total': t.tTotalMs,
                    }.entries) ...[
                      if (entry.key == 'Total')
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 6),
                          child: Divider(),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.key,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: entry.key == 'Total'
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                            Text(
                              entry.value == null ? '—' : '${entry.value} ms',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                fontWeight: entry.key == 'Total'
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            if (t.spkScore != null)
              Container(
                margin: const EdgeInsets.only(top: AppSpacing.lg),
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
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l.speakerMatch,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    Text(
                      t.spkScore!.toStringAsFixed(3),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            if (onDelete != null) ...[
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('inspector-delete-turn'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                    side: BorderSide(color: theme.colorScheme.error),
                  ),
                  onPressed: onDelete,
                  icon: MorphIcon(
                    icon: MorphIcons.trash,
                    size: 18,
                    color: theme.colorScheme.error,
                  ),
                  label: Text(context.l.deleteTurnAction),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
