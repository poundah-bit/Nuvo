import 'dart:convert';

/// Ein kompletter Datenstand (alle Bahnhöfe, Gleise, Züge, Halte,
/// Sperrungen) als Tabellenzeilen.
///
/// Wird für die Dienstübergabe verschickt und als Archiv gespeichert, bevor
/// ein empfangener Stand die eigenen Daten ersetzt.
class Datenstand {
  const Datenstand({
    required this.erstelltAm,
    required this.tabellen,
    this.formatVersion = aktuellesFormat,
  });

  static const int aktuellesFormat = 1;

  final int formatVersion;
  final DateTime erstelltAm;

  /// Tabellenname → Zeilen (Spaltenname → Wert), Ids bleiben erhalten.
  final Map<String, List<Map<String, Object?>>> tabellen;

  int anzahl(String tabelle) => tabellen[tabelle]?.length ?? 0;

  Map<String, Object?> toJson() => {
    'format': formatVersion,
    'erstellt_am': erstelltAm.millisecondsSinceEpoch,
    'tabellen': tabellen,
  };

  factory Datenstand.fromJson(Map<String, Object?> json) {
    final format = json['format'] as int? ?? 0;
    if (format < 1 || format > aktuellesFormat) {
      throw FormatException('Unbekanntes Datenformat $format');
    }
    final roh = (json['tabellen'] as Map?) ?? const {};
    return Datenstand(
      formatVersion: format,
      erstelltAm: DateTime.fromMillisecondsSinceEpoch(
        json['erstellt_am'] as int,
      ),
      tabellen: {
        for (final e in roh.entries)
          e.key as String: [
            for (final zeile in e.value as List)
              Map<String, Object?>.from(zeile as Map),
          ],
      },
    );
  }

  String kodiere() => jsonEncode(toJson());

  static Datenstand dekodiere(String text) =>
      Datenstand.fromJson(jsonDecode(text) as Map<String, Object?>);
}

/// Ein archivierter früherer Datenstand dieses Geräts.
class ArchivEintrag {
  const ArchivEintrag({
    required this.id,
    required this.erstelltAm,
    required this.anlass,
    required this.daten,
  });

  final int id;
  final DateTime erstelltAm;

  /// Warum archiviert wurde, z. B. "Vor Übergabe".
  final String anlass;
  final Datenstand daten;
}
