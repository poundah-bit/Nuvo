import 'package:material_ui/material_ui.dart';

import '../../data/repository.dart';
import '../../models/models.dart';
import '../widgets/bausteine.dart';
import '../widgets/repo_scope.dart';
import 'zug_detail.dart';
import 'zug_formular.dart';

/// Liste aller Züge, Rangierabteilungen und Wagen mit Suche nach Nummer.
class ZuegeSeite extends StatefulWidget {
  const ZuegeSeite({super.key});

  @override
  State<ZuegeSeite> createState() => _ZuegeSeiteState();
}

class _ZuegeSeiteState extends State<ZuegeSeite> {
  final _suche = TextEditingController();
  int? _auswahl;

  @override
  void dispose() {
    _suche.dispose();
    super.dispose();
  }

  void _oeffne(Zug zug) {
    if (istBreit(context)) {
      setState(() => _auswahl = zug.id);
    } else {
      zeigeDetailSeite(
        context,
        zug.anzeige,
        (context, schliessen) =>
            ZugDetail(zugId: zug.id!, onGeloescht: schliessen),
      );
    }
  }

  Future<void> _neu() async {
    final id = await oeffneFormular<int>(context, const ZugFormular());
    if (id == null || !mounted) return;
    if (istBreit(context)) setState(() => _auswahl = id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Züge')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _neu,
        icon: const Icon(Icons.add),
        label: const Text('Neu anlegen'),
      ),
      body: ListeUndDetail(
        liste: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: ZahlFeld(
                controller: _suche,
                label: 'Nummer suchen',
                maxStellen: 5,
                onChanged: (_) => setState(() {}),
              ),
            ),
            Expanded(
              child: RepoDaten<(List<Zug>, Map<int, int>)>(
                schluessel: _suche.text,
                laden: (ZugInfoRepository repo) async => (
                  await repo.zuege(suche: _suche.text),
                  await repo.anzahlHalte(),
                ),
                builder: (context, d) {
                  final (zuege, halte) = d;
                  if (zuege.isEmpty) {
                    return LeerHinweis(
                      _suche.text.isEmpty
                          ? 'Noch keine Züge erfasst.'
                          : 'Keine Nummer beginnt mit „${_suche.text}“.',
                      icon: Icons.train,
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.only(bottom: 96),
                    itemCount: zuege.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final z = zuege[i];
                      final n = halte[z.id] ?? 0;
                      return ListTile(
                        selected: z.id == _auswahl && istBreit(context),
                        minVerticalPadding: 12,
                        title: Text(
                          z.anzeige,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: z.besonderheiten.isEmpty
                            ? null
                            : Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: BesonderheitenMarken(z.besonderheiten),
                              ),
                        trailing: Text(n == 1 ? '1 Halt' : '$n Halte'),
                        onTap: () => _oeffne(z),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
        detail: _auswahl == null
            ? const LeerHinweis('Zug links auswählen', icon: Icons.train)
            : ZugDetail(
                key: ValueKey(_auswahl),
                zugId: _auswahl!,
                onGeloescht: () => setState(() => _auswahl = null),
              ),
      ),
    );
  }
}
