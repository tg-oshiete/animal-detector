import 'package:flutter/material.dart';

import '../domain/analysis.dart';
import '../domain/catalog.dart';
import '../domain/observation.dart';
import '../ui/cat_picture.dart';
import '../ui/dog_picture.dart';
import '../ui/illustration.dart';
import '../ui/paper.dart';
import '../ui/rabbit_picture.dart';
import 'example_picture.dart';
import 'pose_presets.dart';
import 'signal_search.dart';

Future<Observation?> chooseObservation(
  BuildContext context,
  Catalog catalog,
  Observation draft,
) {
  assert(catalog.species == draft.species);
  final gallery = switch (catalog.species) {
    Species.dog => _Gallery(catalog, draft, dogPoses, drawDog),
    Species.cat => _Gallery(catalog, draft, catPoses, drawCat),
    Species.rabbit => _Gallery(catalog, draft, rabbitPoses, drawRabbit),
  };
  if (wide(context)) {
    return showDialog<Observation>(
      context: context,
      builder: (_) => Dialog(
        clipBehavior: Clip.antiAlias,
        constraints: const BoxConstraints(maxWidth: 920),
        child: gallery,
      ),
    );
  }
  return showModalBottomSheet<Observation>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (_) => gallery,
  );
}

class _Gallery<T extends Enum> extends StatelessWidget {
  const _Gallery(this.catalog, this.draft, this.poses, this.draw);
  final Catalog catalog;
  final Observation draft;
  final List<PosePreset<T>> poses;
  final void Function(Sketch, T) draw;

  Future<void> _example(BuildContext context, Observation input) async {
    if (draft.context != null || draft.signals.isNotEmpty) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          scrollable: true,
          title: const Text('Загрузить пример?'),
          content: const Text(
            'Ситуация и отметки в форме заменятся. Сохранённые разборы останутся в истории.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Заменить'),
            ),
          ],
        ),
      );
      if (confirm != true || !context.mounted) return;
    }
    Navigator.pop(context, input);
  }

  Future<void> _select(BuildContext context, List<String> signals) async {
    // A previous "Нет" is just as explicit as an incompatible "Да".
    final clear = {for (final id in signals) ...blockers(catalog, draft, id)};
    final changes = {
      for (final id in clear) id: Presence.unknown,
      for (final id in signals)
        if (draft.presence(id) != Presence.seen) id: Presence.seen,
    };
    if (changes.keys.any((id) => draft.presence(id) != Presence.unknown)) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          scrollable: true,
          title: const Text('Изменить ответы?'),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Часть ответов противоречит позе. Изменятся только эти признаки.',
              ),
              for (final change in changes.entries) ...[
                const SizedBox(height: 12),
                Text(catalog.signals[change.key]!.label, style: label),
                Text(
                  '${presenceLabel(draft.presence(change.key))} → ${presenceLabel(change.value)}',
                  style: detail,
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Заменить'),
            ),
          ],
        ),
      );
      if (confirm != true || !context.mounted) return;
    }
    var next = draft;
    for (final change in changes.entries) {
      next = draft.signals.containsKey(change.key)
          ? next.answer(change.key, change.value)
          : next.withSignal(
              change.key,
              SignalValue(change.value, origin: Origin.pose),
            );
    }
    Navigator.pop(context, next);
  }

  @override
  Widget build(BuildContext context) {
    // Show distinct situations on the first screen. Similar examples stay
    // together below, where the observer can compare them.
    final featured = switch (catalog.species) {
      Species.dog => const [
        'dog.toy_offer',
        'dog.bark_at_door',
        'dog.belly',
        'dog.happy_return',
      ],
      Species.cat => const [
        'cat.sofa',
        'cat.sparrow',
        'cat.dinner',
        'cat.guest',
      ],
      Species.rabbit => const [
        'rabbit.running_jump',
        'rabbit.soft_teeth',
        'rabbit.stamp_sound',
        'rabbit.grooming',
      ],
    };
    final examples = [
      for (final id in featured)
        if (catalog.examples[id] case final example?) MapEntry(id, example),
      ...catalog.examples.entries.where((e) => !featured.contains(e.key)),
    ];
    final items = <_CardItem>[];
    void addExample(MapEntry<String, Example> entry) {
      final input = entry.value.input;
      items.add((
        id: entry.key,
        title: entry.value.title,
        caption: catalog.contexts[input.context] ?? 'Без ситуации',
        signals: input.signals.keys.where(
          (id) => input.presence(id) == Presence.seen,
        ),
        picture: ExamplePicture(id: entry.key),
        isExample: true,
        select: () => _example(context, input),
      ));
    }

    // Mix short presets and full observations so both are visible right away.
    final rest = examples.iterator;
    for (final item in poses) {
      items.add((
        id: 'pose.${item.pose.name}',
        title: item.title,
        caption: item.caption,
        signals: item.signals,
        picture: Illustration(item.pose, draw),
        isExample: false,
        select: () => _select(context, item.signals),
      ));
      if (rest.moveNext()) addExample(rest.current);
      if (rest.moveNext()) addExample(rest.current);
    }
    while (rest.moveNext()) {
      addExample(rest.current);
    }
    return _Collection(catalog, items);
  }
}

typedef _CardItem = ({
  String id,
  String title,
  String caption,
  Iterable<String> signals,
  Widget picture,
  bool isExample,
  VoidCallback select,
});

class _Collection extends StatefulWidget {
  const _Collection(this.catalog, this.items);
  final Catalog catalog;
  final List<_CardItem> items;

  @override
  State<_Collection> createState() => _CollectionState();
}

class _CollectionState extends State<_Collection> {
  final _query = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    _query.dispose();
    super.dispose();
  }

  void _update() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {});
  }

  List<_CardItem> get _results {
    String clean(String value) =>
        value.toLowerCase().replaceAll('ё', 'е').trim();
    final term = clean(_query.text);
    if (term.isEmpty) return widget.items;
    final matches = searchCatalog(
      widget.catalog,
      term,
    ).map((e) => e.key).toSet();
    return widget.items
        .where(
          (item) =>
              clean(item.title).contains(term) ||
              clean(item.caption).contains(term) ||
              item.signals.any(matches.contains),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: wide(context) ? 0 : MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 10, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(widget.catalog.label, style: section),
                    ),
                  ),
                  const CloseButton(),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                controller: _scroll,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(4, 0, 4, 12),
                      child: Text(
                        'Поза добавит признаки к вашим ответам. Пример заполнит всю форму.',
                        style: detail,
                      ),
                    ),
                    TextField(
                      controller: _query,
                      onChanged: (_) => _update(),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Поиск по позе или ситуации',
                        hintStyle: detail,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _query.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Очистить поиск',
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _query.clear();
                                  _update();
                                },
                              ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (results.isEmpty)
                      const Text(
                        'Ничего не нашли. Попробуйте другое слово или его часть.',
                        style: body,
                      )
                    else
                      LayoutBuilder(
                        builder: (context, constraints) =>
                            _cards(context, constraints, results),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cards(
    BuildContext context,
    BoxConstraints constraints,
    List<_CardItem> items,
  ) {
    final width =
        constraints.maxWidth * 16 / MediaQuery.textScalerOf(context).scale(16);
    final columns = switch (width) {
      >= 720 => 3,
      >= 460 => 2,
      _ => 1,
    };
    return Column(
      children: [
        for (int i = 0; i < items.length; i += columns) ...[
          if (i > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int j = 0; j < columns; j++) ...[
                  if (j > 0) const SizedBox(width: 12),
                  Expanded(
                    child: i + j >= items.length
                        ? const SizedBox.shrink()
                        : _PoseCard(
                            key: ValueKey(items[i + j].id),
                            item: items[i + j],
                            horizontal: columns == 1 && width >= 268,
                          ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PoseCard extends StatelessWidget {
  const _PoseCard({super.key, required this.item, required this.horizontal});
  final _CardItem item;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final art = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: horizontal ? 155 : 205),
        child: AspectRatio(aspectRatio: 1.65, child: item.picture),
      ),
    );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.isExample ? 'Пример' : 'Поза',
          style: detail.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: const Color(0xff17685d),
          ),
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            Expanded(
              child: Text(
                item.title,
                style: label.copyWith(color: context.accent),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.accent, size: 19),
          ],
        ),
        const SizedBox(height: 4),
        Text(item.caption, style: detail),
      ],
    );
    return Semantics(
      button: true,
      child: Material(
        color: Color.lerp(Colors.white, context.tint, .37),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: context.tint),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: item.select,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: horizontal
                ? Row(
                    children: [
                      Expanded(flex: 4, child: art),
                      const SizedBox(width: 10),
                      Expanded(flex: 7, child: text),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(height: 124, child: art),
                      const SizedBox(height: 10),
                      text,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
