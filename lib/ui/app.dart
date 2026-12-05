import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import 'archiv/archiv_seite.dart';
import 'bahnhoefe/bahnhoefe_seite.dart';
import 'sperrungen/sperrungen_seite.dart';
import 'widgets/repo_scope.dart';
import 'zuege/zuege_seite.dart';

class ZugInfoApp extends StatelessWidget {
  const ZugInfoApp({super.key, required this.repo});

  final ZugInfoRepository repo;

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
      child: MaterialApp(
        title: 'Zug-Info',
        debugShowCheckedModeBanner: false,
        theme: _thema(Brightness.light),
        darkTheme: _thema(Brightness.dark),
        locale: const Locale('de'),
        supportedLocales: const [Locale('de')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const Hauptrahmen(),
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
