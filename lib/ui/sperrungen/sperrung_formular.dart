import 'package:material_ui/material_ui.dart';

import '../../data/repository.dart';
import '../../models/models.dart';
import '../widgets/bausteine.dart';
import '../widgets/formular_seite.dart';
import '../widgets/repo_scope.dart';

/// Sperrung auf einem Bahnhofsgleis oder einer Strecke erfassen.
class SperrungFormular extends StatefulWidget {
  const SperrungFormular({super.key, this.sperrung, this.vorgabeBahnhofId});

  final Sperrung? sperrung;

  /// Vorbelegter Bahnhof, wenn das Formular aus einem Bahnhof heraus
  /// geöffnet wird.
  final int? vorgabeBahnhofId;

  @override
  State<SperrungFormular> createState() => _SperrungFormularState();
}

class _SperrungFormularState extends State<SperrungFormular> {
  final _form = GlobalKey<FormState>();

  late SperrungsOrt _ort = widget.sperrung?.ort ?? SperrungsOrt.bahnhofsgleis;
  late SperrungsArt _art = widget.sperrung?.art ?? SperrungsArt.x;
  late int? _bahnhofId = widget.sperrung?.bahnhofId ?? widget.vorgabeBahnhofId;
  late int? _gleisId = widget.sperrung?.gleisId;
  late int? _nachBahnhofId = widget.sperrung?.nachBahnhofId;
  late bool _aktiv = widget.sperrung?.aktiv ?? true;
  late final _streckengleis = TextEditingController(
    text: widget.sperrung?.streckengleis ?? '',
  );
  late final _bemerkung = TextEditingController(
    text: widget.sperrung?.bemerkung ?? '',
  );

  List<Bahnhof>? _bahnhoefe;
  List<Gleis> _gleise = const [];
  bool _speichert = false;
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
    _streckengleis.dispose();
    _bemerkung.dispose();
    super.dispose();
  }

  Future<void> _speichern() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _speichert = true);
    final s = Sperrung(
      id: widget.sperrung?.id,
      ort: _ort,
      art: _art,
      bahnhofId: _bahnhofId!,
      gleisId: _gleisId,
      nachBahnhofId: _nachBahnhofId,
      streckengleis: _streckengleis.text.trim(),
      bemerkung: _bemerkung.text.trim(),
      aktiv: _aktiv,
      erstelltAm: widget.sperrung?.erstelltAm,
    );
    final id = await mitFehlerMeldung(context, () => _repo.speichereSperrung(s));
    if (!mounted) return;
    setState(() => _speichert = false);
    if (id != null) Navigator.pop(context, id);
  }

  Future<void> _loeschen() async {
    final s = widget.sperrung;
    if (s == null) return;
    if (!await bestaetigeLoeschen(context, 'Diese Sperrung')) return;
    await _repo.loescheSperrung(s.id!);
    if (mounted) Navigator.pop(context);
  }

  DropdownButtonFormField<int> _bahnhofAuswahl({
    required String label,
    required int? wert,
    required List<Bahnhof> bahnhoefe,
    required ValueChanged<int?> onChanged,
    String? Function(int?)? validator,
  }) {
    return DropdownButtonFormField<int>(
      initialValue: wert,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final b in bahnhoefe)
          DropdownMenuItem(value: b.id, child: Text(b.anzeigename)),
      ],
      validator: validator ?? (v) => v == null ? 'Bitte Bahnhof wählen' : null,
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bahnhoefe = _bahnhoefe;
    final titel = widget.sperrung == null ? 'Neue Sperrung' : 'Sperrung';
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
    final istStrecke = _ort == SperrungsOrt.strecke;
    return FormularSeite(
      titel: titel,
      formKey: _form,
      onSpeichern: _speichern,
      speichertGerade: _speichert,
      felder: [
        Text('Art', style: Theme.of(context).textTheme.titleMedium),
        SegmentedButton<SperrungsArt>(
          segments: [
            for (final a in SperrungsArt.values)
              ButtonSegment(
                value: a,
                label: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(a.code, style: const TextStyle(fontSize: 20)),
                ),
              ),
          ],
          selected: {_art},
          onSelectionChanged: (s) => setState(() => _art = s.first),
        ),
        Text('Ort', style: Theme.of(context).textTheme.titleMedium),
        SegmentedButton<SperrungsOrt>(
          segments: [
            for (final o in SperrungsOrt.values)
              ButtonSegment(
                value: o,
                label: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(o.label, style: const TextStyle(fontSize: 18)),
                ),
              ),
          ],
          selected: {_ort},
          onSelectionChanged: (s) => setState(() => _ort = s.first),
        ),
        _bahnhofAuswahl(
          label: istStrecke ? 'Von Bahnhof' : 'Bahnhof',
          wert: _bahnhofId,
          bahnhoefe: bahnhoefe,
          onChanged: (id) {
            setState(() {
              _bahnhofId = id;
              _gleisId = null;
              _gleise = const [];
            });
            if (id != null) _ladeGleise(id);
          },
        ),
        if (istStrecke) ...[
          _bahnhofAuswahl(
            label: 'Nach Bahnhof',
            wert: _nachBahnhofId,
            bahnhoefe: bahnhoefe,
            onChanged: (id) => setState(() => _nachBahnhofId = id),
            validator: (v) {
              if (v == null) return 'Bitte Bahnhof wählen';
              if (v == _bahnhofId) return 'Muss ein anderer Bahnhof sein';
              return null;
            },
          ),
          TextFeld(
            controller: _streckengleis,
            label: 'Streckengleis (optional, z. B. Regelgleis oder 1)',
          ),
        ] else
          DropdownButtonFormField<int>(
            key: ValueKey('gleis-$_bahnhofId-${_gleise.length}'),
            initialValue: _gleisId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Gleis',
              helperText: _bahnhofId != null && _gleise.isEmpty
                  ? 'Für diesen Bahnhof sind noch keine Gleise angelegt'
                  : null,
            ),
            items: [
              for (final g in _gleise)
                DropdownMenuItem(value: g.id, child: Text('Gleis ${g.nummer}')),
            ],
            validator: (v) => v == null ? 'Bitte Gleis wählen' : null,
            onChanged: (id) => setState(() => _gleisId = id),
          ),
        TextFeld(controller: _bemerkung, label: 'Bemerkung', zeilen: 2),
        SwitchListTile(
          title: const Text('Sperrung aktiv', style: TextStyle(fontSize: 18)),
          subtitle: const Text('Ausschalten, wenn die Sperrung aufgehoben ist'),
          value: _aktiv,
          contentPadding: EdgeInsets.zero,
          onChanged: (v) => setState(() => _aktiv = v),
        ),
        if (widget.sperrung != null)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _loeschen,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Sperrung löschen'),
            ),
          ),
      ],
    );
  }
}
