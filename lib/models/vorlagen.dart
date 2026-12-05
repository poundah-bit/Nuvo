import 'bahnhof.dart';

/// Gleis in einer Bahnhofsvorlage: Nummer und Lage im Gleisbild.
typedef VorlagenGleis = ({int nummer, GleisSpalte spalte, int zeile});

/// Mitgelieferte Gleisbild-Vorlage, aus der ein Bahnhof angelegt werden kann.
/// Danach lässt sich alles im Raster anpassen.
class BahnhofVorlage {
  const BahnhofVorlage({required this.kuerzel, required this.gleise});

  final String kuerzel;
  final List<VorlagenGleis> gleise;

  static const List<BahnhofVorlage> alle = [bhg, bny];

  /// BHG nach Roccos Skizze: Mitte 1, 2, 503–508 untereinander; links 122,
  /// 123 (Annahme: oben, Zeile 1 und 2); rechts 114 auf Höhe von 504,
  /// 117 neben 507, 118 neben 508.
  static const bhg = BahnhofVorlage(
    kuerzel: 'BHG',
    gleise: [
      (nummer: 1, spalte: GleisSpalte.mitte, zeile: 0),
      (nummer: 2, spalte: GleisSpalte.mitte, zeile: 1),
      (nummer: 503, spalte: GleisSpalte.mitte, zeile: 2),
      (nummer: 504, spalte: GleisSpalte.mitte, zeile: 3),
      (nummer: 505, spalte: GleisSpalte.mitte, zeile: 4),
      (nummer: 506, spalte: GleisSpalte.mitte, zeile: 5),
      (nummer: 507, spalte: GleisSpalte.mitte, zeile: 6),
      (nummer: 508, spalte: GleisSpalte.mitte, zeile: 7),
      (nummer: 122, spalte: GleisSpalte.links, zeile: 0),
      (nummer: 123, spalte: GleisSpalte.links, zeile: 1),
      (nummer: 114, spalte: GleisSpalte.rechts, zeile: 3),
      (nummer: 117, spalte: GleisSpalte.rechts, zeile: 6),
      (nummer: 118, spalte: GleisSpalte.rechts, zeile: 7),
    ],
  );

  /// BNY: Mitte 4, 3, 2, 1 untereinander; rechts 113 neben Gleis 3.
  static const bny = BahnhofVorlage(
    kuerzel: 'BNY',
    gleise: [
      (nummer: 4, spalte: GleisSpalte.mitte, zeile: 0),
      (nummer: 3, spalte: GleisSpalte.mitte, zeile: 1),
      (nummer: 2, spalte: GleisSpalte.mitte, zeile: 2),
      (nummer: 1, spalte: GleisSpalte.mitte, zeile: 3),
      (nummer: 113, spalte: GleisSpalte.rechts, zeile: 1),
    ],
  );
}
