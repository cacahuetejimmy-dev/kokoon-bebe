import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'demo/demo_session.dart';

/// Tant que le projet Firebase n'est pas créé, l'app démarre en mode
/// démonstration (base en mémoire). Le branchement Firebase remplacera
/// createDemoSession() par la vraie connexion.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final session = await createDemoSession();
  runApp(KokoonApp(session: session));
}
