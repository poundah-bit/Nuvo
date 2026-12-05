import 'package:material_ui/material_ui.dart';

/// Ab dieser Breite stehen [FormularSeite.felderRechts] neben den
/// übrigen Feldern statt darunter.
const double zweiSpaltenAb = 760;

/// Gemeinsamer Rahmen für Eingabeformulare: Titel, Speichern-Knopf und
/// kompakte Felder. Auf dem Tablet quer stehen die Felder in zwei Spalten,
/// damit alle ohne Scrollen erreichbar sind (Vorgabe Rocco).
class FormularSeite extends StatelessWidget {
  const FormularSeite({
    super.key,
    required this.titel,
    required this.formKey,
    required this.onSpeichern,
    required this.felder,
    this.felderRechts = const [],
    this.speichertGerade = false,
  });

  final String titel;
  final GlobalKey<FormState> formKey;
  final VoidCallback onSpeichern;

  /// Linke Spalte (oder alle Felder, wenn es schmal ist).
  final List<Widget> felder;

  /// Rechte Spalte auf breiten Bildschirmen, sonst unter [felder].
  final List<Widget> felderRechts;
  final bool speichertGerade;

  static Widget _spalte(List<Widget> felder) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final f in felder)
          Padding(padding: const EdgeInsets.only(bottom: 10), child: f),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        title: Text(titel),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: speichertGerade ? null : onSpeichern,
              icon: const Icon(Icons.save, size: 18),
              label: const Text('Speichern'),
            ),
          ),
        ],
      ),
      body: Form(
        key: formKey,
        child: LayoutBuilder(
          builder: (context, c) {
            final zweiSpalten =
                felderRechts.isNotEmpty && c.maxWidth >= zweiSpaltenAb;
            final inhalt = zweiSpalten
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _spalte(felder)),
                      const SizedBox(width: 20),
                      Expanded(child: _spalte(felderRechts)),
                    ],
                  )
                : _spalte([...felder, ...felderRechts]);
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: zweiSpalten ? 1100 : 560,
                ),
                // Scrollen nur als Rückfall, z. B. mit eingeblendeter
                // Bildschirmtastatur.
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: inhalt,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
