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
  });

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
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  b.kurzname,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    [
                      if (b.kuerzel.isNotEmpty && b.name.isNotEmpty) b.name,
                      '${bild.gleise.length} Gleise',
                      '${bild.anzahlEintraege} Einträge',
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Gleisbild bearbeiten',
                  iconSize: 26,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: onBearbeiten,
                ),
              ],
            ),
            if (b.besonderheiten.trim().isNotEmpty)
              Container(
                margin: const EdgeInsets.only(right: 8, bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.25),
                  border: Border.all(color: Colors.amber.shade700),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(b.besonderheiten, style: theme.textTheme.bodyLarge),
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
                padding: const EdgeInsets.only(right: 8),
                child: Row(
                  children: [
                    for (final s in GleisSpalte.values)
                      Expanded(
                        flex: spaltenFlex(s),
                        child: Padding(
                          padding: const EdgeInsets.all(3),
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
                  style: theme.textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _zelle(GleisSpalte s, int z) {
    final g = bild.gleisAn(s, z);
    if (g == null) return const SizedBox(height: zeilenHoehe);
    final einheiten = bild.belegung[g.id] ?? const <Zug>[];
    return GleisFeld(
      gleis: g,
      einheiten: einheiten,
      sperrung: bild.sperrungen[g.id],
      halte: bild.halte,
      kuerzel: kuerzel,
      ausgewaehlteEinheit: ausgewaehlteEinheit,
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
  });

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
              height: zeilenHoehe,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      child: Text(
                        '${gleis.nummer}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    if (sp != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Marke(
                          sp.art.code,
                          farbe: farbeFuerSperrung(sp.art),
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
        final platz = math.max(1, (c.maxWidth / 96).floor());
        final sichtbar = einheiten.take(platz).toList();
        final rest = einheiten.length - sichtbar.length;
        return Row(
          children: [
            for (final z in sichtbar)
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: ZiehbareEinheit(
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
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
          ],
        );
      },
    );
  }
}
