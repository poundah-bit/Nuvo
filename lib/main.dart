import 'package:material_ui/material_ui.dart';

import 'data/einstellungen.dart';
import 'data/repository.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = await ZugInfoRepository.oeffnen();
  final einstellungen = await Einstellungen.laden(repo);
  runApp(ZugInfoApp(repo: repo, einstellungen: einstellungen));
}
