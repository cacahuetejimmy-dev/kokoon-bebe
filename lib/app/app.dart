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
      child: ListenableBuilder(
        listenable: session.prefs,
        builder: (context, _) => kokoonMaterialApp(
          home: session.me.isParent ? const _Shell() : const GuestHome(),
          accent: session.prefs.accentColor,
          textScale: session.prefs.textScale,
        ),
      ),
    );
  }
}

/// MaterialApp commun (thème, français, largeur de téléphone sur grand écran).
Widget kokoonMaterialApp({
  required Widget home,
  Color accent = KColors.sageDark,
  double textScale = 1,
}) => MaterialApp(
  title: 'Kokoon Bébé',
  debugShowCheckedModeBanner: false,
  theme: kokoonTheme(accent: accent),
  locale: const Locale('fr'),
  supportedLocales: const [Locale('fr')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  // Sur un grand écran (web), l'app garde une largeur de téléphone.
  builder: (context, child) => ColoredBox(
    color: const Color(0xFFEFECE0),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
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
  String _tab = 'home';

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
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: SessionScope.of(context).prefs,
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final s = SessionScope.of(context);
    final p = s.prefs;
    void openAgenda() {
      if (p.showAgenda) {
        setState(() => _tab = 'agenda');
      } else {
        Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const AgendaScreen()));
      }
    }

    // Accueil, Consulter et SOS sont toujours là ; le reste se masque dans les
    // réglages.
    final tabs = <(String, Widget, NavigationDestination)>[
      (
        'home',
        HomeScreen(onOpenAgenda: openAgenda),
        const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Accueil',
        ),
      ),
      if (p.showQuestions)
        (
          'questions',
          const QuestionsScreen(),
          const NavigationDestination(
            icon: Icon(Icons.help_outline),
            selectedIcon: Icon(Icons.help),
            label: 'Questions',
          ),
        ),
      (
        'consult',
        const SizedBox.shrink(),
        const NavigationDestination(
          icon: CircleAvatar(
            radius: 22,
            backgroundColor: KColors.alert,
            child: Icon(Icons.mic, color: Colors.white),
          ),
          label: 'Consulter',
        ),
      ),
      if (p.showAgenda)
        (
          'agenda',
          const AgendaScreen(),
          const NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event),
            label: 'RDV',
          ),
        ),
      if (p.showDossier)
        (
          'dossier',
          const DossierScreen(),
          const NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Dossier',
          ),
        ),
      (
        'sos',
        const SosScreen(),
        const NavigationDestination(
          icon: Icon(Icons.sos_outlined),
          selectedIcon: Icon(Icons.sos),
          label: 'SOS',
        ),
      ),
    ];
    var index = tabs.indexWhere((t) => t.$1 == _tab);
    if (index < 0) index = 0;
    return Scaffold(
      body: IndexedStack(index: index, children: [for (final t in tabs) t.$2]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) {
          if (tabs[i].$1 == 'consult') {
            startConsultationFromShortcut(context);
            return;
          }
          setState(() => _tab = tabs[i].$1);
        },
        destinations: [for (final t in tabs) t.$3],
      ),
    );
  }
}
