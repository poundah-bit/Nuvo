/// Besonderheiten, die ein Zug haben kann.
///
/// [code] wird in der Datenbank gespeichert und darf sich nicht mehr ändern.
enum Besonderheit {
  auSend('auSend', 'auSend'),
  kv('KV', 'KV'),
  lueB('LUE_B', 'LÜ B'),
  lueC('LUE_C', 'LÜ C'),
  lueD('LUE_D', 'LÜ D');

  const Besonderheit(this.code, this.label);

  final String code;
  final String label;

  static Besonderheit? ausCode(String code) {
    for (final b in values) {
      if (b.code == code) return b;
    }
    return null;
  }

  /// Speichert eine Menge als kommagetrennten Text, z. B. "KV,LUE_B".
  static String kodiere(Set<Besonderheit> werte) =>
      (werte.toList()..sort((a, b) => a.index.compareTo(b.index)))
          .map((b) => b.code)
          .join(',');

  static Set<Besonderheit> dekodiere(String? text) {
    if (text == null || text.trim().isEmpty) return <Besonderheit>{};
    return text
        .split(',')
        .map((s) => ausCode(s.trim()))
        .whereType<Besonderheit>()
        .toSet();
  }
}

/// Art einer Gleissperrung.
enum SperrungsArt {
  uv('UV'),
  x('X'),
  bgl('BGL'),
  f('F');

  const SperrungsArt(this.code);

  /// Wird gespeichert und angezeigt.
  final String code;

  static SperrungsArt ausCode(String code) =>
      values.firstWhere((a) => a.code == code, orElse: () => SperrungsArt.x);
}

/// Wo eine Sperrung liegt: auf einem Gleis im Bahnhof oder auf der Strecke
/// zwischen zwei Bahnhöfen.
enum SperrungsOrt {
  bahnhofsgleis('BAHNHOFSGLEIS', 'Bahnhofsgleis'),
  strecke('STRECKE', 'Strecke');

  const SperrungsOrt(this.code, this.label);

  final String code;
  final String label;

  static SperrungsOrt ausCode(String code) => values.firstWhere(
    (o) => o.code == code,
    orElse: () => SperrungsOrt.bahnhofsgleis,
  );
}
