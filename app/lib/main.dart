import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data/catalog_reader.dart';
import 'data/notebook.dart';
import 'domain/catalog.dart';
import 'domain/observation.dart';
import 'features/home.dart';
import 'features/journal.dart';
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
      openLink: (url) => launchUrl(url, mode: LaunchMode.externalApplication),
    ),
  );
}

class AnimalApp extends StatefulWidget {
  const AnimalApp({
    super.key,
    required this.load,
    required this.store,
    required this.openLink,
  });
  final Future<Map<Species, Catalog>> Function() load;
  final NotebookStore store;
  final Future<bool> Function(Uri) openLink;
  @override
  State<AnimalApp> createState() => _AnimalAppState();
}

class _AnimalAppState extends State<AnimalApp> {
  Journal? journal;
  String? problem;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (problem != null) setState(() => problem = null);
    var message = 'Не удалось прочитать каталог наблюдений.';
    try {
      final catalogs = await widget.load();
      message = 'Не удалось прочитать историю и отзывы. Сохранённые данные не изменены.';
      final book = await widget.store.read();
      if (mounted) {
        setState(
          () =>
              journal = Journal(catalogs, widget.store, book, widget.openLink),
        );
      }
    } catch (_) {
      if (mounted) setState(() => problem = message);
    }
  }

  @override
  void dispose() {
    journal?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Переводчик животных',
    debugShowCheckedModeBanner: false,
    theme: paperTheme(),
    locale: const Locale('ru'),
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('ru')],
    home: journal == null
        ? Scaffold(
            body: SafeArea(
              child: Center(
                child: problem == null
                    ? const CircularProgressIndicator(
                        semanticsLabel: 'Загрузка наблюдений',
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              problem!,
                              style: section,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 18),
                            FilledButton(
                              onPressed: _load,
                              child: const Text('Повторить'),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          )
        : NotebookHome(journal: journal!),
  );
}
