import 'package:flutter/material.dart';

import '../domain/analysis.dart';
import '../domain/catalog.dart';
import '../domain/observation.dart';
import '../ui/dog_picture.dart';
import '../ui/paper.dart';

/// Only cues visibly depicted in a pose. Context and events before or after
/// the pose must come from the observer.
const _poses = [
  (
    pose: DogPose.bow,
    title: 'Поклон',
    caption: 'Грудь у земли, задняя часть тела поднята. Собака может звать в игру или потягиваться.',
    signals: ['dog.bow'],
  ),
  (
    pose: DogPose.relaxed,
    title: 'Спокойная стойка',
    caption: 'Тело расслаблено, взгляд мягкий. Возможно, собака отдыхает.',
    signals: ['dog.loose', 'dog.soft_eyes'],
  ),
  (
    pose: DogPose.stiff,
    title: 'Застыла',
    caption: 'Тело напряжено. Собака могла насторожиться. Уточните, куда она смотрит.',
    signals: ['dog.stiff'],
  ),
  (
    pose: DogPose.retreat,
    title: 'Отклоняется назад',
    caption: 'Вес смещён назад, уши прижаты, хвост поджат. Возможна тревога.',
    signals: ['dog.leans_back', 'dog.ears_back', 'dog.tucked'],
  ),
  (
    pose: DogPose.belly,
    title: 'На спине',
    caption: 'Живот открыт. Возможны отдых и тревога. Уточните, расслаблено ли тело.',
    signals: ['dog.belly_up'],
  ),
  (
    pose: DogPose.sniff,
    title: 'Нос у земли',
    caption:
        'Обнюхивает землю или траву. Так собака изучает запахи на прогулке.',
    signals: ['dog.sniff'],
  ),
];

Future<Observation?> chooseDogPose(
  BuildContext context,
  Catalog catalog,
  Observation draft,
) {
  assert(catalog.species == Species.dog && draft.species == Species.dog);
  final gallery = _Gallery(catalog, draft);
  if (wide(context)) {
    return showDialog<Observation>(
      context: context,
      builder: (_) => Dialog(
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

class _Gallery extends StatelessWidget {
  const _Gallery(this.catalog, this.draft);
  final Catalog catalog;
  final Observation draft;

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
  Widget build(BuildContext context) => SafeArea(
    top: false,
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
                  child: const Text('Позы собак', style: section),
                ),
              ),
              const CloseButton(),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 0, 4, 14),
                  child: Text(
                    'Выберите похожую позу. Признаки можно изменить в форме.',
                    style: detail,
                  ),
                ),
                LayoutBuilder(builder: _cards),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _cards(BuildContext context, BoxConstraints constraints) {
    final width =
        constraints.maxWidth * 16 / MediaQuery.textScalerOf(context).scale(16);
    final columns = switch (width) {
      >= 720 => 3,
      >= 460 => 2,
      _ => 1,
    };
    return Column(
      children: [
        for (int i = 0; i < _poses.length; i += columns) ...[
          if (i > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (offset, item)
                    in _poses.skip(i).take(columns).indexed) ...[
                  if (offset > 0) const SizedBox(width: 12),
                  Expanded(
                    child: _PoseCard(
                      key: ValueKey('pose.${item.pose.name}'),
                      pose: item.pose,
                      title: item.title,
                      caption: item.caption,
                      horizontal: columns == 1 && width >= 268,
                      onTap: () => _select(context, item.signals),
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
  const _PoseCard({
    super.key,
    required this.pose,
    required this.title,
    required this.caption,
    required this.horizontal,
    required this.onTap,
  });
  final DogPose pose;
  final String title;
  final String caption;
  final bool horizontal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final art = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: horizontal ? 155 : 205),
        child: AspectRatio(aspectRatio: 1.65, child: DogPicture(pose: pose)),
      ),
    );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(title, style: label.copyWith(color: context.accent)),
            ),
            Icon(Icons.chevron_right_rounded, color: context.accent, size: 19),
          ],
        ),
        const SizedBox(height: 4),
        Text(caption, style: detail),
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
          onTap: onTap,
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
