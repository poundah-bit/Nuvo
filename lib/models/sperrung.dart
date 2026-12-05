import 'enums.dart';

/// Eine Gleissperrung, entweder auf einem Bahnhofsgleis oder auf der Strecke
/// zwischen zwei Bahnhöfen.
///
/// - [SperrungsOrt.bahnhofsgleis]: [bahnhofId] und [gleisId] sind gesetzt.
/// - [SperrungsOrt.strecke]: [bahnhofId] (von) und [nachBahnhofId] sind
///   gesetzt, [streckengleis] beschreibt optional das betroffene Gleis
///   (Annahme: freier Text, z. B. "Regelgleis" oder "1").
class Sperrung {
  const Sperrung({
    this.id,
    required this.ort,
    required this.art,
    required this.bahnhofId,
    this.gleisId,
    this.nachBahnhofId,
    this.streckengleis = '',
    this.bemerkung = '',
    this.aktiv = true,
    this.erstelltAm,
  });

  final int? id;
  final SperrungsOrt ort;
  final SperrungsArt art;
  final int bahnhofId;
  final int? gleisId;
  final int? nachBahnhofId;
  final String streckengleis;
  final String bemerkung;

  /// Aufgehobene Sperrungen bleiben gespeichert, werden aber ausgegraut.
  final bool aktiv;
  final DateTime? erstelltAm;

  bool get istGueltig => switch (ort) {
    SperrungsOrt.bahnhofsgleis => gleisId != null,
    SperrungsOrt.strecke =>
      nachBahnhofId != null && nachBahnhofId != bahnhofId,
  };

  Sperrung copyWith({int? id, bool? aktiv}) => Sperrung(
    id: id ?? this.id,
    ort: ort,
    art: art,
    bahnhofId: bahnhofId,
    gleisId: gleisId,
    nachBahnhofId: nachBahnhofId,
    streckengleis: streckengleis,
    bemerkung: bemerkung,
    aktiv: aktiv ?? this.aktiv,
    erstelltAm: erstelltAm,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'ort': ort.code,
    'art': art.code,
    'bahnhof_id': bahnhofId,
    'gleis_id': ort == SperrungsOrt.bahnhofsgleis ? gleisId : null,
    'nach_bahnhof_id': ort == SperrungsOrt.strecke ? nachBahnhofId : null,
    'streckengleis': ort == SperrungsOrt.strecke ? streckengleis : '',
    'bemerkung': bemerkung,
    'aktiv': aktiv ? 1 : 0,
    'erstellt_am': (erstelltAm ?? DateTime.now()).millisecondsSinceEpoch,
  };

  factory Sperrung.fromMap(Map<String, Object?> m) => Sperrung(
    id: m['id'] as int?,
    ort: SperrungsOrt.ausCode(m['ort'] as String),
    art: SperrungsArt.ausCode(m['art'] as String),
    bahnhofId: m['bahnhof_id'] as int,
    gleisId: m['gleis_id'] as int?,
    nachBahnhofId: m['nach_bahnhof_id'] as int?,
    streckengleis: (m['streckengleis'] as String?) ?? '',
    bemerkung: (m['bemerkung'] as String?) ?? '',
    aktiv: m['aktiv'] == 1,
    erstelltAm: m['erstellt_am'] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(m['erstellt_am'] as int),
  );
}
