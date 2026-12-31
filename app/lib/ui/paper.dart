import 'package:flutter/material.dart';

import '../domain/adaptation.dart' show Rating;
import '../domain/observation.dart';
import 'appearance.dart';

const ink = Color(0xff182738);

const muted = Color(0xff536173);
const rule = Color(0xffdfe3e9);

const heading = TextStyle(
  fontFamily: 'Onest',
  fontSize: 30,
  height: 1.16,
  fontWeight: FontWeight.w600,
  letterSpacing: -1.0,
  color: ink,
);
const section = TextStyle(
  fontFamily: 'Onest',
  fontSize: 20,
  height: 1.3,
  fontWeight: FontWeight.w600,
  letterSpacing: -.4,
  color: ink,
);
const body = TextStyle(
  fontFamily: 'Onest',
  fontSize: 16,
  height: 1.4,
  color: ink,
);
const detail = TextStyle(
  fontFamily: 'Onest',
  fontSize: 14,
  height: 1.45,
  color: muted,
);
const label = TextStyle(
  fontFamily: 'Onest',
  fontSize: 16,
  fontWeight: FontWeight.w600,
  height: 1.32,
  color: ink,
);

extension NotebookColors on BuildContext {
  Color get accent => Theme.of(this).colorScheme.primary;
  Color get tint => Theme.of(this).colorScheme.primaryContainer;
}

ThemeData paperTheme([Palette palette = Palette.coast]) {
  final accent = palette.accent;
  final tint = palette.tint;
  const paper = Colors.white;
  final scheme = ColorScheme.fromSeed(seedColor: accent).copyWith(
    primary: accent,
    onPrimary: Colors.white,
    primaryContainer: tint,
    onPrimaryContainer: accent,
    surface: paper,
    onSurface: ink,
    onSurfaceVariant: muted,
    outlineVariant: rule,
    outline: muted,
    surfaceTint: Colors.transparent,
  );
  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: 'Onest',
    scaffoldBackgroundColor: palette.canvas,
    focusColor: accent.withValues(alpha: .21),
    hoverColor: accent.withValues(alpha: .055),
    splashFactory: NoSplash.splashFactory,
    dividerTheme: const DividerThemeData(space: 1, thickness: 1, color: rule),
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    iconTheme: IconThemeData(color: accent, size: 22),
  );
  const target = Size(48, 48);
  const corners = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(14)),
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineMedium: heading,
      titleLarge: section,
      titleMedium: label,
      bodyLarge: body,
      bodyMedium: detail,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: target,
        textStyle: label.copyWith(fontSize: 15),
        foregroundColor: accent,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        shape: corners,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: target, foregroundColor: accent),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 56),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        shape: corners,
        textStyle: label.copyWith(fontSize: 17),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: target,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
        side: const BorderSide(color: Color(0xffa6b0bd)),
        shape: corners,
        textStyle: label.copyWith(fontSize: 15),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: paper,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
    ),
    dialogTheme: const DialogThemeData(
      constraints: BoxConstraints(maxWidth: 520),
      backgroundColor: paper,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: section,
      contentTextStyle: body,
    ),
  );
}

String points(num number) => number
    .toStringAsFixed(2)
    .replaceFirst(RegExp(r'\.?0{1,2}$'), '')
    .replaceFirst('.', ',');
String signed(int value) => value > 0 ? '+$value' : '$value';
String ratingText(Rating rating) => switch (rating) {
  Rating.helpful => 'Полезно',
  Rating.unhelpful => 'Не подошло',
};
String presenceLabel(Presence value) => switch (value) {
  Presence.seen => 'Замечено',
  Presence.absent => 'Отсутствует',
  Presence.unknown => 'Не видно',
};
String timeLabel(DateTime date) {
  final t = date.toLocal();
  String pad(int n) => n.toString().padLeft(2, '0');
  return '${pad(t.day)}.${pad(t.month)}.${t.year}  ·  ${pad(t.hour)}:${pad(t.minute)}';
}

bool wide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 900 &&
    MediaQuery.textScalerOf(context).scale(16) < 23;
bool shortPage(BuildContext context) => MediaQuery.sizeOf(context).height < 755;
double inset(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 370 ? 16 : 22;

class ActionButton extends StatelessWidget {
  const ActionButton(
    this.title,
    this.onPressed, {
    super.key,
    this.icon = Icons.arrow_forward_rounded,
  });
  final String title;
  final VoidCallback? onPressed;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      style: icon == null
          ? FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
            )
          : null,
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(child: Text(title, textAlign: TextAlign.center)),
          if (icon != null) ...[
            const SizedBox(width: 12),
            Icon(icon, size: 22),
          ],
        ],
      ),
    ),
  );
}

/// Only the content scrolls. The header and main action stay visible.
class NotebookPage extends StatelessWidget {
  const NotebookPage({
    super.key,
    required this.bar,
    required this.saving,
    required this.child,
    this.maxWidth = 640,
    this.bottomAction,
  });

  final Bar bar;
  final bool saving;
  final Widget child;
  final double maxWidth;
  final Widget? bottomAction;

  @override
  Widget build(BuildContext context) {
    final compact = shortPage(context);
    final padding = EdgeInsets.fromLTRB(
      inset(context),
      compact
          ? 12
          : wide(context)
          ? 42
          : 20,
      inset(context),
      compact ? 12 : 32,
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            bar,
            if (saving)
              const LinearProgressIndicator(semanticsLabel: 'Сохранение'),
            Expanded(
              child: SingleChildScrollView(
                padding: padding,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: child,
                  ),
                ),
              ),
            ),
            if (bottomAction != null) BottomAction(bottomAction!),
          ],
        ),
      ),
    );
  }
}

class Bar extends StatelessWidget {
  const Bar({super.key, this.title, this.onHistory, this.onSettings});
  final String? title;
  final VoidCallback? onHistory, onSettings;
  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final scaled = MediaQuery.textScalerOf(context).scale(16);
    final showNames = width >= 700 && scaled < 21;
    final small = width < 380 || scaled > 19;
    Widget action(String name, IconData icon, VoidCallback? onTap) => showNames
        ? TextButton.icon(
            onPressed: onTap,
            icon: Icon(icon, size: 21),
            label: Text(name),
          )
        : IconButton(tooltip: name, onPressed: onTap, icon: Icon(icon));
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: rule)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: inset(context) - 10,
          vertical: showNames ? 12 : 4,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Row(
              children: [
                if (title == null) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Transform.rotate(
                      angle: -.22,
                      child: Icon(
                        Icons.pets_rounded,
                        size: 29,
                        color: context.accent,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      small ? 'Наблюдения' : 'Переводчик животных',
                      style: section.copyWith(
                        fontSize: showNames ? 20 : 16,
                        letterSpacing: -.45,
                      ),
                    ),
                  ),
                  action('История', Icons.history_rounded, onHistory),
                  if (showNames) const SizedBox(width: 16),
                  action('Настройки', Icons.settings_outlined, onSettings),
                ] else ...[
                  const BackButton(),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title!,
                        style: section.copyWith(fontSize: 18),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BottomAction extends StatelessWidget {
  const BottomAction(this.child, {super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: rule)),
    ),
    padding: EdgeInsets.symmetric(horizontal: inset(context), vertical: 12),
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 590),
        child: child,
      ),
    ),
  );
}
