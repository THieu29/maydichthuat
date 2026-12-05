import 'package:flutter/material.dart';

import '../../../data/services/app_audio_player.dart';
import '../../../data/services/app_audio_recorder.dart';
import '../../../domain/models/models.dart';
import '../../core/l10n.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/morph_icon.dart';
import '../../core/widgets/turn_row.dart';
import '../live_session/live_session_screen.dart';
import '../live_session/workspace_view_model.dart';
import '../sessions_devices/sessions_devices_screen.dart';

class HomeWorkspaceScreen extends StatefulWidget {
  const HomeWorkspaceScreen({
    super.key,
    required this.model,
    this.pickWav,
    this.onPlayAudio,
    this.recorder,
    this.audioPlayer,
  });

  final WorkspaceViewModel model;
  final Future<List<int>?> Function()? pickWav;
  final Future<void> Function(Uri uri)? onPlayAudio;
  final AppAudioRecorder? recorder;
  final AppAudioPlayer? audioPlayer;

  @override
  State<HomeWorkspaceScreen> createState() => _HomeWorkspaceScreenState();
}

class _HomeWorkspaceScreenState extends State<HomeWorkspaceScreen> {
  final Set<String> _selectedSessionIds = {};
  bool _mobileShowingSession = false;

  WorkspaceViewModel get model => widget.model;

  @override
  void initState() {
    super.initState();
    widget.model.addListener(_onModelChanged);
  }

  @override
  void dispose() {
    widget.model.removeListener(_onModelChanged);
    super.dispose();
  }

  void _onModelChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _openSession(
    Session session, {
    required bool isSplitDesktop,
  }) async {
    await model.refresh(selectSession: session.id);
    if (!mounted) return;
    if (!isSplitDesktop) {
      setState(() => _mobileShowingSession = true);
    }
  }

  Future<void> _createOrEditSession(
    BuildContext context, {
    Session? session,
  }) async {
    final saved = await showDialog<Session>(
      context: context,
      builder: (_) => SessionEditor(model: model, session: session),
    );
    if (saved == null) return;
    await model.refresh(selectSession: saved.id);
  }

  Future<void> _confirmAndDelete(
    BuildContext context,
    List<String> ids, {
    String? singleTitle,
  }) async {
    if (ids.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l.confirmDeleteTitle),
        content: Text(
          ids.length == 1 && singleTitle != null
              ? dialogContext.l.confirmDeleteSingle(singleTitle)
              : dialogContext.l.confirmDeleteMultiple(ids.length),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.l.cancel),
          ),
          FilledButton(
            key: const Key('confirm-delete-btn'),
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
      await model.deleteSessions(ids);
      if (mounted) {
        setState(() => _selectedSessionIds.removeAll(ids));
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l.deletedSessions(ids.length))),
        );
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.apiErrorMessage(error))),
        );
      }
    }
  }

  Widget _buildLeftWorkspacePane(
    BuildContext context, {
    required bool isSplitDesktop,
  }) {
    final theme = Theme.of(context);
    final existingIds = {for (final s in model.sessions) s.id};
    _selectedSessionIds.removeWhere((id) => !existingIds.contains(id));
    final allSelected =
        model.sessions.isNotEmpty &&
        _selectedSessionIds.length == model.sessions.length;

    return ColoredBox(
      color: isSplitDesktop
          ? theme.colorScheme.surface
          : context.colors.chatCanvas,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isSplitDesktop ? double.infinity : 880,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(
              isSplitDesktop ? AppSpacing.md : AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      key: const Key('create-session'),
                      onPressed: () => _createOrEditSession(context),
                      icon: const MorphIcon(icon: MorphIcons.plus, size: 18),
                      label: Text(context.l.newSession),
                    ),
                    if (model.sessions.isNotEmpty) ...[
                      OutlinedButton.icon(
                        key: const Key('select-all-sessions'),
                        onPressed: () => setState(() {
                          if (allSelected) {
                            _selectedSessionIds.clear();
                          } else {
                            _selectedSessionIds
                              ..clear()
                              ..addAll(existingIds);
                          }
                        }),
                        icon: MorphIcon(
                          icon: allSelected
                              ? MorphIcons.deselect
                              : MorphIcons.selectAll,
                          size: 18,
                        ),
                          label: Text(
                            allSelected
                                ? context.l.clearSelection
                                : context.l.selectAll,
                          ),
                        ),
                      if (_selectedSessionIds.isNotEmpty)
                        OutlinedButton.icon(
                          key: const Key('delete-selected-sessions'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.colorScheme.error,
                            side: BorderSide(color: theme.colorScheme.error),
                          ),
                          onPressed: () => _confirmAndDelete(
                            context,
                            _selectedSessionIds.toList(),
                          ),
                          icon: const MorphIcon(
                            icon: MorphIcons.trash,
                            size: 18,
                          ),
                          label: Text(
                            context.l.deleteSelected(
                              _selectedSessionIds.length,
                            ),
                          ),
                        )
                      else
                        OutlinedButton.icon(
                          key: const Key('delete-all-sessions'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.colorScheme.error,
                            side: BorderSide(color: theme.colorScheme.error),
                          ),
                          onPressed: () {
                            setState(() {
                              _selectedSessionIds
                                ..clear()
                                ..addAll(existingIds);
                            });
                            _confirmAndDelete(context, existingIds.toList());
                          },
                          icon: const MorphIcon(
                            icon: MorphIcons.trash,
                            size: 18,
                          ),
                          label: Text(context.l.deleteAllSessions),
                        ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (model.sessions.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                    ),
                    child: Text(context.l.noSession),
                  ),
                for (final session in model.sessions)
                  _buildConversationCard(
                    context,
                    session,
                    isSplitDesktop: isSplitDesktop,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConversationCard(
    BuildContext context,
    Session session, {
    required bool isSplitDesktop,
  }) {
    final theme = Theme.of(context);
    final isActive = model.sessionId == session.id;
    final isSelected = _selectedSessionIds.contains(session.id);
    final highlighted = isActive || isSelected;
    final trimmed = session.title.trim();
    final initial = trimmed.isEmpty
        ? '?'
        : String.fromCharCode(trimmed.runes.first).toUpperCase();
    final avatarBg = context.colors.avatarColorFor(
      session.title,
      theme.brightness,
    );
    final hasDoc =
        (session.summary?.trim().isNotEmpty ?? false) ||
        (session.minutesMd?.trim().isNotEmpty ?? false);

    return Padding(
      key: Key('session-card-${session.id}'),
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Material(
        color: highlighted
            ? context.colors.selectedTint
            : theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: highlighted
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant,
            width: isActive ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Semantics(
              label: '${context.l.chooseSession}: ${session.title}',
              child: SizedBox(
                width: 48,
                height: 48,
                child: Checkbox(
                  key: Key('select-session-${session.id}'),
                  value: isSelected,
                  onChanged: (checked) => setState(() {
                    if (checked ?? false) {
                      _selectedSessionIds.add(session.id);
                    } else {
                      _selectedSessionIds.remove(session.id);
                    }
                  }),
                ),
              ),
            ),
            Expanded(
              child: InkWell(
                key: Key('open-session-${session.id}'),
                onTap: () => _openSession(
                  session,
                  isSplitDesktop: isSplitDesktop,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xs,
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: avatarBg,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            initial,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: context.colors.avatarForeground(
                                theme.brightness,
                              ),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              session.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: isActive
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  modeLabel(context, session.translateMode),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                if (hasDoc)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.colors.accentEmeraldBg,
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.pill,
                                      ),
                                    ),
                                    child: Text(
                                      context.l.hasMinutes,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color:
                                                context.colors.accentEmeraldFg,
                                            fontWeight: FontWeight.w600,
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
            IconButton(
              key: Key('edit-session-${session.id}'),
              tooltip: context.l.editSession,
              onPressed: () => _createOrEditSession(context, session: session),
              icon: const MorphIcon(icon: MorphIcons.edit, size: 18),
            ),
            IconButton(
              key: Key('delete-session-${session.id}'),
              tooltip: context.l.deleteSession,
              style: IconButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              onPressed: () => _confirmAndDelete(
                context,
                [session.id],
                singleTitle: session.title,
              ),
              icon: const MorphIcon(icon: MorphIcons.trash, size: 18),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: model,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1);
            final splitDesktop =
                constraints.maxWidth >= 1000 && textScale <= 1.5;

            if (splitDesktop) {
              return Row(
                children: [
                  SizedBox(
                    width: 320,
                    child: _buildLeftWorkspacePane(
                      context,
                      isSplitDesktop: true,
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: LiveSessionScreen(
                      model: model,
                      pickWav: widget.pickWav,
                      onPlayAudio: widget.onPlayAudio,
                      recorder: widget.recorder,
                      audioPlayer: widget.audioPlayer,
                      embeddedInHome: true,
                    ),
                  ),
                ],
              );
            }

            if (_mobileShowingSession && model.session != null) {
              return LiveSessionScreen(
                model: model,
                pickWav: widget.pickWav,
                onPlayAudio: widget.onPlayAudio,
                recorder: widget.recorder,
                audioPlayer: widget.audioPlayer,
                embeddedInHome: true,
                onBack: () => setState(() => _mobileShowingSession = false),
              );
            }

            return _buildLeftWorkspacePane(
              context,
              isSplitDesktop: false,
            );
          },
        );
      },
    );
  }
}
