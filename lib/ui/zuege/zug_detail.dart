import 'package:material_ui/material_ui.dart';

import '../../data/repository.dart';
import '../../models/models.dart';
import '../widgets/bausteine.dart';
import '../widgets/repo_scope.dart';
import 'halt_formular.dart';
import 'zug_formular.dart';

class _ZugDaten {
  _ZugDaten(this.zug, this.halte, this.bahnhoefe, this.gleise);
  final Zug? zug;
  final List<Halt> halte;
  final Map<int, Bahnhof> bahnhoefe;
  final Map<int, Gleis> gleise;
}

Future<_ZugDaten> _lade(ZugInfoRepository repo, int zugId) async {
  final zug = await repo.zug(zugId);
  final halte = zug == null ? <Halt>[] : await repo.halte(zugId);
  final bahnhoefe = {for (final b in await repo.bahnhoefe()) b.id!: b};
  return _ZugDaten(zug, halte, bahnhoefe, await repo.gleiseNachId());
}

/// Details eines Zuges mit seinem Laufweg (Halte/Durchfahrten).
class ZugDetail extends StatelessWidget {
  const ZugDetail({super.key, required this.zugId, this.onGeloescht});

  final int zugId;
  final VoidCallback? onGeloescht;

  @override
  Widget build(BuildContext context) {
    return RepoDaten<_ZugDaten>(
      schluessel: zugId,
      laden: (repo) => _lade(repo, zugId),
      builder: (context, d) {
        final zug = d.zug;
        if (zug == null) return const LeerHinweis('Zug nicht gefunden');
        return _ZugAnsicht(daten: d, zug: zug, onGeloescht: onGeloescht);
      },
    );
  }
}

class _ZugAnsicht extends StatelessWidget {
  const _ZugAnsicht({required this.daten, required this.zug, this.onGeloescht});

  final _ZugDaten daten;
  final Zug zug;
  final VoidCallback? onGeloescht;

  Future<void> _loeschen(BuildContext context) async {
    final repo = RepoScope.of(context);
    if (!await bestaetigeLoeschen(context, '${zug.kurz} mit allen Halten')) {
      return;
    }
    await repo.loescheZug(zug.id!);
    onGeloescht?.call();
  }

  /// Vorläufiger Ersatz für Drag & Drop: Gleis aus einer Liste wählen.
  Future<void> _verschieben(BuildContext context) async {
    final repo = RepoScope.of(context);
    final gleise = daten.gleise.values.toList()
      ..sort((a, b) {
        final n = (daten.bahnhoefe[a.bahnhofId]?.kurzname ?? '').compareTo(
          daten.bahnhoefe[b.bahnhofId]?.kurzname ?? '',
        );
        return n != 0 ? n : a.nummer.compareTo(b.nummer);
      });
    final ziel = await showDialog<(int?,)>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('${zug.kurz} stellen auf'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, (null,)),
            child: const Text('– kein Gleis –'),
          ),
          for (final g in gleise)
            SimpleDialogOption(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              onPressed: () => Navigator.pop(context, (g.id,)),
              child: Text(
                '${daten.bahnhoefe[g.bahnhofId]?.kurzname ?? '?'} '
                '· Gleis ${g.nummer}',
                style: const TextStyle(fontSize: 18),
              ),
            ),
        ],
      ),
    );
    if (ziel == null || !context.mounted) return;
    final ergebnis = await mitFehlerMeldung(
      context,
      () => repo.verschiebe(zug.id!, ziel.$1),
    );
    if (ergebnis == null || !context.mounted) return;
    final vorher = ergebnis.vorher;
    final sperrung = ergebnis.sperrung;
    final schema = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          // Gesperrtes Gleis: erlaubt, aber mit deutlichem Warnhinweis.
          backgroundColor: sperrung == null ? null : schema.error,
          duration: Duration(seconds: sperrung == null ? 4 : 8),
          content: Text(
            sperrung == null
                ? '${vorher.kurz} verschoben'
                : 'Achtung: Gleis gesperrt (${sperrung.art.code})! '
                      '${vorher.kurz} trotzdem verschoben.',
          ),
          action: SnackBarAction(
            label: 'Rückgängig',
            onPressed: () => repo.macheRueckgaengig(vorher),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final repo = RepoScope.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                zug.anzeige,
                style: text.displaySmall?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'Auf Gleis stellen / verschieben',
              iconSize: 28,
              onPressed: () => _verschieben(context),
              icon: const Icon(Icons.open_with),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Bearbeiten',
              iconSize: 28,
              onPressed: () => oeffneFormular<int>(context, ZugFormular(zug: zug)),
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
        if (zug.gleisId != null ||
            zug.wird.isNotEmpty ||
            zug.warText.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (daten.gleise[zug.gleisId] case final g?)
                Marke(
                  'steht: ${daten.bahnhoefe[g.bahnhofId]?.kurzname ?? '?'} '
                  'Gl. ${g.nummer}',
                ),
              for (final w in zug.wird)
                Marke(
                  'wird ${zug.art.code} ${w.nummer} ab '
                  '${daten.bahnhoefe[w.bahnhofId]?.kurzname ?? '?'}',
                  farbe: Theme.of(context).colorScheme.primaryContainer,
                ),
              if (zug.warText.isNotEmpty) Text(zug.warText),
            ],
          ),
        ],
        if (zug.besonderheiten.isNotEmpty) ...[
          const SizedBox(height: 12),
          BesonderheitenMarken(zug.besonderheiten),
        ],
        if (zug.bemerkung.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(zug.bemerkung, style: text.bodyLarge),
        ],
        Abschnitt(
          'Laufweg',
          aktion: FilledButton.icon(
            onPressed: () =>
                oeffneFormular<int>(context, HaltFormular(zug: zug)),
            icon: const Icon(Icons.add),
            label: const Text('Halt hinzufügen'),
          ),
        ),
        if (daten.halte.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text('Noch keine Halte oder Durchfahrten erfasst.'),
          )
        else
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: daten.halte.length,
            onReorderItem: (alt, neu) {
              final liste = [...daten.halte];
              final h = liste.removeAt(alt);
              liste.insert(neu, h);
              repo.ordneHalte(liste);
            },
            itemBuilder: (context, i) {
              final h = daten.halte[i];
              return _HaltKarte(
                key: ValueKey(h.id),
                index: i,
                halt: h,
                zug: zug,
                bahnhof: daten.bahnhoefe[h.bahnhofId],
                gleis: h.gleisId == null ? null : daten.gleise[h.gleisId],
              );
            },
          ),
      ],
    );
  }
}

class _HaltKarte extends StatelessWidget {
  const _HaltKarte({
    super.key,
    required this.index,
    required this.halt,
    required this.zug,
    required this.bahnhof,
    required this.gleis,
  });

  final int index;
  final Halt halt;
  final Zug zug;
  final Bahnhof? bahnhof;
  final Gleis? gleis;

  @override
  Widget build(BuildContext context) {
    final schema = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final gesamt = halt.gesamtDauer;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () =>
            oeffneFormular<int>(context, HaltFormular(zug: zug, halt: halt)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
          child: Row(
            children: [
              Icon(
                halt.durchfahrt ? Icons.arrow_forward : Icons.stop_circle,
                color: halt.durchfahrt ? schema.outline : schema.primary,
                size: 32,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [
                        bahnhof?.anzeigename ?? 'Unbekannter Bahnhof',
                        if (gleis != null) 'Gl. ${gleis!.nummer}',
                      ].join(' · '),
                      style: text.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final t in halt.taetigkeiten) Marke(t),
                        if (gesamt != null)
                          Marke('gesamt $gesamt min', farbe: schema.tertiaryContainer),
                        if (halt.neueZugnummer != null)
                          Marke(
                            'wird Zug ${halt.neueZugnummer}',
                            farbe: schema.primaryContainer,
                          ),
                      ],
                    ),
                    if (halt.bemerkung.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(halt.bemerkung, style: text.bodyMedium),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Halt löschen',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final repo = RepoScope.of(context);
                  final name = bahnhof?.kurzname ?? 'Halt';
                  if (await bestaetigeLoeschen(context, 'Halt in $name')) {
                    await repo.loescheHalt(halt.id!);
                  }
                },
              ),
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.drag_handle, size: 28),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
