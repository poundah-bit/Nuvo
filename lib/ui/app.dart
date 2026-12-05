import 'package:material_ui/material_ui.dart';

import '../data/einstellungen.dart';
import '../data/repository.dart';
import 'archiv/archiv_seite.dart';
import 'bahnhoefe/bahnhoefe_seite.dart';
import 'sperrungen/sperrungen_seite.dart';
import 'widgets/repo_scope.dart';
import 'zuege/zuege_seite.dart';

class ZugInfoApp extends StatelessWidget {
  const ZugInfoApp({
    super.key,
    required this.repo,
    required this.einstellungen,
  });

  final ZugInfoRepository repo;
  final Einstellungen einstellungen;

  ThemeData _thema(Brightness helligkeit) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF00507A),
        brightness: helligkeit,
      ),
      // Große Ziele für Finger und Stift.
      visualDensity: VisualDensity.comfortable,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      inputDecorationTheme: const InputDecorationThemeData(
        border: OutlineInputBorder(),
        filled: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // RepoScope liegt über MaterialApp, damit auch Dialoge und neue Seiten
    // auf die Datenbank zugreifen können.
    return RepoScope(
      repo: repo,
      einstellungen: einstellungen,
      child: ListenableBuilder(
        listenable: einstellungen,
        builder: (context, _) => MaterialApp(
          title: 'Zug-Info',
          debugShowCheckedModeBanner: false,
          theme: _thema(Brightness.light),
          darkTheme: _thema(Brightness.dark),
          // Standard: Dunkelmodus, umschaltbar in den Einstellungen.
          themeMode: einstellungen.themeMode,
          locale: const Locale('de'),
          supportedLocales: const [Locale('de')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const Hauptrahmen(),
        ),
      ),
    );
  }
}

/// Navigation zwischen Zügen, Bahnhöfen und Sperrungen.
class Hauptrahmen extends StatefulWidget {
  const Hauptrahmen({super.key});

  @override
  State<Hauptrahmen> createState() => _HauptrahmenState();
}

class _HauptrahmenState extends State<Hauptrahmen> {
  int _index = 0;

  static const _ziele = [
    (Icons.train_outlined, Icons.train, 'Züge'),
    (Icons.location_city_outlined, Icons.location_city, 'Bahnhöfe'),
    (Icons.block_outlined, Icons.block, 'Sperrungen'),
    (Icons.inventory_2_outlined, Icons.inventory_2, 'Archiv'),
  ];

  @override
  Widget build(BuildContext context) {
    const seiten = [
      ZuegeSeite(),
      BahnhoefeSeite(),
      SperrungenSeite(),
      ArchivSeite(),
    ];
    final inhalt = IndexedStack(index: _index, children: seiten);
    final breite = MediaQuery.sizeOf(context).width;

    if (breite < 600) {
      return Scaffold(
        body: inhalt,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: [
            for (final (aus, an, label) in _ziele)
              NavigationDestination(
                icon: Icon(aus),
                selectedIcon: Icon(an),
                label: label,
              ),
          ],
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            labelType: NavigationRailLabelType.all,
            minWidth: 96,
            leading: const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Icon(Icons.directions_railway, size: 36),
            ),
            trailingAtBottom: true,
            trailing: const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: EinstellungenKnopf(),
            ),
            destinations: [
              for (final (aus, an, label) in _ziele)
                NavigationRailDestination(
                  icon: Icon(aus, size: 30),
                  selectedIcon: Icon(an, size: 30),
                  label: Text(label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: inhalt),
        ],
      ),
    );
  }
}

/// Öffnet die Geräteeinstellungen (Dunkelmodus, Texterkennung).
class EinstellungenKnopf extends StatelessWidget {
  const EinstellungenKnopf({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Einstellungen',
      iconSize: 30,
      icon: const Icon(Icons.settings),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => const _EinstellungenBlatt(),
      ),
    );
  }
}

class _EinstellungenBlatt extends StatelessWidget {
  const _EinstellungenBlatt();

  @override
  Widget build(BuildContext context) {
    final e = RepoScope.einstellungenVon(context);
    return ListenableBuilder(
      listenable: e,
      builder: (context, _) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: const Text('Dunkelmodus'),
                value: e.dunkelmodus,
                onChanged: e.setzeDunkelmodus,
              ),
              SwitchListTile(
                title: const Text('Handschrift in Text umwandeln'),
                subtitle: const Text(
                  'Notizen bleiben immer zusätzlich als Bild gespeichert',
                ),
                value: e.texterkennung,
                onChanged: e.setzeTexterkennung,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
