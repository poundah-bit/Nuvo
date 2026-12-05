import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../widgets/bausteine.dart';
import '../widgets/repo_scope.dart';
import 'bahnhof_detail.dart';
import 'bahnhof_formular.dart';

/// Liste aller Bahnhöfe mit Suche nach Name oder Kürzel.
class BahnhoefeSeite extends StatefulWidget {
  const BahnhoefeSeite({super.key});

  @override
  State<BahnhoefeSeite> createState() => _BahnhoefeSeiteState();
}

class _BahnhoefeSeiteState extends State<BahnhoefeSeite> {
  final _suche = TextEditingController();
  int? _auswahl;

  @override
  void dispose() {
    _suche.dispose();
    super.dispose();
  }

  void _oeffne(Bahnhof b) {
    if (istBreit(context)) {
      setState(() => _auswahl = b.id);
    } else {
      zeigeDetailSeite(
        context,
        b.anzeigename,
        (context, schliessen) =>
            BahnhofDetail(bahnhofId: b.id!, onGeloescht: schliessen),
      );
    }
  }

  Future<void> _neu() async {
    final id = await oeffneFormular<int>(context, const BahnhofFormular());
    if (id == null || !mounted) return;
    if (istBreit(context)) setState(() => _auswahl = id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bahnhöfe')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _neu,
        icon: const Icon(Icons.add),
        label: const Text('Bahnhof anlegen'),
      ),
      body: ListeUndDetail(
        liste: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _suche,
                decoration: const InputDecoration(
                  labelText: 'Bahnhof suchen',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            Expanded(
              child: RepoDaten<List<Bahnhof>>(
                schluessel: _suche.text,
                laden: (repo) => repo.bahnhoefe(suche: _suche.text),
                builder: (context, liste) {
                  if (liste.isEmpty) {
                    return LeerHinweis(
                      _suche.text.isEmpty
                          ? 'Noch keine Bahnhöfe erfasst.'
                          : 'Kein Bahnhof gefunden.',
                      icon: Icons.location_city,
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.only(bottom: 96),
                    itemCount: liste.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final b = liste[i];
                      return ListTile(
                        selected: b.id == _auswahl && istBreit(context),
                        minVerticalPadding: 12,
                        title: Text(
                          b.anzeigename,
                          style: const TextStyle(fontSize: 20),
                        ),
                        subtitle: b.besonderheiten.isEmpty
                            ? null
                            : Text(
                                b.besonderheiten,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        trailing: b.besonderheiten.isEmpty
                            ? null
                            : Icon(
                                Icons.warning_amber,
                                color: Theme.of(context).colorScheme.error,
                              ),
                        onTap: () => _oeffne(b),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
        detail: _auswahl == null
            ? const LeerHinweis(
                'Bahnhof links auswählen',
                icon: Icons.location_city,
              )
            : BahnhofDetail(
                key: ValueKey(_auswahl),
                bahnhofId: _auswahl!,
                onGeloescht: () => setState(() => _auswahl = null),
              ),
      ),
    );
  }
}
