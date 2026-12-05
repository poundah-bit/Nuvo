import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'repository.dart';

/// Geräteeigene Einstellungen mit Standardwerten. Werden in der Datenbank
/// gespeichert, aber nicht bei der Übergabe weitergegeben.
class Einstellungen extends ChangeNotifier {
  Einstellungen._(this._repo, this._dunkel, this._texterkennung);

  static const _schluesselDunkel = 'dunkelmodus';
  static const _schluesselTexterkennung = 'texterkennung';

  final ZugInfoRepository _repo;
  bool _dunkel;
  bool _texterkennung;

  static Future<Einstellungen> laden(ZugInfoRepository repo) async {
    // Vorgabe Rocco: Dunkelmodus ist Standard.
    final dunkel = await repo.einstellung(_schluesselDunkel) ?? '1';
    final ocr = await repo.einstellung(_schluesselTexterkennung) ?? '1';
    return Einstellungen._(repo, dunkel == '1', ocr == '1');
  }

  bool get dunkelmodus => _dunkel;
  ThemeMode get themeMode => _dunkel ? ThemeMode.dark : ThemeMode.light;

  /// Handschrift zusätzlich in Text umwandeln (abschaltbar).
  bool get texterkennung => _texterkennung;

  Future<void> setzeDunkelmodus(bool an) async {
    _dunkel = an;
    notifyListeners();
    await _repo.setzeEinstellung(_schluesselDunkel, an ? '1' : '0');
  }

  Future<void> setzeTexterkennung(bool an) async {
    _texterkennung = an;
    notifyListeners();
    await _repo.setzeEinstellung(_schluesselTexterkennung, an ? '1' : '0');
  }
}
