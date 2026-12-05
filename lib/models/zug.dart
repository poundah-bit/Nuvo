import 'enums.dart';
import 'validierung.dart';

/// Ein Zug, identifiziert über seine (bis zu 5-stellige) Zugnummer.
class Zug {
  const Zug({
    this.id,
    required this.nummer,
    this.besonderheiten = const <Besonderheit>{},
    this.bemerkung = '',
  });

  final int? id;
  final int nummer;

  /// auSend, KV, LÜ B/C/D. Annahme: gelten für den ganzen Zug,
  /// nicht nur für einzelne Halte.
  final Set<Besonderheit> besonderheiten;
  final String bemerkung;

  Zug copyWith({
    int? id,
    int? nummer,
    Set<Besonderheit>? besonderheiten,
    String? bemerkung,
  }) => Zug(
    id: id ?? this.id,
    nummer: nummer ?? this.nummer,
    besonderheiten: besonderheiten ?? this.besonderheiten,
    bemerkung: bemerkung ?? this.bemerkung,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'nummer': nummer,
    'besonderheiten': Besonderheit.kodiere(besonderheiten),
    'bemerkung': bemerkung,
  };

  factory Zug.fromMap(Map<String, Object?> m) => Zug(
    id: m['id'] as int?,
    nummer: m['nummer'] as int,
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
