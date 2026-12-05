import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../widgets/bausteine.dart';
import '../widgets/formular_seite.dart';
import '../widgets/repo_scope.dart';

/// Zug, Rangierabteilung oder abgestellte Wagen anlegen oder bearbeiten.
/// Liefert die Id zurück.
class ZugFormular extends StatefulWidget {
  const ZugFormular({super.key, this.zug});

  final Zug? zug;

  @override
  State<ZugFormular> createState() => _ZugFormularState();
}

class _ZugFormularState extends State<ZugFormular> {
  final _form = GlobalKey<FormState>();
  late Einheitsart _art = widget.zug?.art ?? Einheitsart.zug;
  late Richtung? _richtung = widget.zug?.richtung;
  late final _nummer = TextEditingController(
    text: widget.zug?.nummer?.toString() ?? '',
  );
  late final _ziel = TextEditingController(text: widget.zug?.ziel ?? '');
  late final _gattung = TextEditingController(text: widget.zug?.gattung ?? '');
  late final _bemerkung = TextEditingController(
    text: widget.zug?.bemerkung ?? '',
  );
  late final Set<Besonderheit> _besonderheiten = {
    ...?widget.zug?.besonderheiten,
  };
  bool _speichert = false;

  @override
  void dispose() {
    _nummer.dispose();
    _ziel.dispose();
    _gattung.dispose();
    _bemerkung.dispose();
    super.dispose();
  }

  Future<void> _speichern() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _speichert = true);
    final repo = RepoScope.of(context);
    final zug = Zug(
      id: widget.zug?.id,
      art: _art,
      nummer: int.tryParse(_nummer.text.trim()),
      richtung: _art.hatRichtung ? _richtung : null,
      ziel: _art.hatRichtung && _richtung != null
          ? _ziel.text.trim().toUpperCase()
          : '',
      gattung: _art == Einheitsart.zug ? _gattung.text.trim() : '',
      besonderheiten: _besonderheiten,
      bemerkung: _bemerkung.text.trim(),
    );
    final id = await mitFehlerMeldung(context, () => repo.speichereZug(zug));
    if (!mounted) return;
    setState(() => _speichert = false);
    if (id != null) Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    final ueberschrift = Theme.of(context).textTheme.titleMedium;
    return FormularSeite(
      titel: widget.zug == null ? 'Neu anlegen' : widget.zug!.anzeige,
      formKey: _form,
      onSpeichern: _speichern,
      speichertGerade: _speichert,
      felder: [
        SegmentedButton<Einheitsart>(
          segments: [
            for (final a in Einheitsart.values)
              ButtonSegment(
                value: a,
                label: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    '${a.code} · ${a.label}',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
          ],
          selected: {_art},
          onSelectionChanged: (s) => setState(() => _art = s.first),
        ),
        ZahlFeld(
          // Neuer Key, damit sich der Validator beim Artwechsel neu aufbaut.
          key: ValueKey('nummer-${_art.code}'),
          controller: _nummer,
          label: _art.nummerPflicht ? 'Zugnummer' : 'Nummer (optional)',
          maxStellen: 5,
          autofocus: widget.zug == null,
          validator: (v) => Pruefe.zugnummer(v, pflicht: _art.nummerPflicht),
        ),
        if (_art == Einheitsart.zug) ...[
          TextFormField(
            controller: _gattung,
            decoration: const InputDecoration(
              labelText: 'Gattung (optional)',
              helperText: 'z. B. Bauz, Sperrf',
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final g in gattungVorschlaege)
                ActionChip(
                  label: Text(g),
                  onPressed: () => setState(() => _gattung.text = g),
                ),
            ],
          ),
        ],
        if (_art.hatRichtung) ...[
          Text('Richtung', style: ueberschrift),
          SegmentedButton<Richtung?>(
            segments: const [
              ButtonSegment(value: null, label: Text('keine')),
              ButtonSegment(
                value: Richtung.links,
                label: Text('←', style: TextStyle(fontSize: 24)),
              ),
              ButtonSegment(
                value: Richtung.rechts,
                label: Text('→', style: TextStyle(fontSize: 24)),
              ),
            ],
            selected: {_richtung},
            onSelectionChanged: (s) => setState(() => _richtung = s.first),
          ),
          if (_richtung != null)
            TextFormField(
              controller: _ziel,
              textCapitalization: TextCapitalization.characters,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'Ziel (optional)',
                helperText: 'Kürzel, z. B. XPWG oder BNY',
              ),
              validator: Pruefe.kuerzel,
            ),
        ],
        Text('Besonderheiten', style: ueberschrift),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            for (final b in Besonderheit.values)
              FilterChip(
                label: Text(b.label, style: const TextStyle(fontSize: 18)),
                selected: _besonderheiten.contains(b),
                selectedColor: farbeFuer(b),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                onSelected: (an) => setState(() {
                  if (an) {
                    _besonderheiten.add(b);
                  } else {
                    _besonderheiten.remove(b);
                  }
                }),
              ),
          ],
        ),
        TextFeld(controller: _bemerkung, label: 'Bemerkung', zeilen: 3),
      ],
    );
  }
}
