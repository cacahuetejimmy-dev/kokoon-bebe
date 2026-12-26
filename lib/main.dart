import 'core/ai/gemini_ai.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app/auth_gate.dart';
import 'core/data/auth_gateway.dart';
import 'features/moment/moment_view.dart';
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
    // Simulations : ?look=ciel&moment=nuit force la présentation et l'heure.
    final q = Uri.base.queryParameters;
    homeLook = HomeLook.values.asNameMap()[q['look']] ?? homeLook;
    final at = const {
      'matin': (7, 20),
      'rdv': (9, 30),
      'journee': (15, 20),
      'soir': (18, 15),
      'nuit': (23, 50),
    }[q['moment']];
    final t0 = DateTime.now();
    final t1 = at == null ? t0 : DateTime(t0.year, t0.month, 29, at.$1, at.$2);
    runApp(
      WelcomeGate(
        child: DemoHost(
          first: await createDemoSession(
            clock: () => t1.add(DateTime.now().difference(t0)),
            rdvToday: q['moment'] == 'rdv',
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
