import 'package:material_ui/material_ui.dart';

import 'data/repository.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = await ZugInfoRepository.oeffnen();
  runApp(ZugInfoApp(repo: repo));
}
