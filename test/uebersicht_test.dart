import 'package:flutter_test/flutter_test.dart';
import 'package:zug_info/models/models.dart';
import 'package:zug_info/ui/uebersicht/einheit_chip.dart';
import 'package:zug_info/ui/uebersicht/uebersicht_daten.dart';
import 'package:zug_info/ui/uebersicht/ziffernblock.dart';

void main() {
  group('Ziffernblock', () {
    test('hängt Ziffern an und begrenzt die Stellen', () {
      var w = '';
      for (final t in ['6', '0', '4', '1', '5', '9']) {
        w = ziffernEingabe(w, t, 5);
      }
      expect(w, '60415');
    });

    test('keine führende Null, Löschen entfernt die letzte Ziffer', () {
      expect(ziffernEingabe('', '0', 3), '');
      expect(ziffernEingabe('50', '0', 3), '500');
      expect(ziffernEingabe('504', loeschTaste, 3), '50');
      expect(ziffernEingabe('', loeschTaste, 3), '');
    });
  });

  group('Gleisbild', () {
    final gleise = [
      for (final g in BahnhofVorlage.bhg.gleise)
        Gleis(bahnhofId: 1, nummer: g.nummer, spalte: g.spalte, zeile: g.zeile),
      const Gleis(bahnhofId: 1, nummer: 999),
    ];

    test('BHG braucht 8 Zeilen, Gleise ohne Lage zählen nicht', () {
      expect(rasterZeilen(gleise), 8);
      expect(rasterZeilen(const []), 0);
    });

    test('Gleis 114 liegt rechts auf Höhe von 504', () {
      expect(gleisImRaster(gleise, GleisSpalte.rechts, 3)?.nummer, 114);
      expect(gleisImRaster(gleise, GleisSpalte.mitte, 3)?.nummer, 504);
      expect(gleisImRaster(gleise, GleisSpalte.links, 5), isNull);
    });

    test('nur Bahnhöfe mit Einträgen erscheinen in der Übersicht', () {
      const leer = BahnhofBild(
        bahnhof: Bahnhof(name: '', kuerzel: 'DG'),
        gleise: [],
      );
      final belegt = BahnhofBild(
        bahnhof: const Bahnhof(name: '', kuerzel: 'BHG'),
        gleise: gleise,
        belegung: {
          5: [const Zug(id: 1, nummer: 60415)],
        },
      );
      expect(leer.hatEintraege, isFalse);
      expect(belegt.hatEintraege, isTrue);
      expect(belegt.anzahlEintraege, 1);
      expect(belegt.gleiseOhneLage.map((g) => g.nummer), [999]);
    });
  });

  group('Skala', () {
    test('zwei Bahnhöfe mit 14 Gleiszeilen passen ohne Scrollen', () {
      final s = passendeSkala(
        zeilen: 14,
        anzahl: 2,
        breite: 1100,
        hoehe: 680,
      );
      expect(s, lessThan(1));
      expect(kopfHoehe + 16 + zeilenAbstand * 14, greaterThan(680));
      expect((kopfHoehe + 16 + zeilenAbstand * 14) * s, lessThanOrEqualTo(680.01));
    });

    test('nie größer als maxSkala, nie kleiner als 0,3', () {
      expect(
        passendeSkala(zeilen: 2, anzahl: 1, breite: 2000, hoehe: 2000),
        maxSkala,
      );
      expect(passendeSkala(zeilen: 14, anzahl: 5, breite: 300, hoehe: 100), 0.3);
    });
  });

  group('Zugkarte', () {
    test('Farbe nach Tätigkeit', () {
      const z = Zug(id: 1, nummer: 60415);
      expect(stilFuer(z, null), EinheitStil.neutral);
      expect(
        stilFuer(z, const Halt(zugId: 1, bahnhofId: 1, durchfahrt: true)),
        EinheitStil.durchfahrt,
      );
      expect(
        stilFuer(z, const Halt(zugId: 1, bahnhofId: 1, lokwechsel: true)),
        EinheitStil.taetigkeit,
      );
      expect(
        stilFuer(const Zug(art: Einheitsart.wagen), null),
        EinheitStil.grau,
      );
    });

    test('Text für Wagen und Hinweis mit früherer Nummer', () {
      expect(chipText(const Zug(art: Einheitsart.wagen, wagenAnzahl: 6)), 'Wg 6');
      expect(
        chipText(const Zug(art: Einheitsart.wagen, laengeMeter: 120)),
        'Wg 120 m',
      );
      const z = Zug(
        id: 1,
        nummer: 55509,
        vorherigeNummern: [60415],
        wird: [Nummernwechsel(55611, 2)],
        bemerkung: 'aus Z47508',
      );
      final h = hinweisText(z, null, {2: 'BNY'});
      expect(h, contains('war Z 60415'));
      expect(h, contains('wird Z 55611 ab BNY'));
      expect(h, contains('aus Z47508'));
    });
  });
}
