import 'core/ai/gemini_ai.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app/auth_gate.dart';
import 'core/data/auth_gateway.dart';
import 'features/fiche/fiche_page.dart';
import 'features/relay/relay_sheet.dart';
import 'features/settings/settings_screen.dart';
import 'features/watch/watch_sync.dart';
import 'features/welcome/welcome.dart';
import 'demo/demo_session.dart';
import 'firebase_options.dart';

/// Démo (données d'exemple, sans serveur) : `--dart-define=DEMO=true`.
const _demo = bool.fromEnvironment('DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final options = DefaultFirebaseOptions.currentPlatform;
  if (_demo || options == null) {
    // Simulations de l'étape 3 : ?relais=koko&fiche=cocon&heure=17
    final q = Uri.base.queryParameters;
    relayLook = RelayLook.values.asNameMap()[q['relais']] ?? relayLook;
    ficheLook = FicheLook.values.asNameMap()[q['fiche']] ?? ficheLook;
    final t0 = DateTime.now();
    final h = int.tryParse(q['heure'] ?? '');
    final t1 = h == null ? t0 : DateTime(2026, 12, 31, h, 35);
    runApp(
      WelcomeGate(
        child: DemoHost(
          first: await createDemoSession(
            clock: () => t1.add(DateTime.now().difference(t0)),
          ),
        ),
      ),
    );
    return;
  }
  await Firebase.initializeApp(options: options);
  final firestore = FirebaseFirestore.instance;
  // Tout reste consultable et modifiable hors connexion.
  firestore.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
  startWatchLink().ignore();
  runApp(
    WelcomeGate(
      child: AuthGate(
        ai: GeminiAi(),
        auth: FirebaseAuthGateway(FirebaseAuth.instance),
        firestore: firestore,
      ),
    ),
  );
}
