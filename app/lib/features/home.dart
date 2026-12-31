import 'package:flutter/material.dart';

import '../domain/analysis.dart';
import '../domain/catalog.dart';
import '../domain/notebook.dart';
import '../domain/observation.dart';
import '../ui/animal.dart';
import '../ui/landscape.dart';
import '../ui/paper.dart';
import 'archive.dart';
import 'dog_poses.dart';
import 'journal.dart';
import 'pickers.dart';
import 'result.dart';
import 'save_dialog.dart';
import 'suggestions.dart';

class NotebookHome extends StatefulWidget {
  const NotebookHome({super.key, required this.journal});
  final Journal journal;
  @override
  State<NotebookHome> createState() => _NotebookHomeState();
}

class _NotebookHomeState extends State<NotebookHome> {
  Observation draft = Observation(species: Species.dog);
  String? highlight;
  Journal get journal => widget.journal;
  Catalog get catalog => journal.catalogs[draft.species]!;

  void _edit(Observation value, [String? group]) {
    setState(() {
      draft = value;
      highlight = group;
    });
  }

  Future<void> _pick({String? group, String? focus}) async {
    final next = group == null
        ? await chooseContext(context, catalog, draft)
        : await chooseGroup(context, catalog, draft, group, focus: focus);
    if (next != null && mounted) _edit(next, group);
  }

  void _backToForm(Observation input, {bool clarify = false, String? focus}) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    _edit(input);
    if (clarify) _pick(group: catalog.signals[focus]?.group, focus: focus);
  }

  void _open(Episode episode, {bool archived = false, bool replace = false}) {
    final route = MaterialPageRoute<void>(
      builder: (screen) => ResultPage(
        journal: journal,
        episode: episode,
        archived: archived,
        onEdit: _backToForm,
        onRepeat: (value) => _calculate(
          screen,
          value,
          replace: true,
          updateDraft: episode.result.clarification != null,
        ),
        onClarify: (id) =>
            _backToForm(episode.result.input, clarify: true, focus: id),
      ),
    );
    final nav = Navigator.of(context);
    if (replace) {
      nav.pushReplacement(route);
    } else {
      nav.push(route);
    }
  }

  Future<void> _calculate(
    BuildContext screen,
    Observation value, {
    bool replace = false,
    bool updateDraft = false,
  }) async {
    if (journal.saving) return;
    final route = ModalRoute.of(screen)!;
    final initialDraft = draft;
    final episode = journal.compute(value);
    final saved = await journal.saveWithRetry(
      screen,
      journal.book.add(episode),
    );
    // Saving may finish after a draft edit or during a route's exit animation.
    if (!saved || !mounted || !screen.mounted || !route.isCurrent) return;
    if (!identical(initialDraft, draft)) return;
    if (updateDraft) _edit(value);
    _open(episode, replace: replace);
  }

  void _history() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HistoryPage(
          journal: journal,
          onOpen: (e) => _open(e, archived: true),
          onRepeat: (screen, input) => _calculate(screen, input),
        ),
      ),
    );
  }

  void _settings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SettingsPage(journal: journal)),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: journal,
    builder: (context, _) {
      final split = wide(context);
      final small = MediaQuery.sizeOf(context).width < 370;
      final compact = !split && shortPage(context);
      final dog = draft.species == Species.dog;
      final groups = catalog.signals.values.map((s) => s.group).toSet();
      final selected = draft.signals.keys.where(
        (id) => draft.presence(id) != Presence.unknown,
      );
      final hasValues = draft.signals.isNotEmpty || draft.context != null;
      final preview = analyze(catalog, draft);
      final action = ActionButton(
        'Разобрать',
        journal.saving ? null : () => _calculate(context, draft),
      );
      final left = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SpeciesBar(journal.catalogs, draft.species, (s) {
            if (s != draft.species) _edit(draft.changeSpecies(s));
          }),
          SizedBox(height: split ? 18 : 8),
          Landscape(
            draft.species,
            height: split
                ? 355
                : compact
                ? 86
                : 148,
            highlight: highlight,
          ),
          if (split || dog) ...[
            SizedBox(height: split ? 18 : 8),
            _Shortcuts(onPoses: dog ? _poses : null, onExamples: _examples),
          ],
          if (split) ...[
            const SizedBox(height: 12),
            Text(
              'Готовых наблюдений — ${catalog.examples.length}. Можно изменить любой ответ.',
              textAlign: TextAlign.center,
              style: detail,
            ),
          ],
        ],
      );
      final clear = TextButton.icon(
        onPressed: _clear,
        icon: const Icon(Icons.refresh_rounded, size: 20),
        label: const Text('Очистить'),
      );
      final form = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Что заметили?',
                  style: heading.copyWith(
                    fontSize: split
                        ? 34
                        : small
                        ? 22
                        : 26,
                  ),
                ),
              ),
              if (!split && !dog)
                TextButton.icon(
                  onPressed: _examples,
                  icon: const Icon(Icons.menu_book_outlined, size: 18),
                  label: const Text('Примеры'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                  ),
                )
              else if (hasValues && split)
                clear,
            ],
          ),
          if (split) ...[
            const SizedBox(height: 6),
            const Text(
              'Выберите ситуацию и отметьте то, что видели или слышали.',
              style: body,
            ),
          ],
          SizedBox(height: split ? 18 : 4),
          _Situation(value: catalog.contexts[draft.context], onTap: _pick),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
              final columns = constraints.maxWidth / scale >= 285 ? 2 : 1;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final group in groups)
                    SizedBox(
                      width: (constraints.maxWidth + 10) / columns - 10,
                      child: _GroupRow(
                        group: group,
                        selected: [
                          for (final id in selected)
                            if (catalog.signals[id]!.group == group)
                              (catalog.signals[id]!.label, draft.presence(id)),
                        ],
                        onTap: () => _pick(group: group),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _search,
                icon: const Icon(Icons.search_rounded),
                label: const Text('Найти признак'),
              ),
              if (hasValues && !split) clear,
            ],
          ),
          if (preview.primary == null) ...[
            const Divider(),
            const SizedBox(height: 12),
            Suggestions(catalog: catalog, analysis: preview, onChange: _edit),
          ] else
            Row(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 19,
                  color: context.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Есть совпадение. Можно разобрать.',
                    style: detail.copyWith(color: context.accent),
                  ),
                ),
              ],
            ),
          if (split) ...[const SizedBox(height: 12), action],
        ],
      );
      return NotebookPage(
        bar: Bar(onHistory: _history, onSettings: _settings),
        saving: journal.saving,
        maxWidth: split ? 1060 : 590,
        bottomAction: split ? null : action,
        child: split
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 43, child: left),
                  const SizedBox(width: 56),
                  Expanded(flex: 57, child: form),
                ],
              )
            : Column(
                children: [
                  left,
                  SizedBox(height: dog ? 12 : 4),
                  form,
                ],
              ),
      );
    },
  );

  Future<void> _search() async {
    final next = await searchSignals(context, catalog, draft);
    if (mounted && next != null) _edit(next.input, next.group);
  }

  Future<void> _poses() async {
    final next = await chooseDogPose(context, catalog, draft);
    if (mounted && next != null) _edit(next);
  }

  void _clear() => _edit(Observation(species: draft.species));
  Future<void> _examples() async {
    final example = await chooseExample(context, catalog);
    if (mounted && example != null) _edit(example);
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.onPoses, required this.onExamples});
  final VoidCallback? onPoses;
  final VoidCallback onExamples;

  @override
  Widget build(BuildContext context) {
    final examples = OutlinedButton.icon(
      onPressed: onExamples,
      icon: const Icon(Icons.menu_book_outlined, size: 19),
      label: Text(wide(context) ? 'Выбрать пример' : 'Примеры'),
    );
    if (onPoses == null) return examples;
    final poses = TextButton.icon(
      onPressed: onPoses,
      icon: const Icon(Icons.pets_rounded, size: 19),
      label: const Text('Позы собак'),
      style: TextButton.styleFrom(backgroundColor: context.tint),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaledWidth =
            constraints.maxWidth *
            16 /
            MediaQuery.textScalerOf(context).scale(16);
        if (scaledWidth < (wide(context) ? 370 : 280)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [poses, const SizedBox(height: 8), examples],
          );
        }
        return Row(
          children: [
            Expanded(flex: 5, child: poses),
            const SizedBox(width: 10),
            Expanded(flex: wide(context) ? 6 : 5, child: examples),
          ],
        );
      },
    );
  }
}

class _SpeciesBar extends StatelessWidget {
  const _SpeciesBar(this.catalogs, this.selected, this.onSelect);
  final Map<Species, Catalog> catalogs;
  final Species selected;
  final ValueChanged<Species> onSelect;
  @override
  Widget build(BuildContext context) {
    final stacked =
        MediaQuery.textScalerOf(context).scale(16) > 20 &&
        MediaQuery.sizeOf(context).width < 470;
    Widget item(Species species) {
      final active = selected == species;
      return Semantics(
        selected: active,
        button: true,
        child: Material(
          color: active ? context.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: () => onSelect(species),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (active) ...[
                    const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 3),
                  ],
                  Flexible(
                    child: Text(
                      catalogs[species]!.label,
                      style: label.copyWith(
                        fontSize: MediaQuery.sizeOf(context).width < 370
                            ? 14
                            : 16,
                        color: active ? Colors.white : ink,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: context.tint,
      ),
      child: stacked
          ? Column(
              children: [for (final species in Species.values) item(species)],
            )
          : Row(
              children: [
                for (final species in Species.values)
                  Expanded(child: item(species)),
              ],
            ),
    );
  }
}

class _Situation extends StatelessWidget {
  const _Situation({required this.value, required this.onTap});
  final String? value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: context.accent.withValues(alpha: .45)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: shortPage(context) ? 8 : 12,
          ),
          child: Row(
            children: [
              Icon(Icons.place_outlined, color: context.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ситуация',
                      style: detail.copyWith(
                        fontWeight: FontWeight.w600,
                        color: context.accent,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value ?? 'Что происходило?',
                      style: body.copyWith(color: value == null ? muted : ink),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.expand_more_rounded, color: context.accent),
            ],
          ),
        ),
      ),
    ),
  );
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({
    required this.group,
    required this.selected,
    required this.onTap,
  });
  final String group;
  final List<(String, Presence)> selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 400;
    final active = selected.isNotEmpty;
    final corners = BorderRadius.circular(14);
    return Semantics(
      key: ValueKey(active ? 'marked.$group' : 'empty.$group'),
      button: true,
      child: Material(
        color: active ? context.tint : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: corners,
          side: BorderSide(color: active ? context.accent : rule),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: corners,
          child: Container(
            constraints: BoxConstraints(
              minHeight: shortPage(context) ? 48 : 58,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: narrow ? 7 : 12,
              vertical: 8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    GroupIcon(group),
                    SizedBox(width: narrow ? 5 : 10),
                    Expanded(
                      child: Text(
                        group,
                        style: label.copyWith(
                          fontSize: narrow ? 14 : 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Icon(
                      active
                          ? Icons.check_circle_rounded
                          : Icons.chevron_right_rounded,
                      size: 18,
                      color: active ? context.accent : muted,
                    ),
                  ],
                ),
                for (final (name, value) in selected)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      '${value == Presence.seen ? "Да" : "Нет"} · $name',
                      style: detail.copyWith(color: context.accent),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
