import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repository.dart';
import '../../models/models.dart';

/// Ab dieser Breite werden Liste und Details nebeneinander gezeigt
/// (S10 FE quer: ca. 1280 dp, hoch: ca. 800 dp).
const double breitesLayoutAb = 840;

bool istBreit(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= breitesLayoutAb;

/// Zahlenfeld mit Ziffern-Tastatur und Längenbegrenzung.
class ZahlFeld extends StatelessWidget {
  const ZahlFeld({
    super.key,
    required this.controller,
    required this.label,
    required this.maxStellen,
    this.validator,
    this.autofocus = false,
    this.enabled = true,
    this.suffix,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final int maxStellen;
  final String? Function(String?)? validator;
  final bool autofocus;
  final bool enabled;
  final String? suffix;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      enabled: enabled,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(maxStellen),
      ],
      decoration: InputDecoration(labelText: label, suffixText: suffix),
      validator: validator,
      onChanged: onChanged,
    );
  }
}

/// Mehrzeiliges Textfeld.
class TextFeld extends StatelessWidget {
  const TextFeld({
    super.key,
    required this.controller,
    required this.label,
    this.zeilen = 1,
    this.validator,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String label;
  final int zeilen;
  final String? Function(String?)? validator;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      minLines: zeilen,
      maxLines: zeilen == 1 ? 1 : zeilen + 4,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(labelText: label, alignLabelWithHint: true),
      validator: validator,
    );
  }
}

/// Kleine farbige Marke, z. B. für Besonderheiten oder Sperrungsarten.
class Marke extends StatelessWidget {
  const Marke(this.text, {super.key, this.farbe, this.roterRahmen = false});

  final String text;
  final Color? farbe;

  /// Hebt wichtige Marken (LÜ B/C/D) mit einem roten Rahmen hervor.
  final bool roterRahmen;

  @override
  Widget build(BuildContext context) {
    final schema = Theme.of(context).colorScheme;
    final hintergrund = farbe ?? schema.secondaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: hintergrund,
        borderRadius: BorderRadius.circular(6),
        border: roterRahmen
            ? Border.all(color: Colors.red.shade700, width: 3)
            : null,
      ),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: ThemeData.estimateBrightnessForColor(hintergrund) ==
                  Brightness.dark
              ? Colors.white
              : Colors.black,
        ),
      ),
    );
  }
}

Color farbeFuer(Besonderheit b) => switch (b) {
  Besonderheit.auSend => Colors.deepOrange.shade300,
  Besonderheit.kv => Colors.lightBlue.shade200,
  Besonderheit.lueA => Colors.yellow.shade300,
  Besonderheit.lueB => Colors.amber.shade300,
  Besonderheit.lueC => Colors.orange.shade400,
  Besonderheit.lueD => Colors.red.shade400,
};

Color farbeFuerSperrung(SperrungsArt a) => switch (a) {
  SperrungsArt.uv => Colors.purple.shade300,
  SperrungsArt.x => Colors.red.shade600,
  SperrungsArt.bgl => Colors.brown.shade400,
  SperrungsArt.f => Colors.blueGrey.shade500,
};

class BesonderheitenMarken extends StatelessWidget {
  const BesonderheitenMarken(this.werte, {super.key});

  final Set<Besonderheit> werte;

  @override
  Widget build(BuildContext context) {
    final sortiert = werte.toList()..sort((a, b) => a.index - b.index);
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final b in sortiert)
          Marke(b.label, farbe: farbeFuer(b), roterRahmen: b.wichtig),
      ],
    );
  }
}

/// Fragt vor dem Löschen nach.
Future<bool> bestaetigeLoeschen(BuildContext context, String was) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Löschen?'),
      content: Text('$was wirklich löschen?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Löschen'),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void zeigeMeldung(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Führt eine Speicher-/Löschaktion aus und zeigt Fehler als Meldung.
Future<T?> mitFehlerMeldung<T>(
  BuildContext context,
  Future<T> Function() aktion,
) async {
  try {
    return await aktion();
  } on DatenFehler catch (e) {
    if (context.mounted) zeigeMeldung(context, e.meldung);
  } catch (e) {
    if (context.mounted) zeigeMeldung(context, 'Fehler: $e');
  }
  return null;
}

/// Überschrift eines Abschnitts in Detailansichten.
class Abschnitt extends StatelessWidget {
  const Abschnitt(this.titel, {super.key, this.aktion});

  final String titel;
  final Widget? aktion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(titel, style: Theme.of(context).textTheme.titleLarge),
          ),
          ?aktion,
        ],
      ),
    );
  }
}

/// Platzhalter, wenn nichts ausgewählt oder keine Einträge vorhanden sind.
class LeerHinweis extends StatelessWidget {
  const LeerHinweis(this.text, {super.key, this.icon = Icons.info_outline});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final farbe = Theme.of(context).colorScheme.onSurfaceVariant;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: farbe),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: farbe, fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }
}

/// Liste links, Details rechts (breit) oder nur Liste (schmal).
class ListeUndDetail extends StatelessWidget {
  const ListeUndDetail({
    super.key,
    required this.liste,
    required this.detail,
  });

  final Widget liste;
  final Widget detail;

  @override
  Widget build(BuildContext context) {
    if (!istBreit(context)) return liste;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: 380, child: liste),
        const VerticalDivider(width: 1),
        Expanded(child: detail),
      ],
    );
  }
}

/// Öffnet eine Detailansicht auf schmalen Bildschirmen als eigene Seite.
Future<void> zeigeDetailSeite(
  BuildContext context,
  String titel,
  Widget Function(BuildContext context, VoidCallback schliessen) detail,
) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => Scaffold(
        appBar: AppBar(title: Text(titel)),
        body: detail(context, () => Navigator.of(context).maybePop()),
      ),
    ),
  );
}

/// Öffnet ein Formular als eigene Seite und liefert dessen Ergebnis.
Future<T?> oeffneFormular<T>(BuildContext context, Widget formular) {
  return Navigator.of(context).push<T>(
    MaterialPageRoute<T>(builder: (_) => formular, fullscreenDialog: true),
  );
}
