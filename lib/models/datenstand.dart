import 'dart:convert';
import 'dart:typed_data';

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

  /// Binärdaten (z. B. Notizbilder) werden als `{"b64": "..."}` abgelegt.
  Map<String, Object?> toJson() => {
    'format': formatVersion,
    'erstellt_am': erstelltAm.millisecondsSinceEpoch,
    'tabellen': {
      for (final e in tabellen.entries)
        e.key: [
          for (final zeile in e.value)
            {
              for (final f in zeile.entries)
                f.key: f.value is Uint8List
                    ? {'b64': base64Encode(f.value as Uint8List)}
                    : f.value,
            },
        ],
    },
  };

  static Object? _wert(Object? v) {
    if (v is Map && v.length == 1 && v['b64'] is String) {
      return base64Decode(v['b64'] as String);
    }
    return v;
  }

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
              {
                for (final f in (zeile as Map).entries)
                  f.key as String: _wert(f.value),
              },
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
