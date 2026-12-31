import 'package:flutter/material.dart';

import '../data/notebook.dart';
import '../domain/catalog.dart';
import '../domain/observation.dart';
import '../ui/animal.dart';
import '../ui/paper.dart';
import 'archive.dart';
import 'journal.dart';
import 'pickers.dart';
import 'result.dart';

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
        onRepeat: (value) => _calculate(screen, value, replace: true),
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
  }) async {
    if (journal.saving) return;
    final route = ModalRoute.of(screen)!;
    final initialDraft = draft;
    final episode = journal.compute(value);
    final saved = await journal.save(screen, journal.book.add(episode));
    // Saving may finish after a draft edit or during a route's exit animation.
    if (!saved || !mounted || !screen.mounted || !route.isCurrent) return;
    if (!identical(initialDraft, draft)) return;
    _open(episode, replace: replace);
  }

  void _archive(bool settings) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ArchivePage(
          journal: journal,
          settings: settings,
          onOpen: (e) => _open(e, archived: true),
          onRepeat: (screen, input) => _calculate(screen, input),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: journal,
    builder: (context, _) {
      final split = wide(context);
      final small = MediaQuery.sizeOf(context).width < 370;
      final height = MediaQuery.sizeOf(context).height;
      final compact = !split && shortPage(context);
      final groups = catalog.signals.values.map((s) => s.group).toSet();
      final selected = draft.signals.keys.where(
        (id) => draft.presence(id) != Presence.unknown,
      );
      final hasValues = selected.isNotEmpty || draft.context != null;
      final action = ActionButton(
        'Разобрать',
        journal.saving ? null : () => _calculate(context, draft),
      );
      final left = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SpeciesBar(journal.catalogs, draft.species, (s) {
            if (s != draft.species) _edit(draft.changeSpecies(s));
          }),
          SizedBox(
            height: split
                ? 42
                : compact
                ? 6
                : 12,
          ),
          Animal(
            draft.species,
            height: split
                ? 320
                : compact
                ? (height - 590).clamp(80, 140)
                : (height * .19).clamp(96, 186),
            highlight: highlight,
          ),
          if (split) ...[
            const SizedBox(height: 32),
            TextButton.icon(
              icon: const Icon(Icons.menu_book_rounded, size: 20),
              label: const Text('Выбрать пример'),
              onPressed: _examples,
            ),
          ],
        ],
      );
      final form = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Wrap(
              runAlignment: WrapAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Что заметили?',
                    style: heading.copyWith(fontSize: small ? 26 : 30),
                  ),
                ),
                if (!split)
                  TextButton.icon(
                    onPressed: _examples,
                    icon: const Icon(Icons.menu_book_outlined, size: 19),
                    label: const Text('Примеры'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                  ),
                if (split && hasValues)
                  TextButton.icon(
                    onPressed: _clear,
                    icon: const Icon(Icons.refresh_rounded, size: 20),
                    label: const Text('Очистить'),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: split
                ? 24
                : compact
                ? 6
                : 12,
          ),
          _Situation(value: catalog.contexts[draft.context], onTap: _pick),
          SizedBox(
            height: split
                ? 20
                : compact
                ? 4
                : 10,
          ),
          for (final group in groups)
            _GroupRow(
              group: group,
              selected: [
                for (final id in selected)
                  if (catalog.signals[id]!.group == group)
                    (catalog.signals[id]!.label, draft.presence(id)),
              ],
              onTap: () => _pick(group: group),
            ),
          if (split) ...[
            const SizedBox(height: 28),
            action,
          ] else if (hasValues)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _clear,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Очистить'),
              ),
            ),
        ],
      );
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Bar(
                onHistory: () => _archive(false),
                onSettings: () => _archive(true),
              ),
              if (journal.saving)
                const LinearProgressIndicator(semanticsLabel: 'Сохранение'),
              Expanded(
                child: PageBody(
                  maxWidth: split ? 1032 : 590,
                  child: split
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 46, child: left),
                            SizedBox(
                              width: (MediaQuery.sizeOf(context).width * .065)
                                  .clamp(48, 88),
                            ),
                            Expanded(flex: 54, child: form),
                          ],
                        )
                      : Column(
                          children: [
                            left,
                            SizedBox(height: compact ? 2 : 8),
                            form,
                          ],
                        ),
                ),
              ),
              if (!split) BottomAction(action),
            ],
          ),
        ),
      );
    },
  );

  void _clear() => _edit(Observation(species: draft.species));
  Future<void> _examples() async {
    final example = await chooseExample(context, catalog);
    if (mounted && example != null) _edit(example);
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
          color: active ? pine : Colors.transparent,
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
        color: const Color(0xffedeee7),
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
      color: const Color(0xfffdfdf9),
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Color(0xffb5c3b9)),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ситуация',
                      style: detail.copyWith(
                        fontWeight: FontWeight.w600,
                        color: pine,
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
              const Icon(Icons.expand_more_rounded, color: pine),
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
    final empty = selected.isEmpty;
    final text = empty
        ? 'Не видно'
        : selected
              .map(
                (item) =>
                    '${item.$2 == Presence.seen ? "Да" : "Нет"} · ${item.$1}',
              )
              .join('\n');
    final stacked =
        MediaQuery.textScalerOf(context).scale(16) > 19 ||
        (!empty && MediaQuery.sizeOf(context).width < 450);
    final title = Text(
      group,
      style: body.copyWith(fontWeight: FontWeight.w500),
    );
    final summary = Text(
      text,
      textAlign: stacked ? TextAlign.left : TextAlign.right,
      style: detail.copyWith(
        color: empty ? muted : pine,
        fontSize: empty ? 15 : 14,
      ),
    );
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: shortPage(context) ? 9 : 12),
          constraints: BoxConstraints(
            minHeight: wide(context)
                ? 62
                : shortPage(context)
                ? 48
                : 54,
          ),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: rule)),
          ),
          child: Row(
            children: [
              GroupIcon(group),
              const SizedBox(width: 12),
              if (stacked)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [title, summary],
                  ),
                )
              else ...[
                title,
                const SizedBox(width: 10),
                Expanded(child: summary),
              ],
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded, size: 21, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}
