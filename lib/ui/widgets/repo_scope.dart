import 'package:material_ui/material_ui.dart';

import '../../data/einstellungen.dart';
import '../../data/repository.dart';

/// Stellt das [ZugInfoRepository] und die [Einstellungen] im Widget-Baum
/// bereit.
class RepoScope extends InheritedWidget {
  const RepoScope({
    super.key,
    required this.repo,
    required this.einstellungen,
    required super.child,
  });

  final ZugInfoRepository repo;
  final Einstellungen einstellungen;

  static Einstellungen einstellungenVon(BuildContext context) =>
      context.getInheritedWidgetOfExactType<RepoScope>()!.einstellungen;

  static ZugInfoRepository of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<RepoScope>();
    assert(scope != null, 'Kein RepoScope im Widget-Baum');
    return scope!.repo;
  }

  @override
  bool updateShouldNotify(RepoScope oldWidget) =>
      repo != oldWidget.repo || einstellungen != oldWidget.einstellungen;
}

/// Lädt Daten aus dem Repository und lädt automatisch neu, sobald sich dort
/// etwas ändert. Während des Neuladens bleiben die alten Daten sichtbar.
class RepoDaten<T> extends StatefulWidget {
  const RepoDaten({
    super.key,
    required this.laden,
    required this.builder,
    this.schluessel,
  });

  final Future<T> Function(ZugInfoRepository repo) laden;
  final Widget Function(BuildContext context, T daten) builder;

  /// Ändert sich dieser Wert (z. B. Suchtext oder ausgewählte Id), wird neu
  /// geladen.
  final Object? schluessel;

  @override
  State<RepoDaten<T>> createState() => _RepoDatenState<T>();
}

class _RepoDatenState<T> extends State<RepoDaten<T>> {
  ZugInfoRepository? _repo;
  T? _daten;
  bool _hatDaten = false;
  Object? _fehler;
  int _anfrage = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repo = RepoScope.of(context);
    if (!identical(repo, _repo)) {
      _repo?.removeListener(_neuLaden);
      _repo = repo..addListener(_neuLaden);
      _neuLaden();
    }
  }

  @override
  void didUpdateWidget(covariant RepoDaten<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.schluessel != widget.schluessel) _neuLaden();
  }

  @override
  void dispose() {
    _repo?.removeListener(_neuLaden);
    super.dispose();
  }

  Future<void> _neuLaden() async {
    final nr = ++_anfrage;
    try {
      final daten = await widget.laden(_repo!);
      if (!mounted || nr != _anfrage) return;
      setState(() {
        _daten = daten;
        _hatDaten = true;
        _fehler = null;
      });
    } catch (e) {
      if (!mounted || nr != _anfrage) return;
      setState(() => _fehler = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_fehler != null) {
      return Center(child: Text('Fehler beim Laden: $_fehler'));
    }
    if (!_hatDaten) {
      return const Center(child: CircularProgressIndicator());
    }
    return widget.builder(context, _daten as T);
  }
}
