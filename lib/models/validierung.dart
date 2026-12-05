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

  /// Bahnhöfe je Arbeitsplatz (Vorgabe Rocco: bis zu 5).
  static const int bahnhoefeMax = 5;

  /// Betriebsstellen-Kürzel: 2 bis 4 Großbuchstaben, optional Bindestrich
  /// und eine Ziffer, z. B. DG, BHG, BHWX-1.
  static final RegExp kuerzelMuster = RegExp(r'^[A-ZÄÖÜ]{2,4}(-[0-9])?$');

  static bool istGueltigesKuerzel(String k) => kuerzelMuster.hasMatch(k);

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

  /// Kürzel ist optional; wenn gesetzt, muss es dem Muster entsprechen.
  static String? kuerzel(String? wert) {
    final k = (wert ?? '').trim().toUpperCase();
    if (k.isEmpty) return null;
    return Grenzen.istGueltigesKuerzel(k)
        ? null
        : '2–4 Buchstaben, optional -Ziffer (z. B. DG, BHWX-1)';
  }

  /// Uhrzeit als "1430" oder "14:30"; leer ist erlaubt.
  static String? uhrzeit(String? wert) {
    if (wert == null || wert.trim().isEmpty) return null;
    return Uhrzeit.parse(wert) == null ? 'Uhrzeit als HHMM, z. B. 1430' : null;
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

/// Uhrzeiten werden als Minuten seit Mitternacht gespeichert.
class Uhrzeit {
  Uhrzeit._();

  /// Liest "1430", "930", "14:30" oder "9:30". Null bei ungültiger Eingabe.
  static int? parse(String text) {
    final t = text.trim().replaceAll(':', '');
    if (t.length < 3 || t.length > 4 || int.tryParse(t) == null) return null;
    final h = int.parse(t.substring(0, t.length - 2));
    final m = int.parse(t.substring(t.length - 2));
    if (h > 23 || m > 59) return null;
    return h * 60 + m;
  }

  /// 870 → "14:30".
  static String format(int minuten) {
    final h = (minuten ~/ 60).toString().padLeft(2, '0');
    final m = (minuten % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Für Anzeigen: geschätzte Zeiten mit "ca.".
  static String anzeige(int minuten, {bool geschaetzt = false}) =>
      geschaetzt ? 'ca. ${format(minuten)}' : format(minuten);
}
