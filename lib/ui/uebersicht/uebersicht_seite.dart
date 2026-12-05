import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repository.dart';
import '../../models/models.dart';
import '../bahnhoefe/bahnhof_formular.dart';
import '../gleisbild/gleisbild_editor.dart';
import '../widgets/bausteine.dart';
import '../widgets/repo_scope.dart';
import 'einheit_panel.dart';
import 'gleisbild.dart';
import 'uebersicht_daten.dart';
import 'ziffernblock.dart';

/// Startbildschirm: alle Bahnhöfe mit Einträgen als Gleisbilder
/// nebeneinander, rechts ein einschiebbarer Detailbereich.
class UebersichtSeite extends StatefulWidget {
  const UebersichtSeite({super.key});

  @override
  State<UebersichtSeite> createState() => _UebersichtSeiteState();
}

class _UebersichtSeiteState extends State<UebersichtSeite> {
  /// Ausgewählter Bahnhof (Reiter); null = Gesamtübersicht.
  int? _auswahl;

  /// Geöffneter Eintrag im Detailbereich.
  int? _einheitId;

  /// Ziffernblock offen, optional für ein bestimmtes Gleis.
  bool _ziffernblock = false;
  Gleis? _zielGleis;
  BahnhofBild? _zielBild;
  int _ziffernSchluessel = 0;

  bool get _panelOffen => _einheitId != null || _ziffernblock;

  void _schliessePanel() => setState(() {
    _einheitId = null;
    _ziffernblock = false;
    _zielGleis = null;
    _zielBild = null;
  });

  void _oeffneZiffernblock({Gleis? gleis, BahnhofBild? bild}) => setState(() {
    _einheitId = null;
    _ziffernblock = true;
    _zielGleis = gleis;
    _zielBild = bild;
    _ziffernSchluessel++;
  });

  void _oeffneEinheit(int id) => setState(() {
    _ziffernblock = false;
    _zielGleis = null;
    _zielBild = null;
    _einheitId = id;
  });

  @override
  Widget build(BuildContext context) {
    return RepoDaten<List<BahnhofBild>>(
      laden: ladeUebersicht,
      builder: (context, bilder) => _aufbau(context, bilder),
    );
  }

  Widget _aufbau(BuildContext context, List<BahnhofBild> bilder) {
    final kuerzel = {for (final b in bilder) b.bahnhof.id!: b.bahnhof.kurzname};
    BahnhofBild? gewaehlt;
    for (final b in bilder) {
      if (b.bahnhof.id == _auswahl) gewaehlt = b;
    }
    final mitEintraegen = [
      for (final b in bilder)
        if (b.hatEintraege) b,
    ];
    final ohne = [
      for (final b in bilder)
        if (!b.hatEintraege) b,
    ];
    final anzeigen = gewaehlt != null ? [gewaehlt] : mitEintraegen;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _kopfzeile(context, bilder),
            const Divider(height: 1),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: bilder.isEmpty
                        ? _leer(context)
                        : _bilder(
                            context,
                            anzeigen,
                            gewaehlt == null ? ohne : const [],
                            kuerzel,
                          ),
                  ),
                  if (_panelOffen) ...[
                    const VerticalDivider(width: 1),
                    SizedBox(width: 260, child: _panel(context)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: _panelOffen || bilder.isEmpty
          ? null
          : FloatingActionButton.small(
              tooltip: 'Eintrag per Ziffernblock',
              onPressed: () => _oeffneZiffernblock(),
              child: const Icon(Icons.dialpad),
            ),
    );
  }

  // ---------------------------------------------------------------------------
  // Kopfzeile: Bahnhofsreiter und Suche
  // ---------------------------------------------------------------------------

  Widget _kopfzeile(BuildContext context, List<BahnhofBild> bilder) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _reiter(context, 'Alle', null, leer: false),
                  for (final b in bilder)
                    _reiter(
                      context,
                      b.bahnhof.kurzname,
                      b.bahnhof.id,
                      leer: !b.hatEintraege,
                    ),
                  if (bilder.length < Grenzen.bahnhoefeMax)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () => _bahnhofHinzufuegen(bilder),
                      icon: const Icon(Icons.add),
                      label: const Text('Bahnhof'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 180,
            height: 40,
            child: TextField(
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(5),
              ],
              decoration: const InputDecoration(
                hintText: 'Nummer suchen',
                prefixIcon: Icon(Icons.search),
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 8),
              ),
              onSubmitted: _suche,
            ),
          ),
        ],
      ),
    );
  }

  Widget _reiter(
    BuildContext context,
    String text,
    int? id, {
    required bool leer,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(
          text,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: leer ? theme.colorScheme.onSurfaceVariant : null,
          ),
        ),
        tooltip: leer ? 'Keine Einträge' : null,
        visualDensity: VisualDensity.compact,
        selected: _auswahl == id,
        onSelected: (_) => setState(() => _auswahl = id),
      ),
    );
  }

  Future<void> _bahnhofHinzufuegen(List<BahnhofBild> bilder) async {
    final repo = RepoScope.of(context);
    final vorhanden = {for (final b in bilder) b.bahnhof.kuerzel};
    final wahl = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final v in BahnhofVorlage.alle)
              if (!vorhanden.contains(v.kuerzel))
                ListTile(
                  leading: const Icon(Icons.grid_view),
                  title: Text('Vorlage ${v.kuerzel} anlegen'),
                  subtitle: Text('${v.gleise.length} Gleise mit Gleisbild'),
                  onTap: () => Navigator.pop(ctx, v),
                ),
            ListTile(
              leading: const Icon(Icons.add_location_alt_outlined),
              title: const Text('Neuer Bahnhof'),
              subtitle: const Text('Danach Gleisbild im Raster anlegen'),
              onTap: () => Navigator.pop(ctx, 'neu'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || wahl == null) return;
    if (wahl is BahnhofVorlage) {
      await mitFehlerMeldung(context, () => repo.legeVorlageAn(wahl));
      return;
    }
    final id = await oeffneFormular<int>(context, const BahnhofFormular());
    if (!mounted || id == null) return;
    await oeffneFormular<void>(context, GleisbildEditor(bahnhofId: id));
  }

  // ---------------------------------------------------------------------------
  // Gleisbilder
  // ---------------------------------------------------------------------------

  Widget _leer(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.directions_railway, size: 64),
          const SizedBox(height: 12),
          Text('Noch keine Bahnhöfe', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              for (final v in BahnhofVorlage.alle)
                FilledButton.tonal(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                  onPressed: () => mitFehlerMeldung(
                    context,
                    () => RepoScope.of(context).legeVorlageAn(v),
                  ),
                  child: Text('Vorlage ${v.kuerzel} anlegen'),
                ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                onPressed: () => _bahnhofHinzufuegen(const []),
                child: const Text('Bahnhof anlegen'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bilder(
    BuildContext context,
    List<BahnhofBild> anzeigen,
    List<BahnhofBild> ohne,
    Map<int, String> kuerzel,
  ) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (anzeigen.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Noch keine Einträge. Einen Bahnhof unten antippen und dann ein '
                'Gleis, oder unten rechts den Ziffernblock wählen.',
                style: theme.textTheme.titleMedium,
              ),
            )
          else
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) {
                  var zeilen = 1;
                  var banner = false;
                  for (final b in anzeigen) {
                    if (b.zeilen > zeilen) zeilen = b.zeilen;
                    if (b.bahnhof.besonderheiten.trim().isNotEmpty) {
                      banner = true;
                    }
                  }
                  final skala = passendeSkala(
                    zeilen: zeilen,
                    anzahl: anzeigen.length,
                    breite: c.maxWidth,
                    // Platz für Besonderheiten-Banner und Ohne-Lage-Zeile.
                    hoehe: c.maxHeight - (banner ? 44 : 0) - 20,
                  );
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < anzeigen.length; i++)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: i == anzeigen.length - 1 ? 0 : 8,
                            ),
                            // Notfalls scrollbar, falls doch etwas fehlt.
                            child: SingleChildScrollView(
                              child: _karte(anzeigen[i], kuerzel, skala),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          if (ohne.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Ohne Einträge:',
                    style: theme.textTheme.bodyMedium,
                  ),
                  for (final b in ohne)
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(b.bahnhof.kurzname),
                      onPressed: () =>
                          setState(() => _auswahl = b.bahnhof.id),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _karte(BahnhofBild b, Map<int, String> kuerzel, double skala) {
    return GleisbildKarte(
      skala: skala,
      bild: b,
      kuerzel: kuerzel,
      ausgewaehlteEinheit: _einheitId,
      onGleisTipp: (g) => _oeffneZiffernblock(gleis: g, bild: b),
      onEinheitTipp: (z) => _oeffneEinheit(z.id!),
      onAblegen: (id, g) => _ablegen(id, g, b.bahnhof),
      onBearbeiten: () => oeffneFormular<void>(
        context,
        GleisbildEditor(bahnhofId: b.bahnhof.id!),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Aktionen
  // ---------------------------------------------------------------------------

  Future<void> _ablegen(int zugId, Gleis gleis, Bahnhof bahnhof) async {
    final repo = RepoScope.of(context);
    final v = await mitFehlerMeldung(
      context,
      () => repo.verschiebe(zugId, gleis.id),
    );
    if (v == null) return;
    final nachher = await repo.zug(zugId);
    if (!mounted) return;
    final teile = <String>[
      '${nachher?.kurz ?? 'Eintrag'} nach ${bahnhof.kurzname} ${gleis.nummer}',
      if (nachher != null && nachher.nummer != v.vorher.nummer)
        'war ${v.vorher.kurz}',
    ];
    final sp = v.sperrung;
    if (sp != null) {
      teile.add('Achtung: Gleis ${gleis.nummer} ist gesperrt (${sp.art.code})');
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(teile.join(' · '), style: const TextStyle(fontSize: 16)),
          backgroundColor: sp != null ? Colors.amber.shade900 : null,
          duration: const Duration(seconds: 10),
          action: SnackBarAction(
            label: 'Rückgängig',
            onPressed: () => repo.macheRueckgaengig(v.vorher),
          ),
        ),
      );
  }

  /// Sucht einen Eintrag mit genau dieser Art und Nummer.
  Future<Zug?> _finde(ZugInfoRepository repo, Einheitsart? art, int n) async {
    for (final z in await repo.zuege(suche: '$n')) {
      if (z.nummer == n && (art == null || z.art == art)) return z;
    }
    return null;
  }

  Future<void> _suche(String text) async {
    final n = int.tryParse(text.trim());
    if (n == null) return;
    final repo = RepoScope.of(context);
    final z = await _finde(repo, null, n);
    if (!mounted) return;
    if (z == null) {
      zeigeMeldung(context, 'Nummer $n nicht gefunden');
      return;
    }
    _oeffneEinheit(z.id!);
  }

  Future<void> _ziffernOk(Einheitsart art, String wert) async {
    final repo = RepoScope.of(context);
    final nummer = int.tryParse(wert);
    final gleis = _zielGleis;
    final id = await mitFehlerMeldung<int>(context, () async {
      final vorhanden = nummer == null ? null : await _finde(repo, art, nummer);
      final zugId =
          vorhanden?.id ??
          await repo.speichereZug(Zug(art: art, nummer: nummer));
      if (gleis != null) await repo.verschiebe(zugId, gleis.id);
      return zugId;
    });
    if (!mounted || id == null) return;
    _oeffneEinheit(id);
  }

  Future<void> _sperre(SperrungsArt art) async {
    final repo = RepoScope.of(context);
    final g = _zielGleis;
    if (g == null) return;
    await mitFehlerMeldung(
      context,
      () => repo.speichereSperrung(
        Sperrung(
          ort: SperrungsOrt.bahnhofsgleis,
          art: art,
          bahnhofId: g.bahnhofId,
          gleisId: g.id,
        ),
      ),
    );
    if (mounted) _schliessePanel();
  }

  Future<void> _hebeAuf(Sperrung s) async {
    final repo = RepoScope.of(context);
    await mitFehlerMeldung(
      context,
      () => repo.speichereSperrung(s.copyWith(aktiv: false)),
    );
    if (!mounted) return;
    _schliessePanel();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Sperrung ${s.art.code} aufgehoben'),
          duration: const Duration(seconds: 10),
          action: SnackBarAction(
            label: 'Rückgängig',
            onPressed: () => repo.speichereSperrung(s.copyWith(aktiv: true)),
          ),
        ),
      );
  }

  // ---------------------------------------------------------------------------
  // Detailbereich
  // ---------------------------------------------------------------------------

  Widget _panel(BuildContext context) {
    final id = _einheitId;
    if (id != null) {
      return EinheitPanel(
        key: ValueKey(id),
        zugId: id,
        onSchliessen: _schliessePanel,
      );
    }
    final g = _zielGleis;
    final bild = _zielBild;
    final sperrung = g == null ? null : bild?.sperrungen[g.id];
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Ziffernblock(
          key: ValueKey(_ziffernSchluessel),
          titel: g == null
              ? 'Nummer eingeben'
              : '${bild?.bahnhof.kurzname ?? ''} Gleis ${g.nummer}',
          onAbbrechen: _schliessePanel,
          onOk: _ziffernOk,
        ),
        if (g != null) ...[
          const SizedBox(height: 12),
          if (sperrung != null)
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
              icon: const Icon(Icons.lock_open),
              label: Text('Sperrung ${sperrung.art.code} aufheben'),
              onPressed: () => _hebeAuf(sperrung),
            )
          else ...[
            Text(
              'Gleis ${g.nummer} sperren',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final a in SperrungsArt.values)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          side: BorderSide(
                            color: Colors.red.shade400,
                            width: 2,
                          ),
                        ),
                        onPressed: () => _sperre(a),
                        child: Text(
                          a.code,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}
