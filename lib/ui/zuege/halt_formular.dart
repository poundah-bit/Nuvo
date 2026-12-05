import 'package:material_ui/material_ui.dart';

import '../../data/repository.dart';
import '../../models/models.dart';
import '../widgets/bausteine.dart';
import '../widgets/formular_seite.dart';
import '../widgets/repo_scope.dart';

/// Halt (oder Durchfahrt) eines Zuges an einem Bahnhof erfassen.
class HaltFormular extends StatefulWidget {
  const HaltFormular({super.key, required this.zug, this.halt});

  final Zug zug;
  final Halt? halt;

  @override
  State<HaltFormular> createState() => _HaltFormularState();
}

class _HaltFormularState extends State<HaltFormular> {
  final _form = GlobalKey<FormState>();

  late int? _bahnhofId = widget.halt?.bahnhofId;
  late int? _gleisId = widget.halt?.gleisId;
  late bool _durchfahrt = widget.halt?.durchfahrt ?? false;
  late bool _lokwechsel = widget.halt?.lokwechsel ?? false;
  late bool _personalwechsel = widget.halt?.personalwechsel ?? false;
  late bool _pause = widget.halt?.pause ?? false;

  late final _lokDauer = _ctrl(widget.halt?.lokwechselDauer);
  late final _personalDauer = _ctrl(widget.halt?.personalwechselDauer);
  late final _pauseDauer = _ctrl(widget.halt?.pauseDauer);
  late final _neueNummer = _ctrl(widget.halt?.neueZugnummer);
  late final _personalZeit = _zeitCtrl(widget.halt?.personalwechselZeit);
  late final _pauseZeit = _zeitCtrl(widget.halt?.pauseZeit);
  late bool _personalZeitGeschaetzt =
      widget.halt?.personalwechselZeitGeschaetzt ?? false;
  late bool _pauseZeitGeschaetzt = widget.halt?.pauseZeitGeschaetzt ?? false;
  late final _bemerkung = TextEditingController(
    text: widget.halt?.bemerkung ?? '',
  );

  List<Bahnhof>? _bahnhoefe;
  List<Gleis> _gleise = const [];
  bool _speichert = false;

  static TextEditingController _ctrl(int? wert) =>
      TextEditingController(text: wert?.toString() ?? '');

  static int? _zahl(TextEditingController c) => int.tryParse(c.text.trim());

  static TextEditingController _zeitCtrl(int? minuten) => TextEditingController(
    text: minuten == null ? '' : Uhrzeit.format(minuten).replaceAll(':', ''),
  );

  static int? _zeit(TextEditingController c) => Uhrzeit.parse(c.text);

  late final ZugInfoRepository _repo = RepoScope.of(context);

  @override
  void initState() {
    super.initState();
    // Erst nach dem ersten Frame laden, dann ist der Kontext vollständig.
    WidgetsBinding.instance.addPostFrameCallback((_) => _ladeBahnhoefe());
  }

  Future<void> _ladeBahnhoefe() async {
    final liste = await _repo.bahnhoefe();
    if (!mounted) return;
    setState(() => _bahnhoefe = liste);
    if (_bahnhofId != null) await _ladeGleise(_bahnhofId!);
  }

  Future<void> _ladeGleise(int bahnhofId) async {
    final gleise = await _repo.gleise(bahnhofId);
    if (!mounted) return;
    setState(() {
      _gleise = gleise;
      if (!gleise.any((g) => g.id == _gleisId)) _gleisId = null;
    });
  }

  @override
  void dispose() {
    for (final c in [
      _lokDauer,
      _personalDauer,
      _pauseDauer,
      _neueNummer,
      _personalZeit,
      _pauseZeit,
      _bemerkung,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _speichern() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _speichert = true);
    final halt = Halt(
      id: widget.halt?.id,
      zugId: widget.zug.id!,
      bahnhofId: _bahnhofId!,
      gleisId: _gleisId,
      reihenfolge: widget.halt?.reihenfolge ?? 0,
      durchfahrt: _durchfahrt,
      lokwechsel: !_durchfahrt && _lokwechsel,
      lokwechselDauer: !_durchfahrt && _lokwechsel ? _zahl(_lokDauer) : null,
      personalwechsel: !_durchfahrt && _personalwechsel,
      personalwechselDauer: !_durchfahrt && _personalwechsel
          ? _zahl(_personalDauer)
          : null,
      pause: !_durchfahrt && _pause,
      pauseDauer: !_durchfahrt && _pause ? _zahl(_pauseDauer) : null,
      personalwechselZeit: !_durchfahrt && _personalwechsel
          ? _zeit(_personalZeit)
          : null,
      personalwechselZeitGeschaetzt: _personalZeitGeschaetzt,
      pauseZeit: !_durchfahrt && _pause ? _zeit(_pauseZeit) : null,
      pauseZeitGeschaetzt: _pauseZeitGeschaetzt,
      neueZugnummer: _zahl(_neueNummer),
      bemerkung: _bemerkung.text.trim(),
    );
    final id = await mitFehlerMeldung(context, () => _repo.speichereHalt(halt));
    if (!mounted) return;
    setState(() => _speichert = false);
    if (id != null) Navigator.pop(context, id);
  }

  Widget _taetigkeit({
    required String titel,
    required bool wert,
    required ValueChanged<bool> onChanged,
    required TextEditingController dauer,
    TextEditingController? zeit,
    bool geschaetzt = false,
    ValueChanged<bool>? onGeschaetzt,
  }) {
    final aktiv = !_durchfahrt;
    final zeile = Row(
      children: [
        Expanded(
          child: CheckboxListTile(
            title: Text(titel, style: const TextStyle(fontSize: 18)),
            value: aktiv && wert,
            onChanged: aktiv ? (v) => onChanged(v ?? false) : null,
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          width: 180,
          child: ZahlFeld(
            controller: dauer,
            label: 'Dauer',
            suffix: 'min',
            maxStellen: 3,
            enabled: aktiv && wert,
            validator: Pruefe.dauer,
          ),
        ),
      ],
    );
    if (zeit == null) return zeile;
    // Uhrzeit, wenn bekannt oder geschätzt (Personalwechsel, Pause).
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        zeile,
        if (aktiv && wert)
          Padding(
            padding: const EdgeInsets.only(left: 48, top: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 180,
                  child: ZahlFeld(
                    controller: zeit,
                    label: 'Uhrzeit (HHMM)',
                    maxStellen: 4,
                    validator: Pruefe.uhrzeit,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: CheckboxListTile(
                    title: const Text('geschätzt'),
                    value: geschaetzt,
                    onChanged: (v) => onGeschaetzt?.call(v ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bahnhoefe = _bahnhoefe;
    final titel = widget.halt == null
        ? 'Halt für Zug ${widget.zug.nummer}'
        : 'Halt bearbeiten · Zug ${widget.zug.nummer}';
    if (bahnhoefe == null) {
      return Scaffold(
        appBar: AppBar(title: Text(titel)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (bahnhoefe.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(titel)),
        body: const LeerHinweis(
          'Es gibt noch keine Bahnhöfe.\n'
          'Lege zuerst unter „Bahnhöfe“ einen Bahnhof an.',
          icon: Icons.location_city,
        ),
      );
    }
    return FormularSeite(
      titel: titel,
      formKey: _form,
      onSpeichern: _speichern,
      speichertGerade: _speichert,
      felder: [
        DropdownButtonFormField<int>(
          initialValue: _bahnhofId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Bahnhof'),
          items: [
            for (final b in bahnhoefe)
              DropdownMenuItem(value: b.id, child: Text(b.anzeigename)),
          ],
          validator: (v) => v == null ? 'Bitte Bahnhof wählen' : null,
          onChanged: (id) {
            setState(() {
              _bahnhofId = id;
              _gleisId = null;
              _gleise = const [];
            });
            if (id != null) _ladeGleise(id);
          },
        ),
        DropdownButtonFormField<int?>(
          key: ValueKey('gleis-$_bahnhofId-${_gleise.length}'),
          initialValue: _gleisId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Gleis (optional)',
            helperText: _bahnhofId != null && _gleise.isEmpty
                ? 'Für diesen Bahnhof sind noch keine Gleise angelegt'
                : null,
          ),
          items: [
            const DropdownMenuItem<int?>(value: null, child: Text('–')),
            for (final g in _gleise)
              DropdownMenuItem<int?>(
                value: g.id,
                child: Text(
                  g.bemerkung.isEmpty
                      ? 'Gleis ${g.nummer}'
                      : 'Gleis ${g.nummer} · ${g.bemerkung}',
                ),
              ),
          ],
          onChanged: (id) => setState(() => _gleisId = id),
        ),
        SwitchListTile(
          title: const Text('Durchfahrt', style: TextStyle(fontSize: 18)),
          subtitle: const Text('Zug hält hier nicht'),
          value: _durchfahrt,
          contentPadding: EdgeInsets.zero,
          onChanged: (v) => setState(() => _durchfahrt = v),
        ),
        _taetigkeit(
          titel: 'Lokwechsel',
          wert: _lokwechsel,
          onChanged: (v) => setState(() => _lokwechsel = v),
          dauer: _lokDauer,
        ),
        _taetigkeit(
          titel: 'Personalwechsel',
          wert: _personalwechsel,
          onChanged: (v) => setState(() => _personalwechsel = v),
          dauer: _personalDauer,
          zeit: _personalZeit,
          geschaetzt: _personalZeitGeschaetzt,
          onGeschaetzt: (v) => setState(() => _personalZeitGeschaetzt = v),
        ),
        _taetigkeit(
          titel: 'Pause',
          wert: _pause,
          onChanged: (v) => setState(() => _pause = v),
          dauer: _pauseDauer,
          zeit: _pauseZeit,
          geschaetzt: _pauseZeitGeschaetzt,
          onGeschaetzt: (v) => setState(() => _pauseZeitGeschaetzt = v),
        ),
        ZahlFeld(
          controller: _neueNummer,
          label: 'Neue Zugnummer ab diesem Bahnhof (optional)',
          maxStellen: 5,
          validator: (v) => Pruefe.zugnummer(v, pflicht: false),
        ),
        TextFeld(controller: _bemerkung, label: 'Bemerkung', zeilen: 2),
      ],
    );
  }
}
