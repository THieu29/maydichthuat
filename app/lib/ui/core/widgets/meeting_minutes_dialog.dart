import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/models.dart';
import '../../features/live_session/workspace_view_model.dart';
import '../l10n.dart';
import '../theme/app_tokens.dart';
import 'morph_icon.dart';

enum MeetingDocumentSection { summary, minutes }

class MeetingMinutesDialog extends StatefulWidget {
  const MeetingMinutesDialog({
    super.key,
    required this.model,
    required this.sessionId,
    this.section = MeetingDocumentSection.minutes,
  });

  final WorkspaceViewModel model;
  final String sessionId;
  final MeetingDocumentSection section;

  @override
  State<MeetingMinutesDialog> createState() => _MeetingMinutesDialogState();
}

class _MeetingMinutesDialogState extends State<MeetingMinutesDialog> {
  bool _generating = false;
  bool _deleting = false;
  bool _copied = false;
  Timer? _copiedTimer;
  Object? _error;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  bool get _busy => _generating || _deleting;

  Session? get _session =>
      widget.model.sessions.where((s) => s.id == widget.sessionId).firstOrNull;

  Future<void> _generate() async {
    if (_busy) return;
    setState(() {
      _generating = true;
      _error = null;
    });
    try {
      final locale = Localizations.localeOf(context).languageCode;
      await widget.model.generateAndSaveMinutes(
        widget.sessionId,
        locale: locale,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.section == MeetingDocumentSection.summary
                  ? context.l.summaryUpdated
                  : context.l.minutesUpdated,
            ),
          ),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = error);
      }
    } finally {
      if (mounted) {
        setState(() => _generating = false);
      }
    }
  }

  Future<void> _confirmDeleteMinutes() async {
    final session = _session;
    if (session == null || _busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l.confirmDeleteMinutesTitle),
        content: Text(
          dialogContext.l.confirmDeleteMinutesBody(session.title),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.l.cancel),
          ),
          FilledButton(
            key: const Key('confirm-delete-minutes-btn'),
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
    if (confirmed != true || !mounted) return;
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      await widget.model.clearSessionMinutes(widget.sessionId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l.minutesDeleted)),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = error);
      }
    } finally {
      if (mounted) {
        setState(() => _deleting = false);
      }
    }
  }

  Future<void> _copy(String text, String feedback) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    _copiedTimer?.cancel();
    setState(() => _copied = true);
    _copiedTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _copied = false);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(feedback)),
    );
  }

  static String _formatTimestamp(DateTime dt) {
    final local = dt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.model,
    builder: (context, _) {
      final session = _session;
      final theme = Theme.of(context);
      final isSummary = widget.section == MeetingDocumentSection.summary;
      final summaryText = session?.summary?.trim();
      final minutesText = session?.minutesMd?.trim();
      final hasDoc = isSummary
          ? (summaryText?.isNotEmpty ?? false)
          : (minutesText?.isNotEmpty ?? false);
      final sectionLabel =
          isSummary ? context.l.summaryTabTitle : context.l.minutesTabTitle;
      final copyText = isSummary ? summaryText : minutesText;
      final copyFeedback =
          isSummary ? context.l.copiedSummary : context.l.copied;

      return AlertDialog(
        scrollable: true,
        title: Semantics(
          header: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: MorphIcon(
                    icon: isSummary ? MorphIcons.sparkles : MorphIcons.file,
                    size: 22,
                    color: isSummary
                        ? context.colors.accentVioletFg
                        : theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  session == null
                      ? sectionLabel
                      : '$sectionLabel · ${session.title}',
                ),
              ),
            ],
          ),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasDoc && session?.summarizedAt != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.rail,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                    ),
                    child: Text(
                      _formatTimestamp(session!.summarizedAt!),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              if (_error != null)
                Semantics(
                  container: true,
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    child: Row(
                      children: [
                        MorphIcon(
                          icon: MorphIcons.alert,
                          color: theme.colorScheme.error,
                          size: 18,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            context.apiErrorMessage(_error!),
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (!hasDoc)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: context.colors.rail,
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: Text(
                    isSummary ? context.l.noSummaryYet : context.l.noMinutesYet,
                  ),
                )
              else if (isSummary) ...[
                Semantics(
                  header: true,
                  child: Text(
                    context.l.summarySection,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: context.colors.rail,
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant,
                    ),
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: SelectionArea(
                    child: Text(
                      summaryText!,
                      key: const Key('minutes-summary-text'),
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
                    ),
                  ),
                ),
              ] else ...[
                Semantics(
                  header: true,
                  child: Text(
                    context.l.minutesSection,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant,
                    ),
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: SelectionArea(
                    child: Text(
                      minutesText!,
                      key: const Key('minutes-md-text'),
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.55),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          if (hasDoc)
            OutlinedButton.icon(
              key: const Key('delete-minutes-btn'),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
                side: BorderSide(
                  color: theme.colorScheme.error.withValues(alpha: 0.45),
                ),
              ),
              onPressed: _busy ? null : _confirmDeleteMinutes,
              icon: const MorphIcon(icon: MorphIcons.trash, size: 18),
              label: Text(
                isSummary ? context.l.deleteSummary : context.l.deleteMinutes,
              ),
            ),
          if (hasDoc && copyText != null)
            OutlinedButton.icon(
              key: Key(isSummary ? 'copy-summary-btn' : 'copy-minutes-btn'),
              onPressed: _busy ? null : () => _copy(copyText, copyFeedback),
              icon: MorphIcon(
                icon: _copied ? MorphIcons.check : MorphIcons.copy,
                size: 18,
              ),
              label: Text(
                isSummary ? context.l.copySummary : context.l.copyMinutes,
              ),
            ),
          FilledButton.icon(
            key: const Key('generate-minutes-btn'),
            onPressed: _busy || session == null ? null : _generate,
            icon: MorphIcon(
              icon: hasDoc
                  ? MorphIcons.refresh
                  : (isSummary ? MorphIcons.sparkles : MorphIcons.summarize),
              size: 18,
            ),
            label: Text(
              _generating
                  ? context.l.loading
                  : isSummary
                  ? (hasDoc
                        ? context.l.regenerateSummary
                        : context.l.generateSummary)
                  : (hasDoc
                        ? context.l.regenerateMinutes
                        : context.l.generateMinutes),
            ),
          ),
          TextButton(
            key: const Key('close-minutes-btn'),
            onPressed: () => Navigator.pop(context),
            child: Text(context.l.close),
          ),
        ],
      );
    },
  );
}
