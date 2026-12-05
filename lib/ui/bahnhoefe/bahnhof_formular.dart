import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../widgets/bausteine.dart';
import '../widgets/formular_seite.dart';
import '../widgets/repo_scope.dart';

/// Bahnhof anlegen oder bearbeiten. Liefert die Id zurück.
class BahnhofFormular extends StatefulWidget {
  const BahnhofFormular({super.key, this.bahnhof});

  final Bahnhof? bahnhof;

  @override
  State<BahnhofFormular> createState() => _BahnhofFormularState();
}

class _BahnhofFormularState extends State<BahnhofFormular> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.bahnhof?.name ?? '');
  late final _kuerzel = TextEditingController(
    text: widget.bahnhof?.kuerzel ?? '',
  );
  late final _infos = TextEditingController(text: widget.bahnhof?.infos ?? '');
  late final _besonderheiten = TextEditingController(
    text: widget.bahnhof?.besonderheiten ?? '',
  );
  bool _speichert = false;

  @override
  void dispose() {
    _name.dispose();
    _kuerzel.dispose();
    _infos.dispose();
    _besonderheiten.dispose();
    super.dispose();
  }

  Future<void> _speichern() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _speichert = true);
    final repo = RepoScope.of(context);
    final b = Bahnhof(
      id: widget.bahnhof?.id,
      name: _name.text.trim(),
      kuerzel: _kuerzel.text.trim().toUpperCase(),
      infos: _infos.text.trim(),
      besonderheiten: _besonderheiten.text.trim(),
    );
    final id = await mitFehlerMeldung(context, () => repo.speichereBahnhof(b));
    if (!mounted) return;
    setState(() => _speichert = false);
    if (id != null) Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    return FormularSeite(
      titel: widget.bahnhof == null
          ? 'Neuer Bahnhof'
          : widget.bahnhof!.anzeigename,
      formKey: _form,
      onSpeichern: _speichern,
      speichertGerade: _speichert,
      felder: [
        TextFeld(
          controller: _name,
          label: 'Name (ausgeschrieben)',
          autofocus: widget.bahnhof == null,
          validator: (v) =>
              (v ?? '').trim().isEmpty && _kuerzel.text.trim().isEmpty
              ? 'Name oder Kürzel angeben'
              : null,
        ),
        TextFormField(
          controller: _kuerzel,
          textCapitalization: TextCapitalization.characters,
          maxLength: 6,
          decoration: const InputDecoration(
            labelText: 'Kürzel',
            helperText: '2–4 Buchstaben, optional -Ziffer, z. B. DG, BHG, BHWX-1',
          ),
          validator: Pruefe.kuerzel,
        ),
      ],
      felderRechts: [
        TextFeld(controller: _infos, label: 'Infos', zeilen: 3),
        TextFeld(
          controller: _besonderheiten,
          label: 'Aktuelle Besonderheiten',
          zeilen: 3,
        ),
      ],
    );
  }
}

/// Dialog zum Anlegen oder Bearbeiten eines Gleises.
Future<void> zeigeGleisDialog(
  BuildContext context, {
  required int bahnhofId,
  Gleis? gleis,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _GleisDialog(bahnhofId: bahnhofId, gleis: gleis),
  );
}

class _GleisDialog extends StatefulWidget {
  const _GleisDialog({required this.bahnhofId, this.gleis});

  final int bahnhofId;
  final Gleis? gleis;

  @override
  State<_GleisDialog> createState() => _GleisDialogState();
}

class _GleisDialogState extends State<_GleisDialog> {
  final _form = GlobalKey<FormState>();
  late final _nummer = TextEditingController(
    text: widget.gleis?.nummer.toString() ?? '',
  );
  late final _bemerkung = TextEditingController(
    text: widget.gleis?.bemerkung ?? '',
  );
  // Zeile wird 1-basiert angezeigt, aber 0-basiert gespeichert.
  late final _zeile = TextEditingController(
    text: widget.gleis?.zeile == null ? '' : '${widget.gleis!.zeile! + 1}',
  );
  late GleisSpalte? _spalte = widget.gleis?.spalte;

  @override
  void dispose() {
    _nummer.dispose();
    _bemerkung.dispose();
    _zeile.dispose();
    super.dispose();
  }

  Future<void> _speichern() async {
    if (!_form.currentState!.validate()) return;
    final repo = RepoScope.of(context);
    final zeile = int.tryParse(_zeile.text.trim());
    final g = Gleis(
      id: widget.gleis?.id,
      bahnhofId: widget.bahnhofId,
      nummer: int.parse(_nummer.text.trim()),
      bemerkung: _bemerkung.text.trim(),
      spalte: _spalte,
      zeile: _spalte == null || zeile == null ? null : zeile - 1,
    );
    final id = await mitFehlerMeldung(context, () => repo.speichereGleis(g));
    if (id == null || !mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.gleis == null ? 'Neues Gleis' : 'Gleis bearbeiten'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ZahlFeld(
                controller: _nummer,
                label: 'Gleisnummer',
                maxStellen: 3,
                autofocus: true,
                validator: Pruefe.gleis,
              ),
              const SizedBox(height: 16),
              TextFeld(controller: _bemerkung, label: 'Bemerkung (optional)'),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Lage im Gleisbild',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<GleisSpalte?>(
                segments: [
                  const ButtonSegment(value: null, label: Text('keine')),
                  for (final sp in GleisSpalte.values)
                    ButtonSegment(value: sp, label: Text(sp.label)),
                ],
                selected: {_spalte},
                onSelectionChanged: (s) => setState(() => _spalte = s.first),
              ),
              if (_spalte != null) ...[
                const SizedBox(height: 16),
                ZahlFeld(
                  controller: _zeile,
                  label: 'Zeile von oben (1–${Gleis.zeilenMax})',
                  maxStellen: 2,
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    return n == null || n < 1 || n > Gleis.zeilenMax
                        ? 'Zeile 1 bis ${Gleis.zeilenMax}'
                        : null;
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Abbrechen'),
        ),
        FilledButton(onPressed: _speichern, child: const Text('Speichern')),
      ],
    );
  }
}
