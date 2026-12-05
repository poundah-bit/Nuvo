import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../widgets/bausteine.dart';
import 'einheit_chip.dart';
import 'uebersicht_daten.dart';

/// Höhe einer Gleiszeile im Gleisbild.
const double zeilenHoehe = 52;

/// Schematisches Gleisbild eines Bahnhofs mit Belegung und Sperrungen.
class GleisbildKarte extends StatelessWidget {
  const GleisbildKarte({
    super.key,
    required this.bild,
    required this.kuerzel,
    required this.onGleisTipp,
    required this.onEinheitTipp,
    required this.onAblegen,
    required this.onBearbeiten,
    this.ausgewaehlteEinheit,
    this.skala = 1,
  });

  /// Verkleinerung, damit alle Gleisbilder auf einen Blick passen.
  final double skala;

  final BahnhofBild bild;

  /// Bahnhof-Id → Kürzel, für "wird … ab BHG".
  final Map<int, String> kuerzel;
  final void Function(Gleis gleis) onGleisTipp;
  final void Function(Zug zug) onEinheitTipp;
  final void Function(int zugId, Gleis gleis) onAblegen;
  final VoidCallback onBearbeiten;
  final int? ausgewaehlteEinheit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final b = bild.bahnhof;
    final klein = (13 * skala).clamp(10.0, 14.0);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: EdgeInsets.fromLTRB(8 * skala, 2, 2, 8 * skala),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  b.kurzname,
                  style: TextStyle(
                    fontSize: (20 * skala).clamp(12.0, 20.0),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(width: 8 * skala),
                Expanded(
                  child: Text(
                    [
                      if (b.kuerzel.isNotEmpty && b.name.isNotEmpty) b.name,
                      '${bild.gleise.length} Gleise',
                      '${bild.anzahlEintraege} Einträge',
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: klein,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Tooltip(
                  message: 'Gleisbild bearbeiten',
                  child: InkResponse(
                    onTap: onBearbeiten,
                    radius: 20,
                    child: Padding(
                      padding: EdgeInsets.all(8 * skala),
                      child: Icon(
                        Icons.edit_outlined,
                        size: (24 * skala).clamp(16.0, 24.0),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (b.besonderheiten.trim().isNotEmpty)
              Container(
                margin: EdgeInsets.only(right: 6, bottom: 6 * skala),
                padding: EdgeInsets.symmetric(
                  horizontal: 10 * skala,
                  vertical: 4 * skala,
                ),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.25),
                  border: Border.all(color: Colors.amber.shade700),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  b.besonderheiten,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: klein),
                ),
              ),
            if (bild.zeilen == 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 8, 8, 8),
                child: Text(
                  'Noch kein Gleisbild. Mit dem Stift-Symbol oben rechts '
                  'Gleise ins Raster legen.',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            for (var z = 0; z < bild.zeilen; z++)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Row(
                  children: [
                    for (final s in GleisSpalte.values)
                      Expanded(
                        flex: spaltenFlex(s),
                        child: Padding(
                          padding: EdgeInsets.all(3 * skala),
                          child: _zelle(s, z),
                        ),
                      ),
                  ],
                ),
              ),
            if (bild.gleiseOhneLage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8, right: 8),
                child: Text(
                  'Ohne Lage im Gleisbild: '
                  '${bild.gleiseOhneLage.map((g) => g.nummer).join(', ')}',
                  style: TextStyle(fontSize: klein),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _zelle(GleisSpalte s, int z) {
    final g = bild.gleisAn(s, z);
    if (g == null) return SizedBox(height: zeilenHoehe * skala);
    final einheiten = bild.belegung[g.id] ?? const <Zug>[];
    return GleisFeld(
      gleis: g,
      einheiten: einheiten,
      sperrung: bild.sperrungen[g.id],
      halte: bild.halte,
      kuerzel: kuerzel,
      ausgewaehlteEinheit: ausgewaehlteEinheit,
      skala: skala,
      onTap: () => onGleisTipp(g),
      onEinheitTipp: onEinheitTipp,
      onAblegen: (id) => onAblegen(id, g),
    );
  }
}

/// Ein Gleis im Gleisbild: Nummer, Sperrung, Einträge. Nimmt gezogene
/// Einträge an (Drag & Drop).
class GleisFeld extends StatelessWidget {
  const GleisFeld({
    super.key,
    required this.gleis,
    required this.einheiten,
    required this.halte,
    required this.kuerzel,
    required this.onTap,
    required this.onEinheitTipp,
    required this.onAblegen,
    this.sperrung,
    this.ausgewaehlteEinheit,
    this.skala = 1,
  });

  final double skala;
  final Gleis gleis;
  final List<Zug> einheiten;
  final Sperrung? sperrung;
  final Map<int, Halt> halte;
  final Map<int, String> kuerzel;
  final VoidCallback onTap;
  final void Function(Zug zug) onEinheitTipp;
  final void Function(int zugId) onAblegen;
  final int? ausgewaehlteEinheit;

  @override
  Widget build(BuildContext context) {
    return DragTarget<int>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (d) => onAblegen(d.data),
      builder: (context, kandidaten, _) {
        final schema = Theme.of(context).colorScheme;
        final aktiv = kandidaten.isNotEmpty;
        final sp = sperrung;
        final rand = aktiv
            ? schema.primary
            : sp != null
            ? Colors.red.shade400
            : schema.outlineVariant;
        final hintergrund = aktiv
            ? schema.primary.withValues(alpha: 0.18)
            : sp != null
            ? Colors.red.withValues(alpha: 0.18)
            : schema.surfaceContainerHighest.withValues(alpha: 0.5);
        return Material(
          color: hintergrund,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(color: rand, width: aktiv ? 2.5 : 1.2),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: onTap,
            child: SizedBox(
              height: zeilenHoehe * skala,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4 * skala),
                child: Row(
                  children: [
                    SizedBox(
                      width: 38 * skala,
                      child: Text(
                        '${gleis.nummer}',
                        style: TextStyle(
                          fontSize: (16 * skala).clamp(9.0, 16.0),
                          fontWeight: FontWeight.w700,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    if (sp != null)
                      Container(
                        margin: EdgeInsets.only(right: 4 * skala),
                        padding: EdgeInsets.symmetric(horizontal: 4 * skala),
                        decoration: BoxDecoration(
                          color: farbeFuerSperrung(sp.art),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          sp.art.code,
                          style: TextStyle(
                            fontSize: (14 * skala).clamp(9.0, 14.0),
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    Expanded(child: _einheiten()),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _einheiten() {
    if (einheiten.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, c) {
        final platz = math.max(1, (c.maxWidth / (96 * skala)).floor());
        final sichtbar = einheiten.take(platz).toList();
        final rest = einheiten.length - sichtbar.length;
        return Row(
          children: [
            for (final z in sichtbar)
              Flexible(
                child: Padding(
                  padding: EdgeInsets.only(right: 3 * skala),
                  child: ZiehbareEinheit(
                    skala: skala,
                    zug: z,
                    halt: halte[z.id],
                    hinweis: hinweisText(z, halte[z.id], kuerzel),
                    ausgewaehlt: z.id == ausgewaehlteEinheit,
                    onTap: () => onEinheitTipp(z),
                  ),
                ),
              ),
            if (rest > 0)
              Text(
                '+$rest',
                style: TextStyle(
                  fontSize: (15 * skala).clamp(9.0, 15.0),
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        );
      },
    );
  }
}
