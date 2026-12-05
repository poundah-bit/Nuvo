import 'package:material_ui/material_ui.dart';

import '../../data/repository.dart';
import '../../models/models.dart';
import '../gleisbild/gleisbild_editor.dart';
import '../sperrungen/sperrung_formular.dart';
import '../sperrungen/sperrung_karte.dart';
import '../widgets/bausteine.dart';
import '../widgets/repo_scope.dart';
import 'bahnhof_formular.dart';

class _BahnhofDaten {
  _BahnhofDaten(
    this.bahnhof,
    this.gleise,
    this.sperrungen,
    this.halte,
    this.alleBahnhoefe,
    this.alleGleise,
  );
  final Bahnhof? bahnhof;
  final List<Gleis> gleise;
  final List<Sperrung> sperrungen;
  final List<(Zug, Halt)> halte;
  final Map<int, Bahnhof> alleBahnhoefe;
  final Map<int, Gleis> alleGleise;
}

Future<_BahnhofDaten> _lade(ZugInfoRepository repo, int id) async {
  final b = await repo.bahnhof(id);
  if (b == null) return _BahnhofDaten(null, [], [], [], {}, {});
  return _BahnhofDaten(
    b,
    await repo.gleise(id),
    await repo.sperrungen(nurAktive: true, bahnhofId: id),
    await repo.halteAmBahnhof(id),
    {for (final x in await repo.bahnhoefe()) x.id!: x},
    await repo.gleiseNachId(),
  );
}

/// Details eines Bahnhofs: Infos, Gleise, aktive Sperrungen und Züge.
class BahnhofDetail extends StatelessWidget {
  const BahnhofDetail({super.key, required this.bahnhofId, this.onGeloescht});

  final int bahnhofId;
  final VoidCallback? onGeloescht;

  @override
  Widget build(BuildContext context) {
    return RepoDaten<_BahnhofDaten>(
      schluessel: bahnhofId,
      laden: (repo) => _lade(repo, bahnhofId),
      builder: (context, d) {
        final b = d.bahnhof;
        if (b == null) return const LeerHinweis('Bahnhof nicht gefunden');
        return _BahnhofAnsicht(d: d, b: b, onGeloescht: onGeloescht);
      },
    );
  }
}

class _BahnhofAnsicht extends StatelessWidget {
  const _BahnhofAnsicht({required this.d, required this.b, this.onGeloescht});

  final _BahnhofDaten d;
  final Bahnhof b;
  final VoidCallback? onGeloescht;

  Future<void> _loeschen(BuildContext context) async {
    final repo = RepoScope.of(context);
    final ok = await bestaetigeLoeschen(
      context,
      'Bahnhof ${b.anzeigename} mit allen Gleisen, Halten und Sperrungen',
    );
    if (!ok) return;
    await repo.loescheBahnhof(b.id!);
    onGeloescht?.call();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final schema = Theme.of(context).colorScheme;
    final repo = RepoScope.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                b.anzeigename,
                style: text.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'Gleisbild bearbeiten',
              iconSize: 28,
              onPressed: () => oeffneFormular<void>(
                context,
                GleisbildEditor(bahnhofId: b.id!),
              ),
              icon: const Icon(Icons.grid_view),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Bearbeiten',
              iconSize: 28,
              onPressed: () =>
                  oeffneFormular<int>(context, BahnhofFormular(bahnhof: b)),
              icon: const Icon(Icons.edit),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: 'Löschen',
              iconSize: 28,
              onPressed: () => _loeschen(context),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        if (b.besonderheiten.isNotEmpty) ...[
          const SizedBox(height: 16),
          Card(
            color: schema.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber, color: schema.onErrorContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      b.besonderheiten,
                      style: text.bodyLarge?.copyWith(
                        color: schema.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (b.infos.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(b.infos, style: text.bodyLarge),
        ],
        Abschnitt(
          'Gleise',
          aktion: FilledButton.icon(
            onPressed: () => zeigeGleisDialog(context, bahnhofId: b.id!),
            icon: const Icon(Icons.add),
            label: const Text('Gleis'),
          ),
        ),
        if (d.gleise.isEmpty)
          const Text('Noch keine Gleise angelegt.')
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final g in d.gleise)
                InputChip(
                  label: Text(
                    g.bemerkung.isEmpty
                        ? '${g.nummer}'
                        : '${g.nummer} · ${g.bemerkung}',
                    style: const TextStyle(fontSize: 18),
                  ),
                  avatar: d.sperrungen.any((s) => s.gleisId == g.id)
                      ? Icon(Icons.block, color: schema.error)
                      : null,
                  padding: const EdgeInsets.all(8),
                  onPressed: () =>
                      zeigeGleisDialog(context, bahnhofId: b.id!, gleis: g),
                  onDeleted: () async {
                    if (await bestaetigeLoeschen(context, 'Gleis ${g.nummer}')) {
                      await repo.loescheGleis(g.id!);
                    }
                  },
                ),
            ],
          ),
        Abschnitt(
          'Aktive Sperrungen',
          aktion: FilledButton.icon(
            onPressed: () => oeffneFormular<int>(
              context,
              SperrungFormular(vorgabeBahnhofId: b.id),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Sperrung'),
          ),
        ),
        if (d.sperrungen.isEmpty)
          const Text('Keine aktiven Sperrungen.')
        else
          for (final s in d.sperrungen)
            SperrungKarte(
              sperrung: s,
              bahnhoefe: d.alleBahnhoefe,
              gleise: d.alleGleise,
            ),
        const Abschnitt('Züge an diesem Bahnhof'),
        if (d.halte.isEmpty)
          const Text('Keine Züge mit Halt oder Durchfahrt erfasst.')
        else
          for (final (zug, halt) in d.halte)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(
                  [
                    zug.anzeige,
                    if (halt.gleisId != null &&
                        d.alleGleise[halt.gleisId] != null)
                      'Gl. ${d.alleGleise[halt.gleisId]!.nummer}',
                  ].join(' · '),
                  style: text.titleMedium,
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final t in halt.taetigkeiten) Marke(t),
                      if (halt.neueZugnummer != null)
                        Marke(
                          'wird Zug ${halt.neueZugnummer}',
                          farbe: schema.primaryContainer,
                        ),
                      for (final bes in zug.besonderheiten)
                        Marke(
                          bes.label,
                          farbe: farbeFuer(bes),
                          roterRahmen: bes.wichtig,
                        ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
