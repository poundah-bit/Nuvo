import 'package:material_ui/material_ui.dart';

import '../../data/repository.dart';
import '../../models/models.dart';
import '../uebersicht/uebersicht_daten.dart';
import '../uebersicht/ziffernblock.dart';
import '../widgets/bausteine.dart';
import '../widgets/repo_scope.dart';

/// Kopie eines Gleises mit neuer (oder ohne) Lage im Gleisbild.
Gleis gleisMitLage(Gleis g, GleisSpalte? spalte, int? zeile) => Gleis(
  id: g.id,
  bahnhofId: g.bahnhofId,
  nummer: g.nummer,
  bemerkung: g.bemerkung,
  spalte: spalte,
  zeile: zeile,
);

/// Raster-Editor: Gleisbild eines Bahnhofs selbst zusammenstellen
/// (3 Spalten × 14 Zeilen).
class GleisbildEditor extends StatelessWidget {
  const GleisbildEditor({super.key, required this.bahnhofId});

  final int bahnhofId;

  @override
  Widget build(BuildContext context) {
    return RepoDaten<(Bahnhof?, List<Gleis>)>(
      schluessel: bahnhofId,
      laden: (repo) async =>
          (await repo.bahnhof(bahnhofId), await repo.gleise(bahnhofId)),
      builder: (context, d) {
        final (bahnhof, gleise) = d;
        if (bahnhof == null) {
          return const Scaffold(
            body: Center(child: Text('Bahnhof nicht gefunden')),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text('Gleisbild ${bahnhof.kurzname} bearbeiten'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.check),
                  label: const Text('Fertig'),
                ),
              ),
            ],
          ),
          body: _Raster(bahnhof: bahnhof, gleise: gleise),
        );
      },
    );
  }
}

class _Raster extends StatelessWidget {
  const _Raster({required this.bahnhof, required this.gleise});

  final Bahnhof bahnhof;
  final List<Gleis> gleise;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ohneLage = [
      for (final g in gleise)
        if (!g.hatLage) g,
    ];
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Leeres Feld antippen und Gleisnummer eingeben. Gleise kurz '
              'festhalten und an eine andere Stelle ziehen. Ein Gleis '
              'antippen, um es zu entfernen.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const SizedBox(width: 40),
                for (final s in GleisSpalte.values)
                  Expanded(
                    flex: spaltenFlex(s),
                    child: Center(
                      child: Text(s.label, style: theme.textTheme.labelLarge),
                    ),
                  ),
              ],
            ),
            for (var z = 0; z < Gleis.zeilenMax; z++)
              Row(
                children: [
                  SizedBox(
                    width: 40,
                    child: Text(
                      '${z + 1}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  for (final s in GleisSpalte.values)
                    Expanded(
                      flex: spaltenFlex(s),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: _zelle(context, s, z),
                      ),
                    ),
                ],
              ),
            if (ohneLage.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Gleise ohne Lage (ins Raster ziehen):',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final g in ohneLage)
                    SizedBox(width: 96, child: _ziehbar(context, g)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _zelle(BuildContext context, GleisSpalte s, int z) {
    final belegt = gleisImRaster(gleise, s, z);
    final schema = Theme.of(context).colorScheme;
    return DragTarget<Gleis>(
      onWillAcceptWithDetails: (d) => d.data.id != belegt?.id,
      onAcceptWithDetails: (d) => _lege(context, d.data, s, z, belegt),
      builder: (context, kandidaten, _) {
        final aktiv = kandidaten.isNotEmpty;
        if (belegt != null) {
          return _ziehbar(context, belegt, hervorheben: aktiv);
        }
        return Material(
          color: aktiv
              ? schema.primary.withValues(alpha: 0.18)
              : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(
              color: aktiv ? schema.primary : schema.outlineVariant,
              width: aktiv ? 2.5 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () => _neu(context, s, z),
            child: SizedBox(
              height: 52,
              child: Center(child: Icon(Icons.add, color: schema.outline)),
            ),
          ),
        );
      },
    );
  }

  Widget _kachel(BuildContext context, Gleis g, {bool hervorheben = false}) {
    final schema = Theme.of(context).colorScheme;
    return Material(
      color: schema.secondaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(
          color: hervorheben ? schema.primary : schema.outline,
          width: hervorheben ? 2.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () => _optionen(context, g),
        child: SizedBox(
          height: 52,
          child: Center(
            child: Text(
              '${g.nummer}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                fontFamily: 'monospace',
                color: schema.onSecondaryContainer,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ziehbar(BuildContext context, Gleis g, {bool hervorheben = false}) {
    final kachel = _kachel(context, g, hervorheben: hervorheben);
    return LongPressDraggable<Gleis>(
      data: g,
      delay: const Duration(milliseconds: 300),
      hapticFeedbackOnStart: true,
      feedback: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: 100,
          height: 52,
          child: Center(
            child: Text(
              '${g.nummer}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: kachel),
      child: kachel,
    );
  }

  /// Legt [gleis] an die Stelle ([s], [z]). Liegt dort schon ein Gleis,
  /// tauschen beide den Platz.
  Future<void> _lege(
    BuildContext context,
    Gleis gleis,
    GleisSpalte s,
    int z,
    Gleis? belegt,
  ) async {
    final repo = RepoScope.of(context);
    await mitFehlerMeldung(context, () async {
      if (belegt != null) {
        await repo.speichereGleis(gleisMitLage(belegt, null, null));
      }
      await repo.speichereGleis(gleisMitLage(gleis, s, z));
      if (belegt != null && gleis.hatLage) {
        await repo.speichereGleis(
          gleisMitLage(belegt, gleis.spalte, gleis.zeile),
        );
      }
    });
  }

  Future<void> _neu(BuildContext context, GleisSpalte s, int z) async {
    final repo = RepoScope.of(context);
    final nummer = await zeigeZiffernDialog(
      context,
      titel: 'Gleisnummer (${s.label}, Zeile ${z + 1})',
    );
    if (nummer == null || !context.mounted) return;
    Gleis? vorhanden;
    for (final g in gleise) {
      if (g.nummer == nummer) vorhanden = g;
    }
    final neu = vorhanden != null
        ? gleisMitLage(vorhanden, s, z)
        : Gleis(bahnhofId: bahnhof.id!, nummer: nummer, spalte: s, zeile: z);
    await mitFehlerMeldung(context, () => repo.speichereGleis(neu));
  }

  Future<void> _optionen(BuildContext context, Gleis g) async {
    final repo = RepoScope.of(context);
    final wahl = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                'Gleis ${g.nummer}',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            if (g.hatLage)
              ListTile(
                leading: const Icon(Icons.open_with),
                title: const Text('Aus dem Gleisbild nehmen'),
                subtitle: const Text('Das Gleis bleibt im Bahnhof erhalten'),
                onTap: () => Navigator.pop(ctx, 'raus'),
              ),
            ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: Theme.of(ctx).colorScheme.error,
              ),
              title: const Text('Gleis löschen'),
              onTap: () => Navigator.pop(ctx, 'loeschen'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted || wahl == null) return;
    if (wahl == 'raus') {
      await mitFehlerMeldung(
        context,
        () => repo.speichereGleis(gleisMitLage(g, null, null)),
      );
      return;
    }
    if (!await bestaetigeLoeschen(context, 'Gleis ${g.nummer}')) return;
    if (!context.mounted) return;
    await mitFehlerMeldung(context, () => _loesche(repo, g));
  }

  Future<void> _loesche(ZugInfoRepository repo, Gleis g) =>
      repo.loescheGleis(g.id!);
}
