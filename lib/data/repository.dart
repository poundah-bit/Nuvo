import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';
import 'schema.dart';

/// Fehler, die dem Nutzer als verständlicher Text gezeigt werden können.
class DatenFehler implements Exception {
  DatenFehler(this.meldung);
  final String meldung;
  @override
  String toString() => meldung;
}

/// Ergebnis von [ZugInfoRepository.verschiebe].
class Verschiebung {
  const Verschiebung(this.vorher, this.sperrung);

  /// Zustand vor dem Verschieben (für Rückgängig).
  final Zug vorher;

  /// Aktive Sperrung auf dem Zielgleis, für einen Warnhinweis; sonst null.
  final Sperrung? sperrung;
}

/// Zugriff auf die lokale SQLite-Datenbank.
///
/// Alle schreibenden Methoden benachrichtigen Zuhörer, damit Listen sich
/// automatisch neu laden.
class ZugInfoRepository extends ChangeNotifier {
  ZugInfoRepository._(this._db);

  final Database _db;

  static const String dateiname = 'zug_info.db';

  /// Archivierte Datenstände werden so lange aufbewahrt und danach
  /// automatisch gelöscht (Vorgabe Rocco: 30 Tage).
  static const Duration archivAufbewahrung = Duration(days: 30);

  /// Öffnet (oder erstellt) die Datenbank im App-eigenen Speicher.
  static Future<ZugInfoRepository> oeffnen({String? pfad}) async {
    final ziel = pfad ?? p.join(await getDatabasesPath(), dateiname);
    final db = await openDatabase(
      ziel,
      version: schemaVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        final batch = db.batch();
        for (final sql in schemaV1) {
          batch.execute(sql);
        }
        await batch.commit(noResult: true);
      },
    );
    final repo = ZugInfoRepository._(db);
    await repo.raeumeArchivAuf();
    return repo;
  }

  Future<void> schliessen() => _db.close();

  // ---------------------------------------------------------------------------
  // Bahnhöfe
  // ---------------------------------------------------------------------------

  Future<List<Bahnhof>> bahnhoefe({String suche = ''}) async {
    final s = suche.trim();
    final rows = await _db.query(
      'bahnhof',
      where: s.isEmpty ? null : 'name LIKE ? OR kuerzel LIKE ?',
      whereArgs: s.isEmpty ? null : ['%$s%', '%$s%'],
      orderBy: "COALESCE(NULLIF(name, ''), kuerzel) COLLATE NOCASE",
    );
    return rows.map(Bahnhof.fromMap).toList();
  }

  /// Legt einen Bahnhof samt Gleisen aus einer Vorlage an. Gibt es das
  /// Kürzel schon, werden nur fehlende Gleise ergänzt.
  Future<int> legeVorlageAn(BahnhofVorlage v) async {
    final vorhanden = await bahnhofMitKuerzel(v.kuerzel);
    final id =
        vorhanden?.id ?? await speichereBahnhof(Bahnhof(name: '', kuerzel: v.kuerzel));
    final nummern = {for (final g in await gleise(id)) g.nummer};
    for (final g in v.gleise) {
      if (nummern.contains(g.nummer)) continue;
      await speichereGleis(
        Gleis(bahnhofId: id, nummer: g.nummer, spalte: g.spalte, zeile: g.zeile),
      );
    }
    return id;
  }

  /// Sucht einen Bahnhof über sein Kürzel (Groß-/Kleinschreibung egal).
  Future<Bahnhof?> bahnhofMitKuerzel(String kuerzel) async {
    final rows = await _db.query(
      'bahnhof',
      where: 'kuerzel = ? COLLATE NOCASE',
      whereArgs: [kuerzel.trim()],
    );
    return rows.isEmpty ? null : Bahnhof.fromMap(rows.first);
  }

  Future<Bahnhof?> bahnhof(int id) async {
    final rows = await _db.query('bahnhof', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Bahnhof.fromMap(rows.first);
  }

  Future<int> speichereBahnhof(Bahnhof b) async {
    if (b.name.trim().isEmpty && b.kuerzel.trim().isEmpty) {
      throw DatenFehler('Bitte Name oder Kürzel angeben');
    }
    if (b.kuerzel.isNotEmpty && !Grenzen.istGueltigesKuerzel(b.kuerzel)) {
      throw DatenFehler('Kürzel: 2–4 Buchstaben, optional -Ziffer');
    }
    if (b.id == null) {
      final anzahl = Sqflite.firstIntValue(
        await _db.rawQuery('SELECT COUNT(*) FROM bahnhof'),
      );
      if ((anzahl ?? 0) >= Grenzen.bahnhoefeMax) {
        throw DatenFehler(
          'Höchstens ${Grenzen.bahnhoefeMax} Bahnhöfe je Arbeitsplatz',
        );
      }
    }
    final id = await _speichere('bahnhof', b.id, b.toMap());
    notifyListeners();
    return id;
  }

  Future<void> loescheBahnhof(int id) async {
    await _db.delete('bahnhof', where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Gleise
  // ---------------------------------------------------------------------------

  Future<List<Gleis>> gleise(int bahnhofId) async {
    final rows = await _db.query(
      'gleis',
      where: 'bahnhof_id = ?',
      whereArgs: [bahnhofId],
      orderBy: 'nummer',
    );
    return rows.map(Gleis.fromMap).toList();
  }

  /// Alle Gleise, nach Id abrufbar (für Anzeigen in Listen).
  Future<Map<int, Gleis>> gleiseNachId() async {
    final rows = await _db.query('gleis');
    return {for (final g in rows.map(Gleis.fromMap)) g.id!: g};
  }

  Future<int> speichereGleis(Gleis g) async {
    if (!Grenzen.istGueltigesGleis(g.nummer)) {
      throw DatenFehler('Gleisnummer muss zwischen 1 und 999 liegen');
    }
    if (g.zeile != null && (g.zeile! < 0 || g.zeile! >= Gleis.zeilenMax)) {
      throw DatenFehler('Zeile im Gleisbild: 1 bis ${Gleis.zeilenMax}');
    }
    if (g.hatLage) {
      final belegt = await _db.query(
        'gleis',
        where: 'bahnhof_id = ? AND spalte = ? AND zeile = ? AND id IS NOT ?',
        whereArgs: [g.bahnhofId, g.spalte!.wert, g.zeile, g.id],
      );
      if (belegt.isNotEmpty) {
        throw DatenFehler(
          'An dieser Stelle im Gleisbild liegt schon Gleis '
          '${belegt.first['nummer']}',
        );
      }
    }
    final doppelt = await _db.query(
      'gleis',
      where: 'bahnhof_id = ? AND nummer = ? AND id IS NOT ?',
      whereArgs: [g.bahnhofId, g.nummer, g.id],
    );
    if (doppelt.isNotEmpty) {
      throw DatenFehler('Gleis ${g.nummer} gibt es in diesem Bahnhof schon');
    }
    final id = await _speichere('gleis', g.id, g.toMap());
    notifyListeners();
    return id;
  }

  Future<void> loescheGleis(int id) async {
    await _db.delete('gleis', where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Züge und Halte
  // ---------------------------------------------------------------------------

  /// Züge, gefiltert nach dem Anfang der Zugnummer (z. B. "47" findet 47110).
  Future<List<Zug>> zuege({String suche = ''}) async {
    final s = suche.trim();
    final rows = await _db.query(
      'zug',
      where: s.isEmpty ? null : 'CAST(nummer AS TEXT) LIKE ?',
      whereArgs: s.isEmpty ? null : ['$s%'],
      orderBy: "CASE art WHEN 'Z' THEN 0 WHEN 'RAbt' THEN 1 ELSE 2 END, "
          'nummer IS NULL, nummer, id',
    );
    return rows.map(Zug.fromMap).toList();
  }

  Future<Zug?> zug(int id) async {
    final rows = await _db.query('zug', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Zug.fromMap(rows.first);
  }

  Future<int> speichereZug(Zug z) async {
    if (z.nummer == null && z.art.nummerPflicht) {
      throw DatenFehler('Nummer fehlt');
    }
    if (z.nummer != null && !Grenzen.istGueltigeZugnummer(z.nummer)) {
      throw DatenFehler('Nummer muss zwischen 1 und 99999 liegen');
    }
    for (final w in z.wird) {
      if (!Grenzen.istGueltigeZugnummer(w.nummer)) {
        throw DatenFehler('Künftige Nummer muss zwischen 1 und 99999 liegen');
      }
    }
    if (z.ziel.isNotEmpty && !Grenzen.istGueltigesKuerzel(z.ziel)) {
      throw DatenFehler('Ziel: Kürzel wie XPWG oder BHWX-1');
    }
    if (z.nummer != null) {
      final doppelt = await _db.query(
        'zug',
        where: 'art = ? AND nummer = ? AND id IS NOT ?',
        whereArgs: [z.art.code, z.nummer, z.id],
      );
      if (doppelt.isNotEmpty) {
        throw DatenFehler('${z.kurz} gibt es schon');
      }
    }
    final id = await _speichere('zug', z.id, z.toMap());
    notifyListeners();
    return id;
  }

  /// Verschiebt einen Zug (oder RAbt/Wg) auf ein anderes Gleis, auch in
  /// einen anderen Bahnhof (Drag & Drop). [gleisId] null = kein Standort.
  ///
  /// Der Eintrag kommt ans rechte Ende des Gleises. Hat der Zug einen
  /// "wird"-Hinweis für den Zielbahnhof, wechselt die Nummer; die alte kommt
  /// in [Zug.vorherigeNummern], der Hinweis und alle davor entfallen.
  ///
  /// Gesperrte Gleise blockieren nicht; [Verschiebung.sperrung] meldet die
  /// aktive Sperrung für einen Warnhinweis. [Verschiebung.vorher] ist der
  /// Zustand vorher, für [macheRueckgaengig].
  Future<Verschiebung> verschiebe(int zugId, int? gleisId) async {
    late Zug vorher;
    Sperrung? sperrung;
    await _db.transaction((txn) async {
      final rows = await txn.query('zug', where: 'id = ?', whereArgs: [zugId]);
      if (rows.isEmpty) throw DatenFehler('Eintrag nicht gefunden');
      vorher = Zug.fromMap(rows.first);
      int? bahnhofId;
      if (gleisId != null) {
        final g = await txn.query(
          'gleis',
          where: 'id = ?',
          whereArgs: [gleisId],
        );
        if (g.isEmpty) throw DatenFehler('Gleis nicht gefunden');
        bahnhofId = g.first['bahnhof_id'] as int;
      }
      final werte = <String, Object?>{'gleis_id': gleisId};
      if (gleisId != null && gleisId != vorher.gleisId) {
        final r = await txn.rawQuery(
          'SELECT COALESCE(MAX(gleis_position), -1) + 1 AS p FROM zug '
          'WHERE gleis_id = ? AND id != ?',
          [gleisId, zugId],
        );
        werte['gleis_position'] = r.first['p'] as int;
        final sp = await txn.query(
          'sperrung',
          where: "aktiv = 1 AND ort = 'BAHNHOFSGLEIS' AND gleis_id = ?",
          whereArgs: [gleisId],
          limit: 1,
        );
        if (sp.isNotEmpty) sperrung = Sperrung.fromMap(sp.first);
      }
      final index = bahnhofId == null
          ? -1
          : vorher.wird.indexWhere((w) => w.bahnhofId == bahnhofId);
      if (index >= 0) {
        final neu = vorher.wird[index].nummer;
        final belegt = await txn.query(
          'zug',
          where: 'art = ? AND nummer = ? AND id != ?',
          whereArgs: [vorher.art.code, neu, zugId],
        );
        if (belegt.isNotEmpty) {
          throw DatenFehler(
            'Nummer $neu ist schon vergeben, Wechsel nicht möglich',
          );
        }
        werte.addAll({
          'nummer': neu,
          'wird': Nummernwechsel.kodiere(vorher.wird.sublist(index + 1)),
          'vorherige_nummern': [
            ...vorher.vorherigeNummern,
            ?vorher.nummer,
          ].join(','),
        });
      }
      await txn.update('zug', werte, where: 'id = ?', whereArgs: [zugId]);
    });
    notifyListeners();
    return Verschiebung(vorher, sperrung);
  }

  /// Ändert die Reihenfolge der Einträge auf einem Gleis (links nach rechts).
  Future<void> ordneAufGleis(List<int> zugIds) async {
    final batch = _db.batch();
    for (var i = 0; i < zugIds.length; i++) {
      batch.update(
        'zug',
        {'gleis_position': i},
        where: 'id = ?',
        whereArgs: [zugIds[i]],
      );
    }
    await batch.commit(noResult: true);
    notifyListeners();
  }

  /// Stellt einen Zug genau so wieder her, wie [verschiebe] ihn vorher
  /// zurückgegeben hat (Rückgängig).
  Future<void> macheRueckgaengig(Zug vorher) async {
    final werte = vorher.toMap()..remove('id');
    await _db.update('zug', werte, where: 'id = ?', whereArgs: [vorher.id]);
    notifyListeners();
  }

  /// Einträge, die gerade auf einem Gleis eines Bahnhofs stehen.
  Future<List<Zug>> zuegeImBahnhof(int bahnhofId) async {
    final rows = await _db.rawQuery(
      '''
      SELECT z.* FROM zug z JOIN gleis g ON g.id = z.gleis_id
      WHERE g.bahnhof_id = ?
      ORDER BY g.nummer, z.gleis_position, z.id
      ''',
      [bahnhofId],
    );
    return rows.map(Zug.fromMap).toList();
  }

  Future<void> loescheZug(int id) async {
    await _db.delete('zug', where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  Future<List<Halt>> halte(int zugId) async {
    final rows = await _db.query(
      'halt',
      where: 'zug_id = ?',
      whereArgs: [zugId],
      orderBy: 'reihenfolge, id',
    );
    return rows.map(Halt.fromMap).toList();
  }

  /// Alle Halte an einem Bahnhof, zusammen mit dem jeweiligen Zug.
  Future<List<(Zug, Halt)>> halteAmBahnhof(int bahnhofId) async {
    final halte = (await _db.query(
      'halt',
      where: 'bahnhof_id = ?',
      whereArgs: [bahnhofId],
    )).map(Halt.fromMap).toList();
    if (halte.isEmpty) return [];
    final ids = {for (final h in halte) h.zugId}.toList();
    final zuege = {
      for (final r in await _db.query(
        'zug',
        where: 'id IN (${List.filled(ids.length, '?').join(',')})',
        whereArgs: ids,
      ))
        r['id'] as int: Zug.fromMap(r),
    };
    final paare = [
      for (final h in halte)
        if (zuege[h.zugId] != null) (zuege[h.zugId]!, h),
    ];
    paare.sort((a, b) => a.$1.anzeige.compareTo(b.$1.anzeige));
    return paare;
  }

  /// Anzahl der Halte je Zug (für die Zugliste).
  Future<Map<int, int>> anzahlHalte() async {
    final rows = await _db.rawQuery(
      'SELECT zug_id, COUNT(*) AS n FROM halt GROUP BY zug_id',
    );
    return {for (final r in rows) r['zug_id'] as int: r['n'] as int};
  }

  Future<int> speichereHalt(Halt h) async {
    if (h.neueZugnummer != null &&
        !Grenzen.istGueltigeZugnummer(h.neueZugnummer)) {
      throw DatenFehler('Neue Zugnummer muss zwischen 1 und 99999 liegen');
    }
    var halt = h;
    if (halt.id == null) {
      // Neue Halte kommen ans Ende des Laufwegs.
      final r = await _db.rawQuery(
        'SELECT COALESCE(MAX(reihenfolge), -1) + 1 AS n FROM halt WHERE zug_id = ?',
        [halt.zugId],
      );
      halt = halt.copyWith(reihenfolge: r.first['n'] as int);
    }
    final id = await _speichere('halt', halt.id, halt.toMap());
    notifyListeners();
    return id;
  }

  Future<void> loescheHalt(int id) async {
    await _db.delete('halt', where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  /// Speichert die neue Reihenfolge der Halte eines Zuges.
  Future<void> ordneHalte(List<Halt> halte) async {
    final batch = _db.batch();
    for (var i = 0; i < halte.length; i++) {
      batch.update(
        'halt',
        {'reihenfolge': i},
        where: 'id = ?',
        whereArgs: [halte[i].id],
      );
    }
    await batch.commit(noResult: true);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Sperrungen
  // ---------------------------------------------------------------------------

  /// Sperrungen, neueste zuerst. Mit [bahnhofId] nur die, die diesen Bahnhof
  /// betreffen (als Bahnhofsgleis oder als Ende einer Strecke).
  Future<List<Sperrung>> sperrungen({
    bool nurAktive = false,
    int? bahnhofId,
  }) async {
    final bedingungen = <String>[];
    final args = <Object?>[];
    if (nurAktive) bedingungen.add('aktiv = 1');
    if (bahnhofId != null) {
      bedingungen.add('(bahnhof_id = ? OR nach_bahnhof_id = ?)');
      args.addAll([bahnhofId, bahnhofId]);
    }
    final rows = await _db.query(
      'sperrung',
      where: bedingungen.isEmpty ? null : bedingungen.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'aktiv DESC, erstellt_am DESC',
    );
    return rows.map(Sperrung.fromMap).toList();
  }

  Future<int> speichereSperrung(Sperrung s) async {
    if (!s.istGueltig) {
      throw DatenFehler(
        s.ort == SperrungsOrt.bahnhofsgleis
            ? 'Bitte ein Gleis wählen'
            : 'Bitte zwei verschiedene Bahnhöfe für die Strecke wählen',
      );
    }
    final id = await _speichere('sperrung', s.id, s.toMap());
    notifyListeners();
    return id;
  }

  Future<void> loescheSperrung(int id) async {
    await _db.delete('sperrung', where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Notizen
  // ---------------------------------------------------------------------------

  /// Notizen zu einem Zug/Bahnhof oder allgemeine Notizen, neueste zuerst.
  Future<List<Notiz>> notizen(NotizBezug bezug, [int? bezugId]) async {
    final rows = await _db.query(
      'notiz',
      where: bezugId == null
          ? 'bezug_typ = ? AND bezug_id IS NULL'
          : 'bezug_typ = ? AND bezug_id = ?',
      whereArgs: [bezug.code, ?bezugId],
      orderBy: 'erstellt_am DESC',
    );
    return rows.map(Notiz.fromMap).toList();
  }

  Future<int> speichereNotiz(Notiz n) async {
    if (n.istLeer) throw DatenFehler('Die Notiz ist leer');
    final id = await _speichere('notiz', n.id, n.toMap());
    notifyListeners();
    return id;
  }

  Future<void> loescheNotiz(int id) async {
    await _db.delete('notiz', where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Geräteeinstellungen (werden nicht übergeben)
  // ---------------------------------------------------------------------------

  Future<String?> einstellung(String schluessel) async {
    final rows = await _db.query(
      'einstellung',
      where: 'schluessel = ?',
      whereArgs: [schluessel],
    );
    return rows.isEmpty ? null : rows.first['wert'] as String;
  }

  Future<void> setzeEinstellung(String schluessel, String wert) async {
    await _db.insert('einstellung', {
      'schluessel': schluessel,
      'wert': wert,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Datenstand, Übergabe und Archiv
  // ---------------------------------------------------------------------------

  /// Liest den kompletten aktuellen Datenstand (für Übergabe oder Archiv).
  Future<Datenstand> exportiere() => _exportiere(_db);

  static Future<Datenstand> _exportiere(DatabaseExecutor db) async {
    return Datenstand(
      erstelltAm: DateTime.now(),
      tabellen: {
        for (final t in datenTabellen)
          t: (await db.query(t, orderBy: 'id'))
              .map((r) => Map<String, Object?>.of(r))
              .toList(),
      },
    );
  }

  /// Ersetzt alle eigenen Daten durch einen empfangenen Datenstand.
  ///
  /// Der bisherige Stand wird vorher im Archiv gespeichert und bleibt dort
  /// abrufbar. Alles läuft in einer Transaktion: Schlägt der Import fehl,
  /// bleiben die alten Daten unverändert.
  Future<void> ersetzeDurch(
    Datenstand neu, {
    String anlass = 'Vor Übergabe',
  }) async {
    await _db.transaction((txn) async {
      final alt = await _exportiere(txn);
      await txn.insert('archiv', {
        'erstellt_am': alt.erstelltAm.millisecondsSinceEpoch,
        'anlass': anlass,
        'daten': alt.kodiere(),
      });
      for (final t in datenTabellen.reversed) {
        await txn.delete(t);
      }
      for (final t in datenTabellen) {
        for (final zeile in neu.tabellen[t] ?? const <Map<String, Object?>>[]) {
          await txn.insert(t, zeile);
        }
      }
    });
    await raeumeArchivAuf();
    notifyListeners();
  }

  /// Löscht archivierte Stände, die älter als [archivAufbewahrung] sind.
  /// Läuft beim Start der App, nach jeder Übergabe und beim Öffnen des Archivs.
  Future<int> raeumeArchivAuf({DateTime? jetzt}) {
    final grenze = (jetzt ?? DateTime.now()).subtract(archivAufbewahrung);
    return _db.delete(
      'archiv',
      where: 'erstellt_am < ?',
      whereArgs: [grenze.millisecondsSinceEpoch],
    );
  }

  /// Archivierte frühere Datenstände der letzten 30 Tage, neueste zuerst.
  Future<List<ArchivEintrag>> archiv() async {
    await raeumeArchivAuf();
    final rows = await _db.query('archiv', orderBy: 'erstellt_am DESC');
    return [
      for (final r in rows)
        ArchivEintrag(
          id: r['id'] as int,
          erstelltAm: DateTime.fromMillisecondsSinceEpoch(
            r['erstellt_am'] as int,
          ),
          anlass: r['anlass'] as String,
          daten: Datenstand.dekodiere(r['daten'] as String),
        ),
    ];
  }

  Future<void> loescheArchivEintrag(int id) async {
    await _db.delete('archiv', where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------

  Future<int> _speichere(
    String tabelle,
    int? id,
    Map<String, Object?> daten,
  ) async {
    final werte = Map<String, Object?>.of(daten)..remove('id');
    if (id == null) {
      return _db.insert(tabelle, werte);
    }
    await _db.update(tabelle, werte, where: 'id = ?', whereArgs: [id]);
    return id;
  }
}
