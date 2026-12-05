import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../widgets/bausteine.dart';
import '../widgets/repo_scope.dart';

String _datum(DateTime d) {
  String zwei(int n) => n.toString().padLeft(2, '0');
  return '${zwei(d.day)}.${zwei(d.month)}.${d.year} ${zwei(d.hour)}:${zwei(d.minute)}';
}

/// Frühere Datenstände dieses Geräts (nur lesen). Bei einer Übergabe wird
/// der alte Stand hier abgelegt, damit z. B. Notizen nicht verloren gehen.
class ArchivSeite extends StatelessWidget {
  const ArchivSeite({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Archiv')),
      body: RepoDaten<List<ArchivEintrag>>(
        laden: (repo) => repo.archiv(),
        builder: (context, eintraege) {
          if (eintraege.isEmpty) {
            return const LeerHinweis(
              'Noch keine archivierten Datenstände.\n'
              'Bei einer Übergabe wird der alte Stand hier abgelegt\n'
              'und nach 30 Tagen automatisch gelöscht.',
              icon: Icons.inventory_2_outlined,
            );
          }
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Archivierte Stände werden nach 30 Tagen automatisch '
                      'gelöscht.',
                    ),
                  ),
                  for (final e in eintraege) _ArchivKarte(eintrag: e),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ArchivKarte extends StatelessWidget {
  const _ArchivKarte({required this.eintrag});

  final ArchivEintrag eintrag;

  @override
  Widget build(BuildContext context) {
    final d = eintrag.daten;
    final bahnhoefe = (d.tabellen['bahnhof'] ?? const [])
        .map(Bahnhof.fromMap)
        .toList();
    final zuege = (d.tabellen['zug'] ?? const []).map(Zug.fromMap).toList();
    final halte = (d.tabellen['halt'] ?? const []).map(Halt.fromMap).toList();
    final namen = {for (final b in bahnhoefe) b.id: b.kurzname};
    final notizen = (d.tabellen['notiz'] ?? const [])
        .map(Notiz.fromMap)
        .toList()
      ..sort((a, b) => b.erstelltAm.compareTo(a.erstelltAm));
    final zugNummern = {for (final z in zuege) z.id: z.nummer};
    final text = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        title: Text(
          '${eintrag.anlass} · ${_datum(eintrag.erstelltAm)}',
          style: text.titleMedium,
        ),
        subtitle: Text(
          '${zuege.length} Züge, ${bahnhoefe.length} Bahnhöfe, '
          '${d.anzahl('sperrung')} Sperrungen, ${notizen.length} Notizen',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (notizen.isNotEmpty) const Abschnitt('Notizen'),
          for (final n in notizen)
            ListTile(
              title: Text(
                [
                  _datum(n.geaendertAm),
                  switch (n.bezug) {
                    NotizBezug.zug => 'Zug ${zugNummern[n.bezugId] ?? '?'}',
                    NotizBezug.bahnhof => namen[n.bezugId] ?? 'Bahnhof',
                    NotizBezug.allgemein => 'Allgemein',
                  },
                ].join(' · '),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (n.text.isNotEmpty) Text(n.text),
                  if (n.bild != null && n.bild!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: ColoredBox(
                        color: Colors.white,
                        child: Image.memory(n.bild!, height: 160),
                      ),
                    ),
                ],
              ),
            ),
          const Abschnitt('Bahnhöfe'),
          for (final b in bahnhoefe)
            ListTile(
              title: Text(b.anzeigename),
              subtitle: Text(
                [b.besonderheiten, b.infos].where((t) => t.isNotEmpty).join('\n'),
              ),
            ),
          const Abschnitt('Züge'),
          for (final z in zuege)
            ListTile(
              title: Text('Zug ${z.nummer}'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (z.besonderheiten.isNotEmpty)
                    BesonderheitenMarken(z.besonderheiten),
                  if (z.bemerkung.isNotEmpty) Text(z.bemerkung),
                  for (final h in halte.where((h) => h.zugId == z.id))
                    Text(
                      '${namen[h.bahnhofId] ?? '?'}: ${h.taetigkeiten.join(', ')}'
                      '${h.neueZugnummer == null ? '' : ' → ${h.neueZugnummer}'}'
                      '${h.bemerkung.isEmpty ? '' : ' · ${h.bemerkung}'}',
                    ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () async {
                final repo = RepoScope.of(context);
                if (await bestaetigeLoeschen(context, 'Diesen Archiv-Stand')) {
                  await repo.loescheArchivEintrag(eintrag.id);
                }
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Archiv-Stand löschen'),
            ),
          ),
        ],
      ),
    );
  }
}
