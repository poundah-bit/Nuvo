/// SQL-Schema der lokalen Datenbank (SQLite).
///
/// Bei Schemaänderungen [schemaVersion] erhöhen und eine Migration in
/// `repository.dart` (onUpgrade) ergänzen.
const int schemaVersion = 1;

/// Tabellen mit Nutzdaten, in der Reihenfolge, in der sie eingefügt werden
/// müssen (Fremdschlüssel). Gelöscht wird in umgekehrter Reihenfolge.
const List<String> datenTabellen = [
  'bahnhof',
  'gleis',
  'zug',
  'halt',
  'sperrung',
  'notiz',
];

const List<String> schemaV1 = [
  '''
  CREATE TABLE bahnhof (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    kuerzel TEXT NOT NULL DEFAULT '',
    infos TEXT NOT NULL DEFAULT '',
    besonderheiten TEXT NOT NULL DEFAULT ''
  )
  ''',
  '''
  CREATE TABLE gleis (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    bahnhof_id INTEGER NOT NULL REFERENCES bahnhof(id) ON DELETE CASCADE,
    nummer INTEGER NOT NULL CHECK (nummer BETWEEN 1 AND 999),
    bemerkung TEXT NOT NULL DEFAULT '',
    -- Lage im schematischen Gleisbild (optional): 0 links, 1 Mitte, 2 rechts
    spalte INTEGER CHECK (spalte IS NULL OR spalte BETWEEN 0 AND 2),
    -- Zeile von oben, 0 bis 13
    zeile INTEGER CHECK (zeile IS NULL OR zeile BETWEEN 0 AND 13),
    UNIQUE (bahnhof_id, nummer)
  )
  ''',
  '''
  CREATE TABLE zug (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    -- Z (Zug), RAbt (Rangierabteilung), Wg (abgestellte Wagen)
    art TEXT NOT NULL DEFAULT 'Z',
    nummer INTEGER CHECK (nummer IS NULL OR nummer BETWEEN 1 AND 99999),
    -- LINKS/RECHTS bezogen aufs Gleisbild, nur Z und RAbt
    richtung TEXT,
    -- Ziel-Kürzel nur bei Z
    ziel TEXT NOT NULL DEFAULT '',
    -- Präfix: Bauz/Sperrf/Lz (Z), RAbt/Rf (RAbt), frei
    gattung TEXT NOT NULL DEFAULT '',
    -- nur Wg: Anzahl oder Länge, bei Schadwagen Nummer + Abstellzeit
    wagen_anzahl INTEGER,
    laenge_m INTEGER,
    wagennummer TEXT NOT NULL DEFAULT '',
    abgestellt_am INTEGER,
    -- aktueller Standort (Gleis); Bahnhof ergibt sich aus dem Gleis
    gleis_id INTEGER REFERENCES gleis(id) ON DELETE SET NULL,
    -- "wird Z 55509 ab BHG": künftige Nummer und Bahnhof des Wechsels
    wird_nummer INTEGER CHECK (wird_nummer IS NULL OR wird_nummer BETWEEN 1 AND 99999),
    wird_ab_bahnhof_id INTEGER REFERENCES bahnhof(id) ON DELETE SET NULL,
    -- frühere Nummern, älteste zuerst, kommagetrennt
    vorherige_nummern TEXT NOT NULL DEFAULT '',
    besonderheiten TEXT NOT NULL DEFAULT '',
    bemerkung TEXT NOT NULL DEFAULT '',
    UNIQUE (art, nummer)
  )
  ''',
  '''
  CREATE TABLE halt (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    zug_id INTEGER NOT NULL REFERENCES zug(id) ON DELETE CASCADE,
    bahnhof_id INTEGER NOT NULL REFERENCES bahnhof(id) ON DELETE CASCADE,
    gleis_id INTEGER REFERENCES gleis(id) ON DELETE SET NULL,
    reihenfolge INTEGER NOT NULL DEFAULT 0,
    durchfahrt INTEGER NOT NULL DEFAULT 0,
    lokwechsel INTEGER NOT NULL DEFAULT 0,
    lokwechsel_dauer INTEGER,
    personalwechsel INTEGER NOT NULL DEFAULT 0,
    personalwechsel_dauer INTEGER,
    pause INTEGER NOT NULL DEFAULT 0,
    pause_dauer INTEGER,
    personalwechsel_zeit INTEGER,
    personalwechsel_zeit_geschaetzt INTEGER NOT NULL DEFAULT 0,
    pause_zeit INTEGER,
    pause_zeit_geschaetzt INTEGER NOT NULL DEFAULT 0,
    neue_zugnummer INTEGER CHECK (neue_zugnummer IS NULL OR neue_zugnummer BETWEEN 1 AND 99999),
    bemerkung TEXT NOT NULL DEFAULT ''
  )
  ''',
  '''
  CREATE TABLE sperrung (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    ort TEXT NOT NULL,
    art TEXT NOT NULL,
    bahnhof_id INTEGER NOT NULL REFERENCES bahnhof(id) ON DELETE CASCADE,
    gleis_id INTEGER REFERENCES gleis(id) ON DELETE CASCADE,
    nach_bahnhof_id INTEGER REFERENCES bahnhof(id) ON DELETE CASCADE,
    streckengleis TEXT NOT NULL DEFAULT '',
    bemerkung TEXT NOT NULL DEFAULT '',
    aktiv INTEGER NOT NULL DEFAULT 1,
    erstellt_am INTEGER NOT NULL
  )
  ''',
  // Notizen, handschriftlich (PNG) und/oder per Tastatur als Text. bezug_typ: ZUG,
  // BAHNHOF oder ALLGEMEIN; bezug_id verweist auf zug/bahnhof (ohne
  // Fremdschlüssel, damit Notizen gelöschter Einträge im Archiv bleiben).
  '''
  CREATE TABLE notiz (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    bezug_typ TEXT NOT NULL DEFAULT 'ALLGEMEIN',
    bezug_id INTEGER,
    text TEXT NOT NULL DEFAULT '',
    bild BLOB,
    erstellt_am INTEGER NOT NULL,
    geaendert_am INTEGER NOT NULL
  )
  ''',
  // Geräteeigene Einstellungen (nicht Teil der Übergabe).
  '''
  CREATE TABLE einstellung (
    schluessel TEXT PRIMARY KEY,
    wert TEXT NOT NULL
  )
  ''',
  // Frühere Datenstände dieses Geräts, z. B. vor einer Dienstübergabe.
  // `daten` enthält den kompletten Stand als JSON (siehe Datenstand).
  '''
  CREATE TABLE archiv (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    erstellt_am INTEGER NOT NULL,
    anlass TEXT NOT NULL DEFAULT '',
    daten TEXT NOT NULL
  )
  ''',
  'CREATE INDEX idx_halt_zug ON halt(zug_id, reihenfolge)',
  'CREATE INDEX idx_halt_bahnhof ON halt(bahnhof_id)',
  'CREATE INDEX idx_gleis_bahnhof ON gleis(bahnhof_id, nummer)',
  'CREATE INDEX idx_sperrung_bahnhof ON sperrung(bahnhof_id)',
  'CREATE INDEX idx_notiz_bezug ON notiz(bezug_typ, bezug_id)',
];
