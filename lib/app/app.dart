import 'package:material_ui/material_ui.dart';

import '../features/agenda/agenda_screen.dart';
import '../features/consultation/consultation_screen.dart';
import '../features/dossier/dossier_screen.dart';
import '../features/guest/guest_home.dart';
import '../features/home/home_screen.dart';
import '../features/questions/questions_screen.dart';
import '../features/sos/sos_screen.dart';
import '../features/reminders/reminder_sync.dart';
import 'prefs.dart';
import 'session.dart';
import 'theme.dart';

class KokoonApp extends StatelessWidget {
  const KokoonApp({super.key, required this.session, this.onExitDemo});
  final AppSession session;

  /// Renseigné en mode démo (ouvert depuis les Réglages) : bandeau « Quitter ».
  final VoidCallback? onExitDemo;

  @override
  Widget build(BuildContext context) {
    return SessionScope(
      session: session,
      child: _LookListener(
        prefs: session.prefs,
        builder: (look) => kokoonMaterialApp(
          home: session.me.isParent
              ? _Shell(demo: onExitDemo != null)
              : const GuestHome(),
          look: look,
          onExitDemo: onExitDemo,
        ),
      ),
    );
  }
}

/// MaterialApp commun (thème, français, largeur de téléphone sur grand écran).
Widget kokoonMaterialApp({
  required Widget home,
  KLook look = const KLook(),
  VoidCallback? onExitDemo,
}) => MaterialApp(
  title: 'Kokoon Bébé',
  debugShowCheckedModeBanner: false,
  theme: kokoonTheme(look),
  locale: const Locale('fr'),
  supportedLocales: const [Locale('fr')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  // Sur un grand écran (web), l'app garde une largeur de téléphone.
  builder: (context, child) => ColoredBox(
    color: KColors.frame,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(look.textScale),
            disableAnimations:
                !look.animations || MediaQuery.of(context).disableAnimations,
          ),
          child: onExitDemo == null
              ? child!
              : Column(
                  children: [
                    Material(
                      color: KColors.hero,
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Version démo : exemples, rien n’est enregistré',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: onExitDemo,
                                child: const Text(
                                  'Quitter',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: MediaQuery.removePadding(
                        context: context,
                        removeTop: true,
                        child: child!,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    ),
  ),
  home: home,
);

/// Reconstruit toute l'app quand l'apparence change (couleurs, police…),
/// y compris les écrans déjà ouverts.
class _LookListener extends StatefulWidget {
  const _LookListener({required this.prefs, required this.builder});
  final AppPrefs prefs;
  final Widget Function(KLook look) builder;
  @override
  State<_LookListener> createState() => _LookListenerState();
}

class _LookListenerState extends State<_LookListener>
    with WidgetsBindingObserver {
  late KLook _look = _read();

  KLook _read() => widget.prefs.look(
    systemDark:
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
        Brightness.dark,
  );

  @override
  void initState() {
    super.initState();
    widget.prefs.addListener(_changed);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    widget.prefs.removeListener(_changed);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => _changed();

  void _changed() {
    final next = _read();
    if (next == _look) return;
    setState(() => _look = next);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      void mark(Element e) {
        e.markNeedsBuild();
        e.visitChildren(mark);
      }

      (context as Element).visitChildren(mark);
    });
  }

  @override
  Widget build(BuildContext context) => widget.builder(_look);
}

class _Shell extends StatefulWidget {
  const _Shell({this.demo = false});
  final bool demo;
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
        NavigationDestination(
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
    // « Consulter » n'est plus un onglet : gros bouton rond au centre.
    tabs.removeWhere((t) => t.$1 == 'consult');
    var index = tabs.indexWhere((t) => t.$1 == _tab);
    if (index < 0) index = 0;
    final half = (tabs.length + 1) ~/ 2;
    Widget item(int i) {
      final t = tabs[i];
      final selected = i == index;
      final d = t.$3;
      return Expanded(
        child: InkResponse(
          onTap: () => setState(() => _tab = t.$1),
          child: Semantics(
            selected: selected,
            button: true,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? KColors.accent.withValues(
                            alpha: KColors.dark ? 0.45 : 0.16,
                          )
                        : null,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: IconTheme(
                    data: IconThemeData(color: KColors.ink, size: 24),
                    child: selected ? (d.selectedIcon ?? d.icon) : d.icon,
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    d.label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: KColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(index: index, children: [for (final t in tabs) t.$2]),
          Offstage(child: ReminderSync(demo: widget.demo)),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(top: 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 76,
              height: 76,
              child: FloatingActionButton(
                heroTag: 'consulter',
                shape: const CircleBorder(),
                elevation: 4,
                backgroundColor: KColors.alert,
                foregroundColor: KColors.dark ? KColors.cream : Colors.white,
                tooltip: 'Consulter',
                onPressed: () => startConsultationFromShortcut(context),
                child: const Icon(Icons.mic, size: 38),
              ),
            ),
            const SizedBox(height: 2),
            GestureDetector(
              onTap: () => startConsultationFromShortcut(context),
              child: Text(
                'Consulter',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: KColors.alert,
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        color: KColors.card,
        surfaceTintColor: Colors.transparent,
        height: 72,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        shape: const CircularNotchedRectangle(),
        notchMargin: 6,
        child: Row(
          children: [
            for (var i = 0; i < half; i++) item(i),
            const SizedBox(width: 92),
            for (var i = half; i < tabs.length; i++) item(i),
            // Même nombre de cases de chaque côté pour un bouton bien centré.
            if (tabs.length.isOdd) const Spacer(),
          ],
        ),
      ),
    );
  }
}
