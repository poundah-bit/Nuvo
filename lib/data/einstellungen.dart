import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'repository.dart';

/// Geräteeigene Einstellungen mit Standardwerten. Werden in der Datenbank
/// gespeichert, aber nicht bei der Übergabe weitergegeben.
class Einstellungen extends ChangeNotifier {
  Einstellungen._(this._repo, this._dunkel);

  static const _schluesselDunkel = 'dunkelmodus';

  final ZugInfoRepository _repo;
  bool _dunkel;

  static Future<Einstellungen> laden(ZugInfoRepository repo) async {
    // Vorgabe Rocco: Dunkelmodus ist Standard.
    final dunkel = await repo.einstellung(_schluesselDunkel) ?? '1';
    return Einstellungen._(repo, dunkel == '1');
  }

  bool get dunkelmodus => _dunkel;
  ThemeMode get themeMode => _dunkel ? ThemeMode.dark : ThemeMode.light;

  Future<void> setzeDunkelmodus(bool an) async {
    _dunkel = an;
    notifyListeners();
    await _repo.setzeEinstellung(_schluesselDunkel, an ? '1' : '0');
  }

}
