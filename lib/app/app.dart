import 'package:material_ui/material_ui.dart';

import '../features/agenda/agenda_screen.dart';
import '../features/consultation/consultation_screen.dart';
import '../features/dossier/dossier_screen.dart';
import '../features/guest/guest_home.dart';
import '../features/home/home_screen.dart';
import '../features/questions/questions_screen.dart';
import '../features/sos/sos_screen.dart';
import 'session.dart';
import 'theme.dart';

class KokoonApp extends StatelessWidget {
  const KokoonApp({super.key, required this.session});
  final AppSession session;

  @override
  Widget build(BuildContext context) {
    return SessionScope(
      session: session,
      child: kokoonMaterialApp(
        home: session.me.isParent ? const _Shell() : const GuestHome(),
      ),
    );
  }
}

/// MaterialApp commun (thème, français, largeur de téléphone sur grand écran).
Widget kokoonMaterialApp({required Widget home}) => MaterialApp(
  title: 'Kokoon Bébé',
  debugShowCheckedModeBanner: false,
  theme: kokoonTheme(),
  locale: const Locale('fr'),
  supportedLocales: const [Locale('fr')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  // Sur un grand écran (web), l'app garde une largeur de téléphone.
  builder: (context, child) => ColoredBox(
    color: const Color(0xFFEFECE0),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: child,
      ),
    ),
  ),
  home: home,
);

class _Shell extends StatefulWidget {
  const _Shell();
  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SessionScope.of(context).errors.errors.listen((e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.message)));
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onOpenAgenda: () => setState(() => _tab = 3)),
      const QuestionsScreen(),
      const SizedBox.shrink(),
      const AgendaScreen(),
      const DossierScreen(),
      const SosScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          if (i == 2) {
            startConsultationFromShortcut(context);
            return;
          }
          setState(() => _tab = i);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.help_outline),
            selectedIcon: Icon(Icons.help),
            label: 'Questions',
          ),
          NavigationDestination(
            icon: CircleAvatar(
              radius: 22,
              backgroundColor: KColors.alert,
              child: Icon(Icons.mic, color: Colors.white),
            ),
            label: 'Consulter',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event),
            label: 'RDV',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Dossier',
          ),
          NavigationDestination(
            icon: Icon(Icons.sos_outlined),
            selectedIcon: Icon(Icons.sos),
            label: 'SOS',
          ),
        ],
      ),
    );
  }
}
