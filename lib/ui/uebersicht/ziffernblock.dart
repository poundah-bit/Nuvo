import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';

/// Taste zum Löschen der letzten Ziffer.
const String loeschTaste = '⌫';

/// Verarbeitet einen Tastendruck auf dem Ziffernblock.
///
/// Keine führende Null, höchstens [maxStellen] Ziffern.
String ziffernEingabe(String aktuell, String taste, int maxStellen) {
  if (taste == loeschTaste) {
    return aktuell.isEmpty ? '' : aktuell.substring(0, aktuell.length - 1);
  }
  if (aktuell.length >= maxStellen) return aktuell;
  if (aktuell.isEmpty && taste == '0') return aktuell;
  return aktuell + taste;
}

/// Großer Ziffernblock für Zug-, Rangier- und Gleisnummern. Ersetzt die
/// Systemtastatur, damit nichts die Gleisübersicht verdeckt.
class Ziffernblock extends StatefulWidget {
  const Ziffernblock({
    super.key,
    required this.titel,
    required this.onOk,
    this.mitArt = true,
    this.maxStellen = 5,
    this.onAbbrechen,
  });

  final String titel;

  /// Mit [mitArt] wählt man oben Z, RAbt oder Wg; sonst reine Zahl (Gleis).
  final bool mitArt;
  final int maxStellen;
  final void Function(Einheitsart art, String wert) onOk;
  final VoidCallback? onAbbrechen;

  @override
  State<Ziffernblock> createState() => _ZiffernblockState();
}

class _ZiffernblockState extends State<Ziffernblock> {
  Einheitsart _art = Einheitsart.zug;
  String _wert = '';

  int get _max => widget.mitArt ? 5 : widget.maxStellen;

  bool get _okErlaubt =>
      _wert.isNotEmpty || (widget.mitArt && !_art.nummerPflicht);

  static const _reihen = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    [loeschTaste, '0', 'OK'],
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.titel,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (widget.onAbbrechen != null)
              IconButton(
                tooltip: 'Schließen',
                iconSize: 28,
                icon: const Icon(Icons.close),
                onPressed: widget.onAbbrechen,
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (widget.mitArt) ...[
          SegmentedButton<Einheitsart>(
            showSelectedIcon: false,
            style: const ButtonStyle(
              minimumSize: WidgetStatePropertyAll(Size(0, 52)),
            ),
            segments: [
              for (final a in Einheitsart.values)
                ButtonSegment(
                  value: a,
                  label: Text(a.code, style: const TextStyle(fontSize: 17)),
                ),
            ],
            selected: {_art},
            onSelectionChanged: (s) => setState(() => _art = s.first),
          ),
          const SizedBox(height: 12),
        ],
        Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.outline),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Text(
                _wert.isEmpty ? '–' : _wert,
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'monospace',
                ),
              ),
              const Spacer(),
              Text(
                widget.mitArt && !_art.nummerPflicht
                    ? 'Nummer optional'
                    : 'bis $_max Stellen',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final reihe in _reihen)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                for (final t in reihe)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: SizedBox(height: 68, child: _taste(t)),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _taste(String t) {
    if (t == 'OK') {
      return FilledButton(
        onPressed: _okErlaubt ? () => widget.onOk(_art, _wert) : null,
        child: const Text('OK', style: TextStyle(fontSize: 22)),
      );
    }
    return FilledButton.tonal(
      onPressed: () => setState(() => _wert = ziffernEingabe(_wert, t, _max)),
      child: t == loeschTaste
          ? const Icon(Icons.backspace_outlined, size: 28)
          : Text(t, style: const TextStyle(fontSize: 28)),
    );
  }
}

/// Fragt eine Zahl (z. B. Gleisnummer) über den Ziffernblock ab.
Future<int?> zeigeZiffernDialog(
  BuildContext context, {
  required String titel,
  int maxStellen = 3,
}) {
  return showDialog<int>(
    context: context,
    builder: (ctx) => Dialog(
      child: SizedBox(
        width: 380,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Ziffernblock(
            titel: titel,
            mitArt: false,
            maxStellen: maxStellen,
            onAbbrechen: () => Navigator.pop(ctx),
            onOk: (_, wert) => Navigator.pop(ctx, int.tryParse(wert)),
          ),
        ),
      ),
    ),
  );
}
