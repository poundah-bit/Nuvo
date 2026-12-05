import 'dart:typed_data';

/// Worauf sich eine Notiz bezieht.
enum NotizBezug {
  zug('ZUG'),
  bahnhof('BAHNHOF'),
  allgemein('ALLGEMEIN');

  const NotizBezug(this.code);
  final String code;

  static NotizBezug ausCode(String? code) =>
      values.firstWhere((b) => b.code == code, orElse: () => allgemein);
}

/// Eine Notiz: handschriftlich als Bild ([bild], PNG) und/oder als Text.
///
/// Ist [textErkannt] gesetzt, stammt [text] aus der Handschrifterkennung und
/// nicht von einer Tastatureingabe.
class Notiz {
  const Notiz({
    this.id,
    this.bezug = NotizBezug.allgemein,
    this.bezugId,
    this.text = '',
    this.bild,
    this.textErkannt = false,
    required this.erstelltAm,
    required this.geaendertAm,
  });

  final int? id;
  final NotizBezug bezug;
  final int? bezugId;
  final String text;
  final Uint8List? bild;
  final bool textErkannt;
  final DateTime erstelltAm;
  final DateTime geaendertAm;

  bool get istLeer => text.trim().isEmpty && (bild == null || bild!.isEmpty);

  Map<String, Object?> toMap() => {
    'id': id,
    'bezug_typ': bezug.code,
    'bezug_id': bezugId,
    'text': text,
    'bild': bild,
    'text_erkannt': textErkannt ? 1 : 0,
    'erstellt_am': erstelltAm.millisecondsSinceEpoch,
    'geaendert_am': geaendertAm.millisecondsSinceEpoch,
  };

  factory Notiz.fromMap(Map<String, Object?> m) => Notiz(
    id: m['id'] as int?,
    bezug: NotizBezug.ausCode(m['bezug_typ'] as String?),
    bezugId: m['bezug_id'] as int?,
    text: (m['text'] as String?) ?? '',
    bild: m['bild'] == null ? null : Uint8List.fromList(m['bild'] as List<int>),
    textErkannt: m['text_erkannt'] == 1,
    erstelltAm: DateTime.fromMillisecondsSinceEpoch(m['erstellt_am'] as int),
    geaendertAm: DateTime.fromMillisecondsSinceEpoch(m['geaendert_am'] as int),
  );
}
