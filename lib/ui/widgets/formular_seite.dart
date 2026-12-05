import 'package:material_ui/material_ui.dart';

/// Gemeinsamer Rahmen für Eingabeformulare: Titel, Speichern-Knopf und
/// eine zentrierte, gut mit dem Stift bedienbare Spalte.
class FormularSeite extends StatelessWidget {
  const FormularSeite({
    super.key,
    required this.titel,
    required this.formKey,
    required this.onSpeichern,
    required this.felder,
    this.speichertGerade = false,
  });

  final String titel;
  final GlobalKey<FormState> formKey;
  final VoidCallback onSpeichern;
  final List<Widget> felder;
  final bool speichertGerade;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(titel),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: speichertGerade ? null : onSpeichern,
              icon: const Icon(Icons.save),
              label: const Text('Speichern'),
            ),
          ),
        ],
      ),
      body: Form(
        key: formKey,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                for (final f in felder)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: f,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
