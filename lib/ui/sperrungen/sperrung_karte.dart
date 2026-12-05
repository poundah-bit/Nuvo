import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../widgets/bausteine.dart';
import '../widgets/repo_scope.dart';
import 'sperrung_formular.dart';

/// Beschreibt, wo eine Sperrung liegt, z. B. "Musterstadt · Gleis 3" oder
/// "Strecke Musterstadt – Beispielhausen · Gleis Regelgleis".
String sperrungOrtText(
  Sperrung s,
  Map<int, Bahnhof> bahnhoefe,
  Map<int, Gleis> gleise,
) {
  String name(int? id) => bahnhoefe[id]?.kurzname ?? '?';
  switch (s.ort) {
    case SperrungsOrt.bahnhofsgleis:
      final g = gleise[s.gleisId];
      return '${name(s.bahnhofId)} · Gleis ${g?.nummer ?? '?'}';
    case SperrungsOrt.strecke:
      final gleis = s.streckengleis.isEmpty ? '' : ' · Gleis ${s.streckengleis}';
      return 'Strecke ${name(s.bahnhofId)} – ${name(s.nachBahnhofId)}$gleis';
  }
}

/// Eine Sperrung als Listeneintrag mit Schalter für aktiv/aufgehoben.
class SperrungKarte extends StatelessWidget {
  const SperrungKarte({
    super.key,
    required this.sperrung,
    required this.bahnhoefe,
    required this.gleise,
  });

  final Sperrung sperrung;
  final Map<int, Bahnhof> bahnhoefe;
  final Map<int, Gleis> gleise;

  @override
  Widget build(BuildContext context) {
    final s = sperrung;
    final text = Theme.of(context).textTheme;
    return Opacity(
      opacity: s.aktiv ? 1 : 0.5,
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          leading: SizedBox(
            width: 64,
            child: Center(
              child: Marke(s.art.code, farbe: farbeFuerSperrung(s.art)),
            ),
          ),
          title: Text(
            sperrungOrtText(s, bahnhoefe, gleise),
            style: text.titleMedium,
          ),
          subtitle: Text(
            [
              if (!s.aktiv) 'aufgehoben',
              if (s.bemerkung.isNotEmpty) s.bemerkung,
            ].join(' · '),
          ),
          trailing: Switch(
            value: s.aktiv,
            onChanged: (v) =>
                RepoScope.of(context).speichereSperrung(s.copyWith(aktiv: v)),
          ),
          onTap: () =>
              oeffneFormular<int>(context, SperrungFormular(sperrung: s)),
        ),
      ),
    );
  }
}
