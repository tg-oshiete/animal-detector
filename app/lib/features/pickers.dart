import 'package:flutter/material.dart';

import '../domain/catalog.dart';
import '../domain/observation.dart';
import '../ui/paper.dart';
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
  const _PanelBody({required this.title, required this.items, this.submit});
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

Future<String?> searchSignals(BuildContext context, Catalog catalog) {
  var query = '';
  return _panel<String>(
    context,
    StatefulBuilder(
      builder: (context, update) {
        final matches = searchCatalog(catalog, query);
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
                        onChanged: (value) => update(() => query = value),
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
                  key: ValueKey(query),
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        matches.isEmpty
                            ? 'Ничего не нашли. Попробуйте часть слова, например «уш» или «хвост».'
                            : 'Нажмите на признак, чтобы отметить его как замеченный.',
                        style: detail,
                      ),
                      for (final entry in matches)
                        _Option(
                          entry.value.label,
                          () => Navigator.pop(context, entry.key),
                          note: entry.value.group,
                        ),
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
  return _panel<Observation>(
    context,
    StatefulBuilder(
      builder: (context, update) {
        return _PanelBody(
          title: group,
          submit: () => Navigator.pop(context, value),
          items: [
            for (final id in ids) ...[
              if (id != ids.first) const Divider(),
              Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 10),
                child: Text(
                  focus == id
                      ? catalog.signals[id]!.question
                      : catalog.signals[id]!.label,
                  style: label.copyWith(
                    color: focus == id ? context.accent : ink,
                  ),
                ),
              ),
              _Decisions(
                id: id,
                description: catalog.signals[id]!.label,
                selected: value.presence(id),
                onSelect: (answer) {
                  update(() => value = value.answer(id, answer));
                },
              ),
              const SizedBox(height: 16),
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
