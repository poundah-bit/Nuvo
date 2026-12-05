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
  late final _anzahl = TextEditingController(
    text: widget.zug?.wagenAnzahl?.toString() ?? '',
  );
  late final _laenge = TextEditingController(
    text: widget.zug?.laengeMeter?.toString() ?? '',
  );
  late final _wagennummer = TextEditingController(
    text: widget.zug?.wagennummer ?? '',
  );
  late DateTime? _abgestelltAm = widget.zug?.abgestelltAm;
  // Künftige Nummern nacheinander: je Zeile Nummernfeld + Bahnhof.
  late final List<(TextEditingController, int?)> _wird = [
    for (final w in widget.zug?.wird ?? const <Nummernwechsel>[])
      (TextEditingController(text: '${w.nummer}'), w.bahnhofId),
  ];
  // Entfernte Felder erst beim Schließen freigeben (noch im Widget-Baum).
  final List<TextEditingController> _entfernt = [];
  List<Bahnhof> _bahnhoefe = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final liste = await RepoScope.of(context).bahnhoefe();
      if (mounted) setState(() => _bahnhoefe = liste);
    });
  }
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
    _anzahl.dispose();
    _laenge.dispose();
    _wagennummer.dispose();
    for (final (c, _) in _wird) {
      c.dispose();
    }
    for (final c in _entfernt) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _waehleAbstellzeit() async {
    final start = _abgestelltAm ?? DateTime.now();
    final tag = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (tag == null || !mounted) return;
    final zeit = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(start),
    );
    if (zeit == null || !mounted) return;
    setState(() {
      _abgestelltAm = DateTime(
        tag.year,
        tag.month,
        tag.day,
        zeit.hour,
        zeit.minute,
      );
    });
  }

  static String _datum(DateTime d) {
    String zwei(int n) => n.toString().padLeft(2, '0');
    return '${zwei(d.day)}.${zwei(d.month)}.${d.year} '
        '${zwei(d.hour)}:${zwei(d.minute)}';
  }

  Future<void> _speichern() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _speichert = true);
    final repo = RepoScope.of(context);
    final istWagen = _art == Einheitsart.wagen;
    final wird = istWagen
        ? const <Nummernwechsel>[]
        : [
            for (final (c, bahnhofId) in _wird)
              if (int.tryParse(c.text.trim()) case final n?)
                if (bahnhofId != null) Nummernwechsel(n, bahnhofId),
          ];
    final alt = widget.zug;
    final zug = Zug(
      id: alt?.id,
      gleisId: alt?.gleisId,
      vorherigeNummern: alt?.vorherigeNummern ?? const [],
      gleisPosition: alt?.gleisPosition ?? 0,
      wird: wird,
      art: _art,
      nummer: int.tryParse(_nummer.text.trim()),
      richtung: _art.hatRichtung ? _richtung : null,
      ziel: _art.hatZiel && _richtung != null
          ? _ziel.text.trim().toUpperCase()
          : '',
      gattung: istWagen ? '' : _gattung.text.trim(),
      wagenAnzahl: istWagen ? int.tryParse(_anzahl.text.trim()) : null,
      laengeMeter: istWagen ? int.tryParse(_laenge.text.trim()) : null,
      wagennummer: istWagen ? _wagennummer.text.trim() : '',
      abgestelltAm: istWagen && _wagennummer.text.trim().isNotEmpty
          ? _abgestelltAm
          : null,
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
    final alt = widget.zug;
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
        if (_art.gattungen.isNotEmpty) ...[
          TextFormField(
            key: ValueKey('gattung-${_art.code}'),
            controller: _gattung,
            decoration: InputDecoration(
              labelText: 'Bezeichnung (optional, sonst ${_art.code})',
              helperText: 'z. B. ${_art.gattungen.join(', ')}',
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final g in _art.gattungen)
                ActionChip(
                  label: Text(g),
                  onPressed: () => setState(() => _gattung.text = g),
                ),
            ],
          ),
        ],
        if (_art != Einheitsart.wagen) ...[
          Text('Künftige Nummern (nacheinander)', style: ueberschrift),
          for (var i = 0; i < _wird.length; i++)
            Row(
              key: ObjectKey(_wird[i].$1),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 220,
                  child: ZahlFeld(
                    controller: _wird[i].$1,
                    label: 'wird ${_art.code}',
                    maxStellen: 5,
                    validator: (v) => Pruefe.zugnummer(v),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('wird-$i-${_bahnhoefe.length}'),
                    initialValue: _bahnhoefe.any((b) => b.id == _wird[i].$2)
                        ? _wird[i].$2
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'ab Bahnhof'),
                    items: [
                      for (final b in _bahnhoefe)
                        DropdownMenuItem(value: b.id, child: Text(b.kurzname)),
                    ],
                    validator: (v) => v == null ? 'Bahnhof wählen' : null,
                    onChanged: (id) =>
                        setState(() => _wird[i] = (_wird[i].$1, id)),
                  ),
                ),
                IconButton(
                  tooltip: 'Entfernen',
                  icon: const Icon(Icons.close),
                  onPressed: () =>
                      setState(() => _entfernt.add(_wird.removeAt(i).$1)),
                ),
              ],
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => setState(
                () => _wird.add((TextEditingController(), null)),
              ),
              icon: const Icon(Icons.add),
              label: const Text('„wird …“ hinzufügen'),
            ),
          ),
        ],
        if (alt != null && alt.warText.isNotEmpty)
          Text(alt.warText, style: ueberschrift),
        if (_art == Einheitsart.wagen) ...[
          Row(
            children: [
              Expanded(
                child: ZahlFeld(
                  controller: _anzahl,
                  label: 'Anzahl Wagen (optional)',
                  maxStellen: 3,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ZahlFeld(
                  controller: _laenge,
                  label: 'Länge (optional)',
                  suffix: 'm',
                  maxStellen: 4,
                ),
              ),
            ],
          ),
          TextFormField(
            controller: _wagennummer,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Wagennummer bei Schadwagen (optional)',
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (_wagennummer.text.trim().isNotEmpty)
            Row(
              children: [
                Expanded(
                  child: Text(
                    _abgestelltAm == null
                        ? 'Abgestellt: unbekannt'
                        : 'Abgestellt: ${_datum(_abgestelltAm!)}',
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      setState(() => _abgestelltAm = DateTime.now()),
                  child: const Text('Jetzt'),
                ),
                OutlinedButton.icon(
                  onPressed: _waehleAbstellzeit,
                  icon: const Icon(Icons.schedule),
                  label: const Text('Zeit wählen'),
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
          if (_richtung != null && _art.hatZiel)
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
                side: b.wichtig
                    ? BorderSide(color: Colors.red.shade700, width: 3)
                    : null,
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
        TextFeld(
          controller: _bemerkung,
          label: 'Zusatzinfo / Bemerkung (z. B. aus Z47508)',
          zeilen: 3,
        ),
      ],
    );
  }
}
