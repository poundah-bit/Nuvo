/// Gemeinsame Grenzen und Prüfungen für Eingaben.
class Grenzen {
  Grenzen._();

  /// Zugnummern sind bis zu 5-stellig.
  static const int zugnummerMin = 1;
  static const int zugnummerMax = 99999;

  /// Gleisnummern sind bis zu 3-stellig.
  static const int gleisMin = 1;
  static const int gleisMax = 999;

  /// Dauer eines Halts in Minuten.
  static const int dauerMax = 999;

  static bool istGueltigeZugnummer(int? n) =>
      n != null && n >= zugnummerMin && n <= zugnummerMax;

  static bool istGueltigesGleis(int? n) =>
      n != null && n >= gleisMin && n <= gleisMax;

  static bool istGueltigeDauer(int? n) => n == null || (n >= 0 && n <= dauerMax);
}

/// Prüffunktionen, die direkt als `validator` in Formularfeldern passen.
class Pruefe {
  Pruefe._();

  static String? pflicht(String? wert, [String feld = 'Feld']) =>
      (wert == null || wert.trim().isEmpty) ? '$feld darf nicht leer sein' : null;

  static String? zugnummer(String? wert, {bool pflicht = true}) {
    if (wert == null || wert.trim().isEmpty) {
      return pflicht ? 'Zugnummer fehlt' : null;
    }
    final n = int.tryParse(wert.trim());
    if (!Grenzen.istGueltigeZugnummer(n)) {
      return 'Zugnummer: 1 bis 99999';
    }
    return null;
  }

  static String? gleis(String? wert, {bool pflicht = true}) {
    if (wert == null || wert.trim().isEmpty) {
      return pflicht ? 'Gleisnummer fehlt' : null;
    }
    final n = int.tryParse(wert.trim());
    if (!Grenzen.istGueltigesGleis(n)) {
      return 'Gleis: 1 bis 999';
    }
    return null;
  }

  static String? dauer(String? wert) {
    if (wert == null || wert.trim().isEmpty) return null;
    final n = int.tryParse(wert.trim());
    if (n == null || !Grenzen.istGueltigeDauer(n)) {
      return '0 bis 999 Minuten';
    }
    return null;
  }
}
