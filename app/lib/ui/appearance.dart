import 'package:flutter/material.dart';

enum Palette {
  coast('Побережье', 0xff244d89, 0xffe1edfc, 0xfff4f7fc, 0xffefad62),
  grove('Роща', 0xff165941, 0xffdfeee4, 0xfff5f7f1, 0xffdfae56),
  clay('Терракота', 0xff9a4026, 0xffffe8d8, 0xfffff8f2, 0xffd67866);

  const Palette(this.title, this._accent, this._tint, this._canvas, this._sun);
  final String title;
  final int _accent, _tint, _canvas, _sun;

  Color get accent => Color(_accent);
  Color get tint => Color(_tint);
  Color get canvas => Color(_canvas);
  Color get sun => Color(_sun);
}

class Appearance extends InheritedWidget {
  const Appearance({
    super.key,
    required this.palette,
    required this.select,
    required super.child,
  });

  final Palette palette;
  final ValueChanged<Palette> select;

  static Appearance of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Appearance>()!;

  @override
  bool updateShouldNotify(Appearance oldWidget) => palette != oldWidget.palette;
}

class PaletteSelector extends StatelessWidget {
  const PaletteSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final current = Appearance.of(context);
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        for (final option in Palette.values)
          ChoiceChip(
            showCheckmark: false,
            label: Text(option.title),
            labelStyle: TextStyle(
              color: option.accent,
              fontWeight: FontWeight.w600,
            ),
            avatar: CircleAvatar(
              backgroundColor: option.accent,
              child: current.palette == option
                  ? const Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: Colors.white,
                    )
                  : null,
            ),
            backgroundColor: Colors.white,
            selectedColor: option.tint,
            side: BorderSide(
              color: current.palette == option
                  ? option.accent
                  : const Color(0xffd9dce1),
            ),
            selected: current.palette == option,
            onSelected: (_) => current.select(option),
          ),
      ],
    );
  }
}
