import 'package:flutter/material.dart';

import '../domain/analysis.dart';
import '../domain/catalog.dart';
import '../domain/observation.dart';
import '../ui/paper.dart';
import 'signal_guide.dart';
import 'signal_locks.dart';
import 'signal_search.dart';

Future<T?> _panel<T>(BuildContext context, Widget content) {
  if (wide(context)) {
    return showDialog<T>(
      context: context,
      builder: (_) => Dialog(
        constraints: const BoxConstraints(maxWidth: 560),
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    clipBehavior: Clip.antiAlias,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: content,
    ),
  );
}

class _PanelBody extends StatelessWidget {
  const _PanelBody({
    required this.title,
    required this.items,
    this.submit,
    this.navigation,
  });
  final Widget? navigation;
  final String title;
  final List<Widget> items;
  final VoidCallback? submit;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(22, 12, 10, 8),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: section),
                ),
              ),
              ?navigation,
              const CloseButton(),
            ],
          ),
        ),
        const Divider(),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: items,
            ),
          ),
        ),
        if (submit != null)
          BottomAction(
            ActionButton('Готово', submit, icon: Icons.check_rounded),
          ),
      ],
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option(this.title, this.onTap, {this.selected = false, this.note});
  final String title;
  final String? note;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: rule)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: selected
                        ? label.copyWith(color: context.accent)
                        : body,
                  ),
                  if (note != null) ...[
                    const SizedBox(height: 4),
                    Text(note!, style: detail),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.chevron_right_rounded,
              color: selected ? context.accent : muted,
            ),
          ],
        ),
      ),
    ),
  );
}

Future<Observation?> chooseContext(
  BuildContext context,
  Catalog catalog,
  Observation draft,
) => _panel<Observation>(
  context,
  _PanelBody(
    title: 'Ситуация',
    items: [
      for (final item in catalog.contexts.entries)
        _Option(
          item.value,
          () => Navigator.of(context).pop(draft.withContext(item.key)),
          selected: item.key == draft.context,
        ),
      _Option(
        'Не знаю',
        () => Navigator.of(context).pop(draft.withContext(null)),
        selected: draft.context == null,
      ),
    ],
  ),
);

Future<Observation?> chooseExample(BuildContext context, Catalog catalog) =>
    _panel<Observation>(
      context,
      _PanelBody(
        title: 'Примеры',
        items: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text(
              'Пример заменит текущие ответы. Их можно изменить до разбора.',
            ),
          ),
          for (final item in catalog.examples.entries)
            _Option(
              item.value.title,
              () => Navigator.of(context).pop(item.value.input),
              note:
                  catalog.contexts[item.value.input.context] ?? 'Без ситуации',
            ),
        ],
      ),
    );

typedef SignalSelection = ({Observation input, String group});

Future<SignalSelection?> searchSignals(
  BuildContext context,
  Catalog catalog,
  Observation draft,
) {
  var query = '';
  var value = draft;
  String? locked;
  return _panel<SignalSelection>(
    context,
    StatefulBuilder(
      builder: (context, update) {
        final matches = searchCatalog(catalog, query);
        final sample = switch (catalog.species) {
          Species.dog => '«гавкает» или «поджала хвост»',
          Species.cat => '«мурчит» или «хвост трубой»',
          Species.rabbit => '«топает» или «встал столбиком»',
        };
        Widget row(String id) {
          final signal = catalog.signals[id]!;
          final blockedBy = blockers(catalog, value, id);
          if (blockedBy.isEmpty) {
            return _Option(
              signal.label,
              () => Navigator.pop(context, (
                input: value.answer(id, Presence.seen),
                group: signal.group,
              )),
              selected: value.presence(id) == Presence.seen,
              note: signal.group,
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LockedSignal(
                id: id,
                title: signal.label,
                selected: value.presence(id),
                onExplain: () {
                  FocusScope.of(context).unfocus();
                  update(() => locked = id);
                },
              ),
              if (locked == id)
                for (final other in blockedBy)
                  ConflictCard(
                    id: other,
                    signal: catalog.signals[other]!,
                    requested: signal.label,
                    onClear: () => update(() {
                      value = value.answer(other, Presence.unknown);
                    }),
                  ),
            ],
          );
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 4, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        autofocus: true,
                        style: body,
                        onChanged: (value) => update(() {
                          query = value;
                          locked = null;
                        }),
                        decoration: const InputDecoration(
                          hintText: 'Найти признак',
                          prefixIcon: Icon(Icons.search_rounded),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const CloseButton(),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  key: ValueKey((query, locked)),
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        matches.isEmpty
                            ? 'Ничего не нашли. Попробуйте $sample.'
                            : 'Нажмите на признак, чтобы отметить его как замеченный.',
                        style: detail,
                      ),
                      if (locked != null) row(locked!),
                      for (final entry in matches)
                        if (entry.key != locked) row(entry.key),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

Future<Observation?> chooseGroup(
  BuildContext context,
  Catalog catalog,
  Observation draft,
  String group, {
  String? focus,
}) {
  final ids = catalog.signals.keys
      .where((id) => catalog.signals[id]!.group == group)
      .toList();
  // Bring the requested field to the top even if the sheet opens at 200%.
  if (focus != null && ids.remove(focus)) ids.insert(0, focus);
  var value = draft;
  String? requested;
  final anchors = {for (final id in ids) id: GlobalKey()};

  void reveal(String id) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final anchor = anchors[id]?.currentContext;
      if (anchor == null || !anchor.mounted) return;
      Scrollable.ensureVisible(
        anchor,
        alignment: .2,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  return _panel<Observation>(
    context,
    StatefulBuilder(
      builder: (context, update) {
        final active = requested;
        final highlighted = active == null
            ? <String>{}
            : blockers(catalog, value, active);

        // Stay in this panel when a conflict spans more than one group.
        // Changes to other groups are also discarded if the panel is closed.
        void select(String id, Presence answer) {
          update(() {
            value = value.answer(id, answer);
            requested = null;
            if (active == null || !highlighted.contains(id)) return;
            final remaining = blockers(catalog, value, active);
            if (remaining.isNotEmpty) requested = active;
            reveal(remaining.where(anchors.containsKey).firstOrNull ?? active);
          });
        }

        Widget reason(String id) => ConflictCard(
          id: id,
          signal: catalog.signals[id]!,
          requested: catalog.signals[active]!.label,
          onClear: () => select(id, Presence.unknown),
        );

        Widget row(String id) {
          final signal = catalog.signals[id]!;
          final blockedBy = blockers(catalog, value, id);
          if (blockedBy.isNotEmpty && value.presence(id) != Presence.seen) {
            return Column(
              key: anchors[id],
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LockedSignal(
                  id: id,
                  title: signal.label,
                  selected: value.presence(id),
                  onExplain: () {
                    update(() => requested = id);
                    reveal(
                      blockedBy.where(anchors.containsKey).firstOrNull ?? id,
                    );
                  },
                ),
                if (active == id)
                  for (final other in blockedBy)
                    if (!anchors.containsKey(other)) reason(other),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                key: anchors[id],
                padding: const EdgeInsets.only(top: 14, bottom: 10),
                child: highlighted.contains(id)
                    ? reason(id)
                    : Text(
                        focus == id ? signal.question : signal.label,
                        style: label.copyWith(
                          color: focus == id ? context.accent : ink,
                        ),
                      ),
              ),
              SignalGuide(id: id),
              _Decisions(
                id: id,
                description: signal.label,
                selected: value.presence(id),
                onSelect: (answer) => select(id, answer),
              ),
              const SizedBox(height: 16),
            ],
          );
        }

        return _PanelBody(
          title: group,
          navigation: ids.length < 4
              ? null
              : PopupMenuButton<String>(
                  tooltip: 'Перейти к признаку',
                  icon: const Icon(Icons.format_list_bulleted_rounded),
                  onSelected: reveal,
                  itemBuilder: (context) => [
                    for (final id in ids)
                      PopupMenuItem(
                        key: ValueKey('jump.$id'),
                        value: id,
                        child: Row(
                          children: [
                            Icon(
                              blockers(catalog, value, id).isNotEmpty
                                  ? Icons.lock_outline_rounded
                                  : switch (value.presence(id)) {
                                      Presence.seen =>
                                        Icons.check_circle_outline_rounded,
                                      Presence.absent =>
                                        Icons.remove_circle_outline_rounded,
                                      Presence.unknown => Icons.circle_outlined,
                                    },
                              size: 18,
                              color: value.presence(id) == Presence.unknown
                                  ? muted
                                  : context.accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                catalog.signals[id]!.label,
                                style: body,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
          submit: () => Navigator.pop(context, value),
          items: [
            for (final id in ids) ...[
              if (id != ids.first) const Divider(),
              row(id),
            ],
            const Text(
              '«Нет» означает, что признака точно не было. Если вы не уверены, оставьте «Не видно».',
              style: detail,
            ),
          ],
        );
      },
    ),
  );
}

class _Decisions extends StatelessWidget {
  const _Decisions({
    required this.id,
    required this.description,
    required this.selected,
    required this.onSelect,
  });
  final String id;
  final String description;
  final Presence selected;
  final ValueChanged<Presence> onSelect;
  @override
  Widget build(BuildContext context) {
    final stacked =
        MediaQuery.textScalerOf(context).scale(16) > 21 &&
        MediaQuery.sizeOf(context).width < 500;
    Widget answer(Presence choice) {
      final active = choice == selected;
      final title = switch (choice) {
        Presence.seen => 'Да',
        Presence.absent => 'Нет',
        Presence.unknown => 'Не видно',
      };
      return Semantics(
        selected: active,
        button: true,
        label: description,
        child: Material(
          color: active ? context.tint : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            key: ValueKey('$id.${choice.name}'),
            onTap: () => onSelect(choice),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (active) ...[
                    Icon(Icons.check_rounded, size: 17, color: context.accent),
                    const SizedBox(width: 3),
                  ],
                  Flexible(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: detail.copyWith(
                        fontSize: 15,
                        color: active ? context.accent : ink,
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
      decoration: BoxDecoration(
        border: Border.all(color: rule),
        borderRadius: BorderRadius.circular(12),
      ),
      child: stacked
          ? Column(children: [for (final p in Presence.values) answer(p)])
          : Row(
              children: [
                for (final p in Presence.values)
                  Expanded(
                    flex: p == Presence.unknown ? 8 : 5,
                    child: answer(p),
                  ),
              ],
            ),
    );
  }
}
