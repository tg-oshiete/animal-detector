import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data/appearance_store.dart';
import 'data/catalog_reader.dart';
import 'data/local_notebook_store.dart';
import 'domain/catalog.dart';
import 'domain/notebook.dart';
import 'domain/observation.dart';
import 'features/home.dart';
import 'features/journal.dart';
import 'ui/appearance.dart';
import 'ui/paper.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Onest',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  runApp(
    AnimalApp(
      load: () => loadCatalogs(rootBundle.loadString),
      store: LocalNotebookStore(),
      appearanceStore: AppearanceStore(),
      openLink: (url) => launchUrl(url, mode: LaunchMode.externalApplication),
    ),
  );
}

class AnimalApp extends StatefulWidget {
  const AnimalApp({
    super.key,
    required this.load,
    required this.store,
    this.appearanceStore,
    required this.openLink,
  });

  final Future<Map<Species, Catalog>> Function() load;
  final NotebookStore store;
  final AppearanceStore? appearanceStore;
  final Future<bool> Function(Uri) openLink;

  @override
  State<AnimalApp> createState() => _AnimalAppState();
}

class _AnimalAppState extends State<AnimalApp> {
  Palette _palette = Palette.coast;
  Journal? _journal;

  Future<void> _select(Palette next) async {
    if (_palette == next) return;
    setState(() => _palette = next);
    try {
      await widget.appearanceStore?.write(next.name);
    } on Exception {
      // A blocked preferences store should not prevent a session-only theme.
    }
  }

  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final preferences = widget.appearanceStore;
    if (preferences != null) {
      try {
        final selected = await preferences.read();
        if (!mounted) return;
        _palette =
            Palette.values.where((p) => p.name == selected).firstOrNull ??
            Palette.coast;
      } catch (_) {
        // Preferences are optional. The notebook has its own recovery UI.
      }
    }
    late final Map<Species, Catalog> catalogs;
    try {
      catalogs = await widget.load();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Не удалось прочитать каталог наблюдений.');
      }
      return;
    }
    if (!mounted) return;

    late final Notebook book;
    try {
      book = await widget.store.read();
    } catch (_) {
      if (mounted) {
        setState(() {
          _error =
              'Не удалось прочитать историю и отзывы. '
              'Сохранённые данные не изменены.';
        });
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _journal = Journal(catalogs, widget.store, book, widget.openLink);
    });
  }

  void _retry() {
    if (_error == null) return;
    setState(() => _error = null);
    _load();
  }

  @override
  void dispose() {
    _journal?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Переводчик животных',
    debugShowCheckedModeBanner: false,
    theme: paperTheme(_palette),
    builder: (context, child) =>
        Appearance(palette: _palette, select: _select, child: child!),
    locale: const Locale('ru'),
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('ru')],
    home: switch (_journal) {
      final journal? => NotebookHome(journal: journal),
      null => Scaffold(
        body: SafeArea(child: Center(child: _loadingStatus())),
      ),
    },
  );

  Widget _loadingStatus() {
    final error = _error;
    if (error == null) {
      return const CircularProgressIndicator(
        semanticsLabel: 'Загрузка наблюдений',
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(error, style: section, textAlign: TextAlign.center),
          const SizedBox(height: 18),
          FilledButton(onPressed: _retry, child: const Text('Повторить')),
        ],
      ),
    );
  }
}
