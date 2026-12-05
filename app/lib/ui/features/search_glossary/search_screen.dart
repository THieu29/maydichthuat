import 'package:flutter/material.dart';

import '../../../data/services/vtrans_api_client.dart';
import '../../../domain/models/models.dart';
import '../../../domain/search_text.dart';
import '../../core/l10n.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/morph_icon.dart';
import '../../core/widgets/turn_row.dart';
import '../live_session/workspace_view_model.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.model});
  final WorkspaceViewModel model;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  List<Turn> _results = [];
  bool _busy = false, _failed = false;
  int _generation = 0;
  @override
  void dispose() {
    _generation++;
    _query.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final results = query.trim().isEmpty
          ? <Turn>[]
          : await widget.model.repository.searchTurns(query);
      if (mounted && generation == _generation) {
        setState(() => _results = results);
      }
    } on Object {
      if (mounted && generation == _generation) setState(() => _failed = true);
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Future<void> _openAddTermDialog(BuildContext context) async {
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => GlossaryTermEditor(model: widget.model),
    );
    if (added == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l.glossaryTermAdded)),
      );
    }
  }

  Future<void> _openEditTermDialog(
    BuildContext context,
    GlossaryTerm term,
  ) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => GlossaryTermEditor(model: widget.model, term: term),
    );
    if (updated == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l.glossaryTermUpdated)),
      );
    }
  }

  Future<void> _confirmDeleteTerm(
    BuildContext context,
    GlossaryTerm term,
  ) async {
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l.confirmDeleteGlossaryTitle),
        content: Text(
          dialogContext.l.confirmDeleteGlossaryBody(
            GlossaryTerm.capitalizeEnglishWords(term.en),
            GlossaryTerm.capitalizeFirst(term.vi),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.l.cancel),
          ),
          FilledButton(
            key: const Key('confirm-delete-glossary-btn'),
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(dialogContext.l.deleteAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await widget.model.deleteGlossaryTerm(term.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l.glossaryTermDeleted)),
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

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.model,
    builder: (context, _) {
      final reducedMotion = MediaQuery.disableAnimationsOf(context);
      final theme = Theme.of(context);
      final q = searchText(_query.text);
      final terms = widget.model.glossary
          .where(
            (t) => searchText(
              '${t.abbr ?? ''} ${t.displayAbbreviation ?? ''} '
              '${t.vi} ${t.en} '
              '${t.aliasesVi.join(' ')} ${t.aliasesEn.join(' ')}',
            ).contains(q),
          )
          .toList();
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              Semantics(
                header: true,
                child: Text(
                  context.l.search,
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              TextField(
                key: const Key('search-input'),
                controller: _query,
                textInputAction: TextInputAction.search,
                onChanged: _search,
                decoration: InputDecoration(
                  labelText: context.l.searchHint,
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
                  prefixIcon: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: MorphIcon(icon: MorphIcons.search, size: 20),
                    ),
                  ),
                  suffixIcon: _query.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: context.l.clearSearch,
                          onPressed: () {
                            _query.clear();
                            _search('');
                          },
                          icon: const MorphIcon(icon: MorphIcons.x, size: 18),
                        ),
                ),
              ),
              if (_busy)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: LinearProgressIndicator(
                    value: reducedMotion ? 0.65 : null,
                    semanticsLabel: context.l.loading,
                  ),
                ),
              if (_failed)
                Semantics(
                  container: true,
                  liveRegion: true,
                  child: TextButton.icon(
                    onPressed: () => _search(_query.text),
                    icon: MorphIcon(
                      icon: MorphIcons.alert,
                      size: 18,
                      color: theme.colorScheme.error,
                    ),
                    label: Text(context.l.retry),
                  ),
                ),
              if (q.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xl),
                Semantics(
                  header: true,
                  child: Text(
                    context.l.searchTurns,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (_results.isEmpty && !_busy)
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                      child: Text(context.l.noResults),
                    ),
                  ),
                for (final turn in _results)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: TurnRow(
                      turn: turn,
                      speaker: widget.model.speaker(turn.speakerId),
                      initiallyExpanded: true,
                      useChatAlignment: false,
                      onTap: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        sheetAnimationStyle: reducedMotion
                            ? AnimationStyle.noAnimation
                            : null,
                        builder: (context) => SizedBox(
                          height: MediaQuery.sizeOf(context).height * .75,
                          child: TurnInspector(
                            turn: turn,
                            waveform: widget.model.waveformForTurn(turn),
                            onClose: () => Navigator.pop(context),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: AppSpacing.xl),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      context.l.glossary,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  FilledButton.icon(
                    key: const Key('add-glossary-term'),
                    onPressed: () => _openAddTermDialog(context),
                    icon: const MorphIcon(icon: MorphIcons.plus, size: 18),
                    label: Text(context.l.addGlossaryTerm),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (terms.isEmpty)
                Semantics(
                  container: true,
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: Text(context.l.noResults),
                  ),
                )
              else
                Material(
                  key: const Key('glossary-table'),
                  color: theme.colorScheme.surface,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: theme.colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 600;
                      final hasMutableTerms =
                          widget.model.repository.isDemo ||
                          terms.any((t) => t.owner != null);
                      final showActionsColumn = wide && hasMutableTerms;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _GlossaryTableHeader(showActions: showActionsColumn),
                          for (final term in terms)
                            _GlossaryTableRow(
                              term: term,
                              wide: wide,
                              showActionsColumn: showActionsColumn,
                              onEdit:
                                  widget.model.repository.isDemo ||
                                      term.owner != null
                                  ? () => _openEditTermDialog(context, term)
                                  : null,
                              onDelete:
                                  widget.model.repository.isDemo ||
                                      term.owner != null
                                  ? () => _confirmDeleteTerm(context, term)
                                  : null,
                            ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _GlossaryTableHeader extends StatelessWidget {
  const _GlossaryTableHeader({required this.showActions});

  final bool showActions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onSurface,
    );
    return Container(
      color: context.colors.rail,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 2,
            child: Semantics(
              header: true,
              child: Text(context.l.colAbbreviation, style: style),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            flex: 3,
            child: Semantics(
              header: true,
              child: Text(context.l.colEnglish, style: style),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            flex: 3,
            child: Semantics(
              header: true,
              child: Text(context.l.colVietnamese, style: style),
            ),
          ),
          if (showActions) ...[
            const SizedBox(width: AppSpacing.md),
            SizedBox(
              width: 100,
              child: Semantics(
                header: true,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(context.l.glossaryActions, style: style),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GlossaryTableRow extends StatelessWidget {
  const _GlossaryTableRow({
    required this.term,
    required this.wide,
    required this.showActionsColumn,
    this.onEdit,
    this.onDelete,
  });

  final GlossaryTerm term;
  final bool wide;
  final bool showActionsColumn;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final abbr = term.displayAbbreviation;
    final hasActions = onEdit != null || onDelete != null;
    final columnsRow = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: abbr == null
              ? Text(
                  '—',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              : Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.chipBg,
                      border: Border.all(color: context.colors.chipBorder),
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                    ),
                    child: Text(
                      abbr,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: context.colors.chipFg,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          flex: 3,
          child: Text(
            GlossaryTerm.capitalizeEnglishWords(term.en),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          flex: 3,
          child: Text(
            GlossaryTerm.capitalizeFirst(term.vi),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        if (wide && showActionsColumn) ...[
          const SizedBox(width: AppSpacing.md),
          SizedBox(
            width: 100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (onEdit != null)
                  IconButton(
                    key: Key('edit-glossary-${term.id}'),
                    tooltip: context.l.editGlossaryTerm,
                    onPressed: onEdit,
                    icon: const MorphIcon(icon: MorphIcons.edit, size: 18),
                  ),
                if (onDelete != null)
                  IconButton(
                    key: Key('delete-glossary-${term.id}'),
                    tooltip: context.l.deleteGlossaryTerm,
                    onPressed: onDelete,
                    icon: MorphIcon(
                      icon: MorphIcons.trash,
                      size: 18,
                      color: theme.colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );

    return Semantics(
      container: true,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: !wide && hasActions
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  columnsRow,
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        if (onEdit != null)
                          TextButton.icon(
                            key: Key('edit-glossary-${term.id}'),
                            onPressed: onEdit,
                            icon: const MorphIcon(
                              icon: MorphIcons.edit,
                              size: 16,
                            ),
                            label: Text(context.l.editAction),
                          ),
                        if (onDelete != null)
                          TextButton.icon(
                            key: Key('delete-glossary-${term.id}'),
                            style: TextButton.styleFrom(
                              foregroundColor: theme.colorScheme.error,
                            ),
                            onPressed: onDelete,
                            icon: MorphIcon(
                              icon: MorphIcons.trash,
                              size: 16,
                              color: theme.colorScheme.error,
                            ),
                            label: Text(context.l.deleteAction),
                          ),
                      ],
                    ),
                  ),
                ],
              )
            : columnsRow,
      ),
    );
  }
}

class GlossaryTermEditor extends StatefulWidget {
  const GlossaryTermEditor({super.key, required this.model, this.term});

  final WorkspaceViewModel model;
  final GlossaryTerm? term;

  @override
  State<GlossaryTermEditor> createState() => _GlossaryTermEditorState();
}

class _GlossaryTermEditorState extends State<GlossaryTermEditor> {
  final _form = GlobalKey<FormState>();
  final _abbr = TextEditingController();
  final _en = TextEditingController();
  final _vi = TextEditingController();
  bool _saving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final existing = widget.term;
    if (existing != null) {
      _abbr.text = existing.abbr ?? existing.displayAbbreviation ?? '';
      _en.text = existing.en;
      _vi.text = existing.vi;
    }
  }

  @override
  void dispose() {
    _abbr.dispose();
    _en.dispose();
    _vi.dispose();
    super.dispose();
  }

  String? _validateTerm(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty || trimmed.length > GlossaryTerm.maxTermLength) {
      return context.l.invalidTermText;
    }
    return null;
  }

  String? _validateAbbr(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.length > GlossaryTerm.maxAbbrLength) {
      return context.l.invalidAbbreviation;
    }
    return null;
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _errorMessage = null;
    });
    try {
      final existing = widget.term;
      if (existing == null) {
        await widget.model.createGlossaryTerm(
          abbreviation: _abbr.text,
          en: _en.text,
          vi: _vi.text,
        );
      } else {
        await widget.model.updateGlossaryTerm(
          existing.id,
          abbreviation: _abbr.text,
          en: _en.text,
          vi: _vi.text,
        );
      }
      if (mounted) {
        Navigator.pop(context, true);
      }
    } on VtransApiException catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage =
              error.statusCode == 409 ||
                  error.code == VtransErrorCode.deviceConflict
              ? context.l.duplicateGlossaryTerm
              : context.apiErrorMessage(error);
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() => _errorMessage = context.apiErrorMessage(error));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(
        widget.term == null
            ? context.l.addGlossaryTerm
            : context.l.editGlossaryTerm,
      ),
      content: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('glossary-abbr'),
                  controller: _abbr,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: context.l.colAbbreviation,
                    hintText: context.l.abbreviationHint,
                  ),
                  validator: _validateAbbr,
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  key: const Key('glossary-en'),
                  controller: _en,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: context.l.colEnglish,
                  ),
                  validator: _validateTerm,
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  key: const Key('glossary-vi'),
                  controller: _vi,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: context.l.colVietnamese,
                  ),
                  validator: _validateTerm,
                  onFieldSubmitted: (_) => _submit(),
                ),
                if (_errorMessage != null)
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.lg),
                      child: Row(
                        children: [
                          MorphIcon(
                            icon: MorphIcons.alert,
                            size: 18,
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(color: theme.colorScheme.error),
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
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: Text(context.l.cancel),
        ),
        FilledButton(
          key: const Key('save-glossary-term'),
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? context.l.loading : context.l.save),
        ),
      ],
    );
  }
}
