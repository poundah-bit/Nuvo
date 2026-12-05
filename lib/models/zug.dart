import 'enums.dart';
import 'validierung.dart';

/// Eine Einheit auf dem Gleis: Zug (Z), Rangierabteilung (RAbt) oder
/// abgestellte Wagen (Wg). Die Klasse heißt aus historischen Gründen `Zug`.
///
/// Z und RAbt haben eine (bis zu 5-stellige) Nummer wie Zugfahrten, eindeutig
/// je Art. Wg haben optional Anzahl oder Länge, Schadwagen zusätzlich
/// Wagennummer und Abstellzeitpunkt.
class Zug {
  const Zug({
    this.id,
    this.art = Einheitsart.zug,
    this.nummer,
    this.richtung,
    this.ziel = '',
    this.gattung = '',
    this.wagenAnzahl,
    this.laengeMeter,
    this.wagennummer = '',
    this.abgestelltAm,
    this.gleisId,
    this.gleisPosition = 0,
    this.wird = const [],
    this.vorherigeNummern = const [],
    this.besonderheiten = const <Besonderheit>{},
    this.bemerkung = '',
  });

  final int? id;
  final Einheitsart art;
  final int? nummer;

  /// Fahrtrichtung im Gleisbild (nur Z und RAbt).
  final Richtung? richtung;

  /// Ziel-Kürzel, z. B. XPWG; darf außerhalb des Arbeitsbereichs liegen.
  /// Nur bei Zügen; Rangierabteilungen haben nur den Pfeil.
  final String ziel;

  /// Bezeichnung als Präfix, z. B. Bauz, Sperrf, Lz bei Zügen oder Rf bei
  /// Rangierabteilungen. Frei, optional; leer = Kurzzeichen der Art.
  final String gattung;

  /// Abgestellte Wagen: Anzahl oder Länge des Wagenzugs (beides optional).
  final int? wagenAnzahl;
  final int? laengeMeter;

  /// Einzelner Schadwagen: Wagennummer und wann er abgestellt wurde.
  final String wagennummer;
  final DateTime? abgestelltAm;

  /// Gleis, auf dem die Einheit gerade steht (optional).
  final int? gleisId;

  /// Reihenfolge auf dem Gleis (links nach rechts); mehrere Einträge je Gleis
  /// sind erlaubt, auch gemischt (Z, RAbt, Wg).
  final int gleisPosition;

  /// Künftige Nummern nacheinander ("wird Z 55509 ab BHG, dann Z 55511 ab
  /// BNY"). Kommt der Zug im jeweiligen Bahnhof an, wechselt die Nummer.
  final List<Nummernwechsel> wird;

  /// Frühere Nummern, älteste zuerst (z. B. für "war Z 60415").
  final List<int> vorherigeNummern;

  /// Zusatzinfo (z. B. "aus Z47508") steht in [bemerkung].

  /// auSend, KV, LÜ A/B/C/D. Annahme: gelten für den ganzen Zug,
  /// nicht nur für einzelne Halte.
  final Set<Besonderheit> besonderheiten;
  final String bemerkung;

  /// Richtung mit Ziel, z. B. "→XPWG" oder "BNY←"; leer ohne Richtung.
  String get richtungText {
    final r = richtung;
    if (r == null || !art.hatRichtung) return '';
    final z = art.hatZiel ? ziel : '';
    return switch (r) {
      Richtung.rechts => '→$z',
      Richtung.links => '$z←',
    };
  }

  /// Kurze Bezeichnung, z. B. "Z 47110", "Bauz 91234", "Rf 3", "Wg".
  String get kurz {
    final kennung = gattung.isNotEmpty && art != Einheitsart.wagen
        ? gattung
        : art.code;
    return nummer == null ? kennung : '$kennung $nummer';
  }

  /// Angaben zu abgestellten Wagen, z. B. "12 Wagen · 240 m · Schadwagen 3180…".
  String get wagenText {
    if (art != Einheitsart.wagen) return '';
    return [
      if (wagenAnzahl != null) '$wagenAnzahl Wagen',
      if (laengeMeter != null) '$laengeMeter m',
      if (wagennummer.isNotEmpty) 'Schadwagen $wagennummer',
    ].join(' · ');
  }

  /// Vollständige Anzeige, z. B. "Bauz 91234 →XPWG".
  String get anzeige {
    final zusatz = art == Einheitsart.wagen ? wagenText : richtungText;
    return zusatz.isEmpty ? kurz : '$kurz $zusatz';
  }

  /// "war Z 60415" bzw. leer.
  String get warText => vorherigeNummern.isEmpty
      ? ''
      : 'war ${vorherigeNummern.map((n) => '${art.code} $n').join(', ')}';

  Zug copyWith({
    int? id,
    int? nummer,
    Set<Besonderheit>? besonderheiten,
    String? bemerkung,
  }) => Zug(
    id: id ?? this.id,
    art: art,
    nummer: nummer ?? this.nummer,
    gleisId: gleisId,
    gleisPosition: gleisPosition,
    wird: wird,
    vorherigeNummern: vorherigeNummern,
    richtung: richtung,
    ziel: ziel,
    gattung: gattung,
    wagenAnzahl: wagenAnzahl,
    laengeMeter: laengeMeter,
    wagennummer: wagennummer,
    abgestelltAm: abgestelltAm,
    besonderheiten: besonderheiten ?? this.besonderheiten,
    bemerkung: bemerkung ?? this.bemerkung,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'art': art.code,
    'nummer': nummer,
    'richtung': art.hatRichtung ? richtung?.code : null,
    'ziel': art.hatZiel ? ziel : '',
    'gattung': art == Einheitsart.wagen ? '' : gattung,
    'wagen_anzahl': art == Einheitsart.wagen ? wagenAnzahl : null,
    'laenge_m': art == Einheitsart.wagen ? laengeMeter : null,
    'wagennummer': art == Einheitsart.wagen ? wagennummer : '',
    'abgestellt_am': art == Einheitsart.wagen
        ? abgestelltAm?.millisecondsSinceEpoch
        : null,
    'gleis_id': gleisId,
    'gleis_position': gleisPosition,
    'wird': Nummernwechsel.kodiere(wird),
    'vorherige_nummern': vorherigeNummern.join(','),
    'besonderheiten': Besonderheit.kodiere(besonderheiten),
    'bemerkung': bemerkung,
  };

  factory Zug.fromMap(Map<String, Object?> m) => Zug(
    id: m['id'] as int?,
    art: Einheitsart.ausCode(m['art'] as String?),
    nummer: m['nummer'] as int?,
    richtung: Richtung.ausCode(m['richtung'] as String?),
    ziel: (m['ziel'] as String?) ?? '',
    gattung: (m['gattung'] as String?) ?? '',
    wagenAnzahl: m['wagen_anzahl'] as int?,
    laengeMeter: m['laenge_m'] as int?,
    wagennummer: (m['wagennummer'] as String?) ?? '',
    abgestelltAm: m['abgestellt_am'] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(m['abgestellt_am'] as int),
    gleisId: m['gleis_id'] as int?,
    gleisPosition: (m['gleis_position'] as int?) ?? 0,
    wird: Nummernwechsel.dekodiere(m['wird'] as String?),
    vorherigeNummern: [
      for (final t in ((m['vorherige_nummern'] as String?) ?? '').split(','))
        ?int.tryParse(t.trim()),
    ],
    besonderheiten: Besonderheit.dekodiere(m['besonderheiten'] as String?),
    bemerkung: (m['bemerkung'] as String?) ?? '',
  );
}

/// Was ein Zug an einem Bahnhof macht.
///
/// Bei [durchfahrt] finden keine Halt-Tätigkeiten statt; Lokwechsel,
/// Personalwechsel und Pause werden dann ignoriert.
/// Dauern sind in Minuten und optional.
class Halt {
  const Halt({
    this.id,
    required this.zugId,
    required this.bahnhofId,
    this.gleisId,
    this.reihenfolge = 0,
    this.durchfahrt = false,
    this.lokwechsel = false,
    this.lokwechselDauer,
    this.personalwechsel = false,
    this.personalwechselDauer,
    this.pause = false,
    this.pauseDauer,
    this.personalwechselZeit,
    this.personalwechselZeitGeschaetzt = false,
    this.pauseZeit,
    this.pauseZeitGeschaetzt = false,
    this.neueZugnummer,
    this.bemerkung = '',
  });

  final int? id;
  final int zugId;
  final int bahnhofId;

  /// Geplantes Gleis im Bahnhof (optional).
  final int? gleisId;

  /// Position im Laufweg des Zuges (aufsteigend).
  final int reihenfolge;

  final bool durchfahrt;
  final bool lokwechsel;
  final int? lokwechselDauer;
  final bool personalwechsel;
  final int? personalwechselDauer;
  final bool pause;
  final int? pauseDauer;

  /// Uhrzeit des (Lokführer-)Personalwechsels in Minuten seit Mitternacht,
  /// wenn bekannt oder geschätzt.
  final int? personalwechselZeit;
  final bool personalwechselZeitGeschaetzt;

  /// Beginn der Pause in Minuten seit Mitternacht, wenn bekannt/geschätzt.
  final int? pauseZeit;
  final bool pauseZeitGeschaetzt;

  /// Zugnummer, unter der der Zug ab diesem Bahnhof weiterfährt.
  final int? neueZugnummer;
  final String bemerkung;

  /// Gesamte Haltezeit nach den eingetragenen Dauern. Annahme: Tätigkeiten
  /// laufen nacheinander, nicht gleichzeitig. Null, wenn keine Dauer bekannt.
  int? get gesamtDauer {
    if (durchfahrt) return null;
    final teile = <int?>[
      if (lokwechsel) lokwechselDauer,
      if (personalwechsel) personalwechselDauer,
      if (pause) pauseDauer,
    ].whereType<int>().toList();
    if (teile.isEmpty) return null;
    return teile.fold<int>(0, (a, b) => a + b);
  }

  /// Kurze Liste der Tätigkeiten für Listen, z. B. "Lokwechsel 10 min".
  List<String> get taetigkeiten {
    if (durchfahrt) return const ['Durchfahrt'];
    String mitDauer(String name, int? d, [int? zeit, bool geschaetzt = false]) {
      final teile = [
        name,
        if (zeit != null) Uhrzeit.anzeige(zeit, geschaetzt: geschaetzt),
        if (d != null) '$d min',
      ];
      return teile.join(' ');
    }

    return [
      if (lokwechsel) mitDauer('Lokwechsel', lokwechselDauer),
      if (personalwechsel)
        mitDauer(
          'Personalwechsel',
          personalwechselDauer,
          personalwechselZeit,
          personalwechselZeitGeschaetzt,
        ),
      if (pause) mitDauer('Pause', pauseDauer, pauseZeit, pauseZeitGeschaetzt),
      if (!lokwechsel && !personalwechsel && !pause) 'Halt',
    ];
  }

  Halt copyWith({int? id, int? zugId, int? reihenfolge}) => Halt(
    id: id ?? this.id,
    zugId: zugId ?? this.zugId,
    bahnhofId: bahnhofId,
    gleisId: gleisId,
    reihenfolge: reihenfolge ?? this.reihenfolge,
    durchfahrt: durchfahrt,
    lokwechsel: lokwechsel,
    lokwechselDauer: lokwechselDauer,
    personalwechsel: personalwechsel,
    personalwechselDauer: personalwechselDauer,
    pause: pause,
    pauseDauer: pauseDauer,
    personalwechselZeit: personalwechselZeit,
    personalwechselZeitGeschaetzt: personalwechselZeitGeschaetzt,
    pauseZeit: pauseZeit,
    pauseZeitGeschaetzt: pauseZeitGeschaetzt,
    neueZugnummer: neueZugnummer,
    bemerkung: bemerkung,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'zug_id': zugId,
    'bahnhof_id': bahnhofId,
    'gleis_id': gleisId,
    'reihenfolge': reihenfolge,
    'durchfahrt': durchfahrt ? 1 : 0,
    'lokwechsel': lokwechsel ? 1 : 0,
    'lokwechsel_dauer': lokwechselDauer,
    'personalwechsel': personalwechsel ? 1 : 0,
    'personalwechsel_dauer': personalwechselDauer,
    'pause': pause ? 1 : 0,
    'pause_dauer': pauseDauer,
    'personalwechsel_zeit': personalwechselZeit,
    'personalwechsel_zeit_geschaetzt': personalwechselZeitGeschaetzt ? 1 : 0,
    'pause_zeit': pauseZeit,
    'pause_zeit_geschaetzt': pauseZeitGeschaetzt ? 1 : 0,
    'neue_zugnummer': neueZugnummer,
    'bemerkung': bemerkung,
  };

  factory Halt.fromMap(Map<String, Object?> m) => Halt(
    id: m['id'] as int?,
    zugId: m['zug_id'] as int,
    bahnhofId: m['bahnhof_id'] as int,
    gleisId: m['gleis_id'] as int?,
    reihenfolge: (m['reihenfolge'] as int?) ?? 0,
    durchfahrt: m['durchfahrt'] == 1,
    lokwechsel: m['lokwechsel'] == 1,
    lokwechselDauer: m['lokwechsel_dauer'] as int?,
    personalwechsel: m['personalwechsel'] == 1,
    personalwechselDauer: m['personalwechsel_dauer'] as int?,
    pause: m['pause'] == 1,
    pauseDauer: m['pause_dauer'] as int?,
    personalwechselZeit: m['personalwechsel_zeit'] as int?,
    personalwechselZeitGeschaetzt: m['personalwechsel_zeit_geschaetzt'] == 1,
    pauseZeit: m['pause_zeit'] as int?,
    pauseZeitGeschaetzt: m['pause_zeit_geschaetzt'] == 1,
    neueZugnummer: m['neue_zugnummer'] as int?,
    bemerkung: (m['bemerkung'] as String?) ?? '',
  );
}

/// Ein geplanter Nummernwechsel: "wird [nummer] ab [bahnhofId]".
class Nummernwechsel {
  const Nummernwechsel(this.nummer, this.bahnhofId);

  final int nummer;
  final int bahnhofId;

  @override
  bool operator ==(Object other) =>
      other is Nummernwechsel &&
      other.nummer == nummer &&
      other.bahnhofId == bahnhofId;

  @override
  int get hashCode => Object.hash(nummer, bahnhofId);

  /// "55509@3;55511@5"
  static String kodiere(List<Nummernwechsel> liste) =>
      liste.map((w) => '${w.nummer}@${w.bahnhofId}').join(';');

  static List<Nummernwechsel> dekodiere(String? text) {
    if (text == null || text.trim().isEmpty) return const [];
    return [
      for (final teil in text.split(';'))
        if (teil.split('@') case [final n, final b]
            when int.tryParse(n) != null && int.tryParse(b) != null)
          Nummernwechsel(int.parse(n), int.parse(b)),
    ];
  }
}
