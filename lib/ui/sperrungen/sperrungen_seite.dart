import 'package:material_ui/material_ui.dart';

import '../../data/repository.dart';
import '../../models/models.dart';
import '../widgets/bausteine.dart';
import '../widgets/repo_scope.dart';
import 'sperrung_formular.dart';
import 'sperrung_karte.dart';

class _SperrungsDaten {
  _SperrungsDaten(this.sperrungen, this.bahnhoefe, this.gleise);
  final List<Sperrung> sperrungen;
  final Map<int, Bahnhof> bahnhoefe;
  final Map<int, Gleis> gleise;
}

/// Übersicht aller Sperrungen an Bahnhofsgleisen und Strecken.
class SperrungenSeite extends StatefulWidget {
  const SperrungenSeite({super.key});

  @override
  State<SperrungenSeite> createState() => _SperrungenSeiteState();
}

class _SperrungenSeiteState extends State<SperrungenSeite> {
  bool _nurAktive = true;

  Future<_SperrungsDaten> _lade(ZugInfoRepository repo) async =>
      _SperrungsDaten(
        await repo.sperrungen(nurAktive: _nurAktive),
        {for (final b in await repo.bahnhoefe()) b.id!: b},
        await repo.gleiseNachId(),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sperrungen'),
        actions: [
          const Text('nur aktive'),
          Switch(
            value: _nurAktive,
            onChanged: (v) => setState(() => _nurAktive = v),
          ),
          const SizedBox(width: 12),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => oeffneFormular<int>(context, const SperrungFormular()),
        icon: const Icon(Icons.add),
        label: const Text('Sperrung erfassen'),
      ),
      body: RepoDaten<_SperrungsDaten>(
        schluessel: _nurAktive,
        laden: _lade,
        builder: (context, d) {
          if (d.sperrungen.isEmpty) {
            return LeerHinweis(
              _nurAktive
                  ? 'Keine aktiven Sperrungen.'
                  : 'Noch keine Sperrungen erfasst.',
              icon: Icons.block,
            );
          }
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  for (final s in d.sperrungen)
                    SperrungKarte(
                      key: ValueKey(s.id),
                      sperrung: s,
                      bahnhoefe: d.bahnhoefe,
                      gleise: d.gleise,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
