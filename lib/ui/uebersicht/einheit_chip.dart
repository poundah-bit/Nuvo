import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';

/// Farbe einer Zugkarte: blau Durchfahrt, gelb Halt mit Tätigkeit,
/// grau Rangierabteilung und Wagen.
enum EinheitStil { durchfahrt, taetigkeit, neutral, grau }

EinheitStil stilFuer(Zug zug, Halt? halt) {
  if (zug.art != Einheitsart.zug) return EinheitStil.grau;
  if (halt == null) return EinheitStil.neutral;
  if (halt.durchfahrt) return EinheitStil.durchfahrt;
  if (halt.lokwechsel || halt.personalwechsel || halt.pause) {
    return EinheitStil.taetigkeit;
  }
  return EinheitStil.neutral;
}

Color farbeFuerStil(EinheitStil stil, ColorScheme schema) => switch (stil) {
  EinheitStil.durchfahrt => Colors.lightBlue.shade200,
  EinheitStil.taetigkeit => Colors.amber.shade300,
  EinheitStil.neutral => Colors.teal.shade100,
  EinheitStil.grau => Colors.blueGrey.shade200,
};

/// Kurzer Text auf der Zugkarte, z. B. "Lz 47112 →XPWG", "Rf 3 ←", "Wg 6".
String chipText(Zug zug) {
  if (zug.art != Einheitsart.wagen) return zug.anzeige;
  if (zug.wagenAnzahl != null) return 'Wg ${zug.wagenAnzahl}';
  if (zug.laengeMeter != null) return 'Wg ${zug.laengeMeter} m';
  return 'Wg';
}

/// Zusatzinfo beim Überfahren mit dem Stift: frühere Nummern, künftige
/// Nummern, Tätigkeit, Bemerkung (z. B. "aus Z47508").
String hinweisText(Zug zug, Halt? halt, Map<int, String> kuerzel) {
  return [
    zug.anzeige,
    if (zug.warText.isNotEmpty) zug.warText,
    for (final w in zug.wird)
      'wird ${zug.art.code} ${w.nummer} ab ${kuerzel[w.bahnhofId] ?? '?'}',
    if (halt != null) halt.taetigkeiten.join(', '),
    if (zug.wagenText.isNotEmpty) zug.wagenText,
    if (zug.besonderheiten.isNotEmpty)
      (zug.besonderheiten.toList()..sort((a, b) => a.index - b.index))
          .map((b) => b.label)
          .join(', '),
    if (zug.bemerkung.isNotEmpty) zug.bemerkung,
  ].join('\n');
}

class EinheitChip extends StatelessWidget {
  const EinheitChip({
    super.key,
    required this.zug,
    this.halt,
    this.ausgewaehlt = false,
  });

  final Zug zug;
  final Halt? halt;
  final bool ausgewaehlt;

  @override
  Widget build(BuildContext context) {
    final schema = Theme.of(context).colorScheme;
    final farbe = farbeFuerStil(stilFuer(zug, halt), schema);
    final wichtig = zug.besonderheiten.any((b) => b.wichtig);
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: farbe,
        borderRadius: BorderRadius.circular(6),
        border: wichtig
            ? Border.all(color: Colors.red.shade700, width: 3)
            : ausgewaehlt
            ? Border.all(color: schema.primary, width: 3)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              chipText(zug),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                fontFamily: 'monospace',
                color: Colors.black87,
              ),
            ),
          ),
          if (zug.wird.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Icon(Icons.swap_horiz, size: 18, color: Colors.black87),
            ),
          if (zug.wagennummer.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Icon(Icons.warning_amber, size: 18, color: Colors.black87),
            ),
        ],
      ),
    );
  }
}

/// Zugkarte, die man antippen (Details) oder nach kurzem Festhalten auf ein
/// anderes Gleis ziehen kann. Die Zusatzinfo erscheint beim Überfahren mit
/// dem Stift (Tooltip).
class ZiehbareEinheit extends StatelessWidget {
  const ZiehbareEinheit({
    super.key,
    required this.zug,
    required this.hinweis,
    required this.onTap,
    this.halt,
    this.ausgewaehlt = false,
  });

  final Zug zug;
  final Halt? halt;
  final String hinweis;
  final VoidCallback onTap;
  final bool ausgewaehlt;

  @override
  Widget build(BuildContext context) {
    final chip = EinheitChip(zug: zug, halt: halt, ausgewaehlt: ausgewaehlt);
    return Tooltip(
      message: hinweis,
      waitDuration: const Duration(milliseconds: 250),
      textStyle: const TextStyle(fontSize: 16, color: Colors.white),
      child: LongPressDraggable<int>(
        data: zug.id!,
        delay: const Duration(milliseconds: 300),
        hapticFeedbackOnStart: true,
        feedback: Material(
          color: Colors.transparent,
          elevation: 6,
          child: EinheitChip(zug: zug, halt: halt),
        ),
        childWhenDragging: Opacity(opacity: 0.3, child: chip),
        child: GestureDetector(onTap: onTap, child: chip),
      ),
    );
  }
}
