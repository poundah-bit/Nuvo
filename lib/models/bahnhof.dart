/// Ein Bahnhof mit Namen, allgemeinen Infos und aktuellen Besonderheiten.
class Bahnhof {
  const Bahnhof({
    this.id,
    required this.name,
    this.kuerzel = '',
    this.infos = '',
    this.besonderheiten = '',
  });

  final int? id;
  final String name;

  /// Optionales Betriebsstellenkürzel (z. B. Ril 100). Annahme: freier Text.
  final String kuerzel;
  final String infos;

  /// Aktuelle Besonderheiten am Bahnhof (freier Text).
  final String besonderheiten;

  String get anzeigename => kuerzel.isEmpty ? name : '$name ($kuerzel)';

  Bahnhof copyWith({
    int? id,
    String? name,
    String? kuerzel,
    String? infos,
    String? besonderheiten,
  }) => Bahnhof(
    id: id ?? this.id,
    name: name ?? this.name,
    kuerzel: kuerzel ?? this.kuerzel,
    infos: infos ?? this.infos,
    besonderheiten: besonderheiten ?? this.besonderheiten,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'kuerzel': kuerzel,
    'infos': infos,
    'besonderheiten': besonderheiten,
  };

  factory Bahnhof.fromMap(Map<String, Object?> m) => Bahnhof(
    id: m['id'] as int?,
    name: m['name'] as String,
    kuerzel: (m['kuerzel'] as String?) ?? '',
    infos: (m['infos'] as String?) ?? '',
    besonderheiten: (m['besonderheiten'] as String?) ?? '',
  );
}

/// Ein Gleis in einem Bahnhof. Gleisnummern sind bis zu 3-stellig.
class Gleis {
  const Gleis({
    this.id,
    required this.bahnhofId,
    required this.nummer,
    this.bemerkung = '',
  });

  final int? id;
  final int bahnhofId;
  final int nummer;
  final String bemerkung;

  Gleis copyWith({int? id, int? bahnhofId, int? nummer, String? bemerkung}) =>
      Gleis(
        id: id ?? this.id,
        bahnhofId: bahnhofId ?? this.bahnhofId,
        nummer: nummer ?? this.nummer,
        bemerkung: bemerkung ?? this.bemerkung,
      );

  Map<String, Object?> toMap() => {
    'id': id,
    'bahnhof_id': bahnhofId,
    'nummer': nummer,
    'bemerkung': bemerkung,
  };

  factory Gleis.fromMap(Map<String, Object?> m) => Gleis(
    id: m['id'] as int?,
    bahnhofId: m['bahnhof_id'] as int,
    nummer: m['nummer'] as int,
    bemerkung: (m['bemerkung'] as String?) ?? '',
  );
}
