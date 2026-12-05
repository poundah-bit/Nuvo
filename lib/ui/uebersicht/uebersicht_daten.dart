import '../../data/repository.dart';
import '../../models/models.dart';

/// Alles, was die Gesamtübersicht für einen Bahnhof braucht: Gleise mit
/// Lage, Belegung je Gleis, aktive Gleissperrungen und Halte am Bahnhof.
class BahnhofBild {
  const BahnhofBild({
    required this.bahnhof,
    required this.gleise,
    this.belegung = const {},
    this.sperrungen = const {},
    this.halte = const {},
  });

  final Bahnhof bahnhof;
  final List<Gleis> gleise;

  /// Gleis-Id → Einträge auf dem Gleis, von links nach rechts.
  final Map<int, List<Zug>> belegung;

  /// Gleis-Id → aktive Sperrung auf diesem Gleis.
  final Map<int, Sperrung> sperrungen;

  /// Zug-Id → Halt an diesem Bahnhof (Tätigkeit, Farbe der Zugkarte).
  final Map<int, Halt> halte;

  /// Nur Bahnhöfe mit Einträgen erscheinen in der Gesamtübersicht
  /// (Vorgabe Rocco); die übrigen sind über ihr Kürzel aufrufbar.
  bool get hatEintraege =>
      belegung.values.any((l) => l.isNotEmpty) || sperrungen.isNotEmpty;

  int get anzahlEintraege =>
      belegung.values.fold<int>(0, (a, l) => a + l.length) +
      sperrungen.length;

  int get zeilen => rasterZeilen(gleise);

  List<Gleis> get gleiseOhneLage => [
    for (final g in gleise)
      if (!g.hatLage) g,
  ];

  Gleis? gleisAn(GleisSpalte spalte, int zeile) =>
      gleisImRaster(gleise, spalte, zeile);
}

/// Anzahl der Zeilen, die das Gleisbild braucht (höchste belegte Zeile + 1).
int rasterZeilen(Iterable<Gleis> gleise) {
  var hoechste = -1;
  for (final g in gleise) {
    final z = g.zeile;
    if (g.hatLage && z != null && z > hoechste) hoechste = z;
  }
  return hoechste + 1;
}

Gleis? gleisImRaster(Iterable<Gleis> gleise, GleisSpalte spalte, int zeile) {
  for (final g in gleise) {
    if (g.spalte == spalte && g.zeile == zeile) return g;
  }
  return null;
}

/// Breitenverhältnis der drei Spalten im Gleisbild: die Mitte ist breiter.
int spaltenFlex(GleisSpalte s) => switch (s) {
  GleisSpalte.links => 3,
  GleisSpalte.mitte => 5,
  GleisSpalte.rechts => 3,
};

Future<BahnhofBild> ladeBahnhofBild(ZugInfoRepository repo, Bahnhof b) async {
  final id = b.id!;
  final gleise = await repo.gleise(id);
  final belegung = <int, List<Zug>>{};
  for (final z in await repo.zuegeImBahnhof(id)) {
    final g = z.gleisId;
    if (g != null) (belegung[g] ??= <Zug>[]).add(z);
  }
  for (final liste in belegung.values) {
    liste.sort((a, b) => a.gleisPosition.compareTo(b.gleisPosition));
  }
  final sperrungen = <int, Sperrung>{};
  for (final s in await repo.sperrungen(nurAktive: true, bahnhofId: id)) {
    final g = s.gleisId;
    if (s.ort == SperrungsOrt.bahnhofsgleis && s.bahnhofId == id && g != null) {
      sperrungen[g] = s;
    }
  }
  final halte = <int, Halt>{};
  for (final (zug, halt) in await repo.halteAmBahnhof(id)) {
    final zid = zug.id;
    if (zid != null) halte[zid] = halt;
  }
  return BahnhofBild(
    bahnhof: b,
    gleise: gleise,
    belegung: belegung,
    sperrungen: sperrungen,
    halte: halte,
  );
}

Future<List<BahnhofBild>> ladeUebersicht(ZugInfoRepository repo) async {
  final bilder = <BahnhofBild>[];
  for (final b in await repo.bahnhoefe()) {
    bilder.add(await ladeBahnhofBild(repo, b));
  }
  return bilder;
}

/// Platzbedarf eines Gleisbilds bei Skala 1: Kopfzeile, Rand und je Zeile
/// Gleishöhe plus Abstand.
const double kopfHoehe = 52;
const double zeilenAbstand = 58;
const double kartenMinBreite = 340;

/// Größte Skala: auch bei viel Platz bleiben die Gleisbilder kompakt
/// (Rocco: UI-Elemente deutlich kleiner).
const double maxSkala = 0.7;

/// Skala, mit der alle Gleisbilder nebeneinander ohne Scrollen in
/// [breite] × [hoehe] passen (Vorgabe Rocco: alles auf einen Blick).
/// Nie größer als [maxSkala], nie kleiner als 0,3.
double passendeSkala({
  required int zeilen,
  required int anzahl,
  required double breite,
  required double hoehe,
  double abstand = 8,
}) {
  if (anzahl <= 0) return maxSkala;
  final benoetigtH = kopfHoehe + 16 + zeilenAbstand * (zeilen < 1 ? 1 : zeilen);
  final proKarte = (breite - abstand * (anzahl - 1)) / anzahl;
  var s = maxSkala;
  if (hoehe / benoetigtH < s) s = hoehe / benoetigtH;
  if (proKarte / kartenMinBreite < s) s = proKarte / kartenMinBreite;
  if (s < 0.3) s = 0.3;
  return s;
}
