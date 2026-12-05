import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../widgets/bausteine.dart';
import '../widgets/formular_seite.dart';
import '../widgets/repo_scope.dart';

/// Neuen Zug anlegen oder bestehenden bearbeiten. Liefert die Id zurück.
class ZugFormular extends StatefulWidget {
  const ZugFormular({super.key, this.zug});

  final Zug? zug;

  @override
  State<ZugFormular> createState() => _ZugFormularState();
}

class _ZugFormularState extends State<ZugFormular> {
  final _form = GlobalKey<FormState>();
  late final _nummer = TextEditingController(
    text: widget.zug?.nummer.toString() ?? '',
  );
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
    _bemerkung.dispose();
    super.dispose();
  }

  Future<void> _speichern() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _speichert = true);
    final repo = RepoScope.of(context);
    final zug = Zug(
      id: widget.zug?.id,
      nummer: int.parse(_nummer.text.trim()),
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
    return FormularSeite(
      titel: widget.zug == null ? 'Neuer Zug' : 'Zug ${widget.zug!.nummer}',
      formKey: _form,
      onSpeichern: _speichern,
      speichertGerade: _speichert,
      felder: [
        ZahlFeld(
          controller: _nummer,
          label: 'Zugnummer',
          maxStellen: 5,
          autofocus: widget.zug == null,
          validator: Pruefe.zugnummer,
        ),
        Text('Besonderheiten', style: Theme.of(context).textTheme.titleMedium),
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
