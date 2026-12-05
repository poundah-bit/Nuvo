import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../widgets/bausteine.dart';
import '../widgets/repo_scope.dart';
import '../zuege/halt_formular.dart';
import '../zuege/zug_formular.dart';

class _PanelDaten {
  const _PanelDaten(this.zug, this.halte, this.bahnhoefe, this.gleise);

  final Zug? zug;
  final List<Halt> halte;
  final Map<int, Bahnhof> bahnhoefe;
  final Map<int, Gleis> gleise;
}

String _datum(DateTime d) {
  String zwei(int n) => n.toString().padLeft(2, '0');
  return '${zwei(d.day)}.${zwei(d.month)}.${d.year} ${zwei(d.hour)}:${zwei(d.minute)}';
}

/// Detailbereich rechts für einen Zug, eine Rangierabteilung oder Wagen.
class EinheitPanel extends StatelessWidget {
  const EinheitPanel({
    super.key,
    required this.zugId,
    required this.onSchliessen,
  });

  final int zugId;
  final VoidCallback onSchliessen;

  @override
  Widget build(BuildContext context) {
    return RepoDaten<_PanelDaten>(
      schluessel: zugId,
      laden: (repo) async {
        final zug = await repo.zug(zugId);
        return _PanelDaten(
          zug,
          zug == null ? const [] : await repo.halte(zugId),
          {for (final b in await repo.bahnhoefe()) b.id!: b},
          await repo.gleiseNachId(),
        );
      },
      builder: (context, d) {
        final zug = d.zug;
        if (zug == null) {
          return Center(
            child: TextButton(
              onPressed: onSchliessen,
              child: const Text('Eintrag nicht mehr vorhanden – schließen'),
            ),
          );
        }
        return _Inhalt(daten: d, zug: zug, onSchliessen: onSchliessen);
      },
    );
  }
}

class _Inhalt extends StatelessWidget {
  const _Inhalt({
    required this.daten,
    required this.zug,
    required this.onSchliessen,
  });

  final _PanelDaten daten;
  final Zug zug;
  final VoidCallback onSchliessen;

  String _kurz(int bahnhofId) => daten.bahnhoefe[bahnhofId]?.kurzname ?? '?';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final repo = RepoScope.of(context);
    final gleis = zug.gleisId == null ? null : daten.gleise[zug.gleisId];
    final bahnhof = gleis == null ? null : daten.bahnhoefe[gleis.bahnhofId];
    Halt? halt;
    if (bahnhof != null) {
      for (final h in daten.halte) {
        if (h.bahnhofId == bahnhof.id) {
          halt = h;
          break;
        }
      }
    }
    final ueberschrift = theme.textTheme.titleSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                zug.anzeige,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFamily: 'monospace',
                ),
              ),
            ),
            IconButton(
              tooltip: 'Schließen',
              iconSize: 28,
              icon: const Icon(Icons.close),
              onPressed: onSchliessen,
            ),
          ],
        ),
        Text(
          gleis == null
              ? 'Steht auf keinem Gleis'
              : '${bahnhof?.kurzname ?? ''} Gleis ${gleis.nummer}',
          style: theme.textTheme.titleMedium,
        ),
        if (zug.warText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              zug.warText,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        for (final w in zug.wird)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'wird ${zug.art.code} ${w.nummer} ab ${_kurz(w.bahnhofId)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        if (zug.wagenText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(zug.wagenText, style: theme.textTheme.bodyMedium),
          ),
        if (zug.abgestelltAm != null)
          Text(
            'abgestellt am ${_datum(zug.abgestelltAm!)}',
            style: theme.textTheme.bodyMedium,
          ),
        if (zug.bemerkung.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(zug.bemerkung, style: theme.textTheme.bodyMedium),
          ),
        const SizedBox(height: 12),
        Text('Besonderheiten', style: ueberschrift),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final b in Besonderheit.values)
              FilterChip(
                label: Text(b.label, style: const TextStyle(fontSize: 13)),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                selected: zug.besonderheiten.contains(b),
                side: b.wichtig
                    ? BorderSide(color: Colors.red.shade700, width: 2)
                    : null,
                onSelected: (an) => mitFehlerMeldung(
                  context,
                  () => repo.speichereZug(
                    zug.copyWith(
                      besonderheiten: an
                          ? {...zug.besonderheiten, b}
                          : (zug.besonderheiten.toSet()..remove(b)),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (zug.art == Einheitsart.zug && bahnhof != null) ...[
          const SizedBox(height: 12),
          Text('Halt in ${bahnhof.kurzname}', style: ueberschrift),
          const SizedBox(height: 8),
          if (halt != null)
            Text(
              halt.taetigkeiten.join(', '),
              style: theme.textTheme.titleMedium,
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
            icon: Icon(halt == null ? Icons.add : Icons.edit_outlined),
            label: Text(halt == null ? 'Halt eintragen' : 'Halt bearbeiten'),
            onPressed: () => oeffneFormular<int>(
              context,
              HaltFormular(zug: zug, halt: halt),
            ),
          ),
        ],
        const SizedBox(height: 14),
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          icon: const Icon(Icons.edit),
          label: const Text('Alles bearbeiten'),
          onPressed: () =>
              oeffneFormular<int>(context, ZugFormular(zug: zug)),
        ),
        const SizedBox(height: 8),
        if (zug.gleisId != null)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
            icon: const Icon(Icons.logout),
            label: const Text('Vom Gleis nehmen'),
            onPressed: () =>
                mitFehlerMeldung(context, () => repo.verschiebe(zug.id!, null)),
          ),
        const SizedBox(height: 8),
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: theme.colorScheme.error,
            minimumSize: const Size(0, 38),
          ),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Löschen'),
          onPressed: () async {
            if (!await bestaetigeLoeschen(context, zug.kurz)) return;
            if (!context.mounted) return;
            await mitFehlerMeldung(context, () => repo.loescheZug(zug.id!));
            onSchliessen();
          },
        ),
      ],
    );
  }
}
