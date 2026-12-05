import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zug_info/models/models.dart';

void main() {
  group('Grenzen', () {
    test('Zugnummern 1 bis 99999', () {
      expect(Grenzen.istGueltigeZugnummer(1), isTrue);
      expect(Grenzen.istGueltigeZugnummer(99999), isTrue);
      expect(Grenzen.istGueltigeZugnummer(0), isFalse);
      expect(Grenzen.istGueltigeZugnummer(100000), isFalse);
      expect(Grenzen.istGueltigeZugnummer(null), isFalse);
    });

    test('Gleise 1 bis 999', () {
      expect(Grenzen.istGueltigesGleis(1), isTrue);
      expect(Grenzen.istGueltigesGleis(999), isTrue);
      expect(Grenzen.istGueltigesGleis(1000), isFalse);
    });

    test('Formular-Prüfungen', () {
      expect(Pruefe.zugnummer('47110'), isNull);
      expect(Pruefe.zugnummer(''), isNotNull);
      expect(Pruefe.zugnummer('', pflicht: false), isNull);
      expect(Pruefe.zugnummer('0'), isNotNull);
      expect(Pruefe.gleis('101'), isNull);
      expect(Pruefe.gleis('0'), isNotNull);
      expect(Pruefe.dauer(''), isNull);
      expect(Pruefe.dauer('15'), isNull);
    });
  });

  group('Besonderheiten', () {
    test('kodieren und dekodieren', () {
      final werte = {Besonderheit.lueC, Besonderheit.kv};
      final text = Besonderheit.kodiere(werte);
      expect(text, 'KV,LUE_C');
      expect(Besonderheit.dekodiere(text), werte);
      expect(Besonderheit.dekodiere(''), isEmpty);
      expect(Besonderheit.dekodiere('KV,UNBEKANNT'), {Besonderheit.kv});
      expect(Besonderheit.dekodiere('LUE_A'), {Besonderheit.lueA});
      expect(
        Besonderheit.values.where((b) => b.wichtig).map((b) => b.label),
        ['LÜ B', 'LÜ C', 'LÜ D'],
      );
    });
  });

  group('Zug', () {
    test('Map-Rundreise', () {
      const z = Zug(
        id: 3,
        nummer: 47110,
        besonderheiten: {Besonderheit.auSend, Besonderheit.lueD},
        bemerkung: 'Test',
      );
      final z2 = Zug.fromMap(z.toMap());
      expect(z2.id, 3);
      expect(z2.nummer, 47110);
      expect(z2.besonderheiten, z.besonderheiten);
      expect(z2.bemerkung, 'Test');
    });
  });

  group('Halt', () {
    test('Durchfahrt hat keine Haltezeit', () {
      const h = Halt(
        zugId: 1,
        bahnhofId: 1,
        durchfahrt: true,
        lokwechsel: true,
        lokwechselDauer: 10,
      );
      expect(h.gesamtDauer, isNull);
      expect(h.taetigkeiten, ['Durchfahrt']);
    });

    test('Dauern werden addiert', () {
      const h = Halt(
        zugId: 1,
        bahnhofId: 1,
        lokwechsel: true,
        lokwechselDauer: 10,
        personalwechsel: true,
        personalwechselDauer: 5,
        pause: true,
      );
      expect(h.gesamtDauer, 15);
      expect(h.taetigkeiten, ['Lokwechsel 10 min', 'Personalwechsel 5 min', 'Pause']);
    });

    test('Map-Rundreise', () {
      const h = Halt(
        id: 7,
        zugId: 1,
        bahnhofId: 2,
        gleisId: 5,
        reihenfolge: 3,
        pause: true,
        pauseDauer: 20,
        neueZugnummer: 12345,
        bemerkung: 'x',
      );
      final h2 = Halt.fromMap(h.toMap());
      expect(h2.toMap(), h.toMap());
    });
  });

  group('Sperrung', () {
    test('Bahnhofsgleis braucht ein Gleis', () {
      const s = Sperrung(
        ort: SperrungsOrt.bahnhofsgleis,
        art: SperrungsArt.bgl,
        bahnhofId: 1,
      );
      expect(s.istGueltig, isFalse);
      expect(
        const Sperrung(
          ort: SperrungsOrt.bahnhofsgleis,
          art: SperrungsArt.bgl,
          bahnhofId: 1,
          gleisId: 4,
        ).istGueltig,
        isTrue,
      );
    });

    test('Strecke braucht zwei verschiedene Bahnhöfe', () {
      const gleich = Sperrung(
        ort: SperrungsOrt.strecke,
        art: SperrungsArt.f,
        bahnhofId: 1,
        nachBahnhofId: 1,
      );
      const ok = Sperrung(
        ort: SperrungsOrt.strecke,
        art: SperrungsArt.uv,
        bahnhofId: 1,
        nachBahnhofId: 2,
        streckengleis: 'Regelgleis',
      );
      expect(gleich.istGueltig, isFalse);
      expect(ok.istGueltig, isTrue);
    });

    test('Map-Rundreise', () {
      final s = Sperrung(
        id: 9,
        ort: SperrungsOrt.strecke,
        art: SperrungsArt.x,
        bahnhofId: 1,
        nachBahnhofId: 2,
        streckengleis: '1',
        aktiv: false,
        erstelltAm: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      );
      final s2 = Sperrung.fromMap(s.toMap());
      expect(s2.ort, SperrungsOrt.strecke);
      expect(s2.art, SperrungsArt.x);
      expect(s2.nachBahnhofId, 2);
      expect(s2.aktiv, isFalse);
      expect(s2.erstelltAm, s.erstelltAm);
    });
  });

  group('Datenstand', () {
    test('JSON-Rundreise', () {
      final stand = Datenstand(
        erstelltAm: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        tabellen: {
          'bahnhof': [const Bahnhof(id: 1, name: 'A', infos: 'Notiz').toMap()],
          'zug': [const Zug(id: 2, nummer: 4711, bemerkung: 'alt').toMap()],
        },
      );
      final zurueck = Datenstand.dekodiere(stand.kodiere());
      expect(zurueck.erstelltAm, stand.erstelltAm);
      expect(zurueck.anzahl('bahnhof'), 1);
      expect(zurueck.anzahl('halt'), 0);
      expect(Bahnhof.fromMap(zurueck.tabellen['bahnhof']!.first).infos, 'Notiz');
      expect(Zug.fromMap(zurueck.tabellen['zug']!.first).nummer, 4711);
    });

    test('unbekanntes Format wird abgelehnt', () {
      expect(
        () => Datenstand.fromJson({'format': 99, 'erstellt_am': 0}),
        throwsFormatException,
      );
    });
  });

  group('Bahnhof und Uhrzeit', () {
    test('Kürzel-Muster', () {
      for (final k in ['DG', 'BHG', 'BHWX', 'BHWX-1']) {
        expect(Grenzen.istGueltigesKuerzel(k), isTrue, reason: k);
      }
      for (final k in ['D', 'BHWXY', 'BH-12', 'bhg', 'BH_1', '12']) {
        expect(Grenzen.istGueltigesKuerzel(k), isFalse, reason: k);
      }
      expect(Pruefe.kuerzel('bhwx-1'), isNull);
      expect(Pruefe.kuerzel(''), isNull);
    });

    test('Anzeigename mit Name und/oder Kürzel', () {
      expect(const Bahnhof(name: 'Dortmund', kuerzel: 'EDO').anzeigename,
          'Dortmund (EDO)');
      expect(const Bahnhof(name: '', kuerzel: 'BHG').anzeigename, 'BHG');
      expect(const Bahnhof(name: 'Musterstadt').kurzname, 'Musterstadt');
    });

    test('Uhrzeiten lesen und formatieren', () {
      expect(Uhrzeit.parse('1430'), 870);
      expect(Uhrzeit.parse('14:30'), 870);
      expect(Uhrzeit.parse('930'), 570);
      expect(Uhrzeit.parse('2460'), isNull);
      expect(Uhrzeit.parse('12'), isNull);
      expect(Uhrzeit.format(570), '09:30');
      expect(Uhrzeit.anzeige(870, geschaetzt: true), 'ca. 14:30');
    });

    test('Halt zeigt Uhrzeiten an', () {
      const h = Halt(
        zugId: 1,
        bahnhofId: 1,
        personalwechsel: true,
        personalwechselZeit: 870,
        personalwechselZeitGeschaetzt: true,
        personalwechselDauer: 10,
      );
      expect(h.taetigkeiten, ['Personalwechsel ca. 14:30 10 min']);
      expect(Halt.fromMap(h.toMap()).toMap(), h.toMap());
    });
  });

  group('Notiz im Datenstand', () {
    test('Bild übersteht die JSON-Rundreise', () {
      final n = Notiz(
        id: 1,
        bezug: NotizBezug.zug,
        bezugId: 2,
        text: 'getippt',
        bild: Uint8List.fromList([137, 80, 78, 71, 0, 255]),
        erstelltAm: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        geaendertAm: DateTime.fromMillisecondsSinceEpoch(1700000060000),
      );
      final stand = Datenstand(
        erstelltAm: DateTime.fromMillisecondsSinceEpoch(0),
        tabellen: {
          'notiz': [n.toMap()],
        },
      );
      final zurueck = Notiz.fromMap(
        Datenstand.dekodiere(stand.kodiere()).tabellen['notiz']!.first,
      );
      expect(zurueck.bild, n.bild);
      expect(zurueck.bezug, NotizBezug.zug);
      expect(zurueck.geaendertAm, n.geaendertAm);
    });
  });

  group('Gleis im Gleisbild', () {
    test('Lage übersteht die Map-Rundreise', () {
      const g = Gleis(
        id: 1,
        bahnhofId: 2,
        nummer: 114,
        spalte: GleisSpalte.rechts,
        zeile: 3,
      );
      final g2 = Gleis.fromMap(g.toMap());
      expect(g2.spalte, GleisSpalte.rechts);
      expect(g2.zeile, 3);
      expect(g2.hatLage, isTrue);
      expect(const Gleis(bahnhofId: 1, nummer: 1).hatLage, isFalse);
    });
  });

  group('Vorlagen', () {
    test('keine doppelten Nummern oder Positionen', () {
      for (final v in BahnhofVorlage.alle) {
        expect(Grenzen.istGueltigesKuerzel(v.kuerzel), isTrue);
        final nummern = v.gleise.map((g) => g.nummer).toSet();
        final orte = v.gleise.map((g) => '${g.spalte.wert}/${g.zeile}').toSet();
        expect(nummern.length, v.gleise.length, reason: v.kuerzel);
        expect(orte.length, v.gleise.length, reason: v.kuerzel);
        expect(v.gleise.every((g) => g.zeile < Gleis.zeilenMax), isTrue);
      }
    });
  });

  group('Einheiten auf dem Gleis', () {
    test('Anzeige mit Gattung, Richtung und Ziel', () {
      expect(const Zug(nummer: 47110).anzeige, 'Z 47110');
      expect(
        const Zug(
          nummer: 91234,
          gattung: 'Bauz',
          richtung: Richtung.rechts,
          ziel: 'XPWG',
        ).anzeige,
        'Bauz 91234 →XPWG',
      );
      expect(
        const Zug(
          art: Einheitsart.rangierabteilung,
          nummer: 3,
          gattung: 'Rf',
          richtung: Richtung.links,
          ziel: 'BNY',
        ).anzeige,
        // Rangierabteilungen haben nur den Pfeil, kein Ziel.
        'Rf 3 ←',
      );
      // Wagen haben keine Richtung.
      expect(
        const Zug(art: Einheitsart.wagen, richtung: Richtung.links).anzeige,
        'Wg',
      );
    });

    test('Map-Rundreise mit neuen Feldern', () {
      const z = Zug(
        id: 5,
        art: Einheitsart.rangierabteilung,
        richtung: Richtung.rechts,
        ziel: 'BHG',
      );
      final z2 = Zug.fromMap(z.toMap());
      expect(z2.art, Einheitsart.rangierabteilung);
      expect(z2.nummer, isNull);
      expect(z2.richtung, Richtung.rechts);
      expect(z2.ziel, '');
      expect(Zug.fromMap(z2.toMap()).toMap(), z2.toMap());
    });

    test('Wagen mit Anzahl, Länge und Schadwagen', () {
      final w = Zug(
        art: Einheitsart.wagen,
        wagenAnzahl: 12,
        laengeMeter: 240,
        wagennummer: '318066513334',
        abgestelltAm: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      );
      expect(w.anzeige, 'Wg 12 Wagen · 240 m · Schadwagen 318066513334');
      final w2 = Zug.fromMap(w.toMap());
      expect(w2.wagenAnzahl, 12);
      expect(w2.laengeMeter, 240);
      expect(w2.abgestelltAm, w.abgestelltAm);
      expect(Einheitsart.zug.gattungen, contains('Lz'));
    });
  });

  group('Nummernwechsel', () {
    test('wird-Hinweis und frühere Nummern überstehen die Map-Rundreise', () {
      const z = Zug(
        id: 1,
        nummer: 55509,
        gleisId: 4,
        gleisPosition: 2,
        wird: [Nummernwechsel(55511, 2), Nummernwechsel(55513, 3)],
        vorherigeNummern: [60415],
      );
      final z2 = Zug.fromMap(z.toMap());
      expect(z2.gleisId, 4);
      expect(z2.gleisPosition, 2);
      expect(z2.wird, [
        const Nummernwechsel(55511, 2),
        const Nummernwechsel(55513, 3),
      ]);
      expect(Nummernwechsel.dekodiere('x@1;5@2'), [const Nummernwechsel(5, 2)]);
      expect(z2.vorherigeNummern, [60415]);
      expect(z2.warText, 'war Z 60415');
      expect(const Zug(nummer: 1).warText, '');
    });
  });
}
