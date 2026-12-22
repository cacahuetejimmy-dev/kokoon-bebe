import 'package:material_ui/material_ui.dart';

import '../features/agenda/agenda_screen.dart';
import '../features/consultation/consultation_screen.dart';
import '../features/dossier/dossier_screen.dart';
import '../features/guest/guest_home.dart';
import '../features/koko/koko_buddy.dart';
import '../features/home/home_screen.dart';
import '../features/questions/questions_screen.dart';
import '../features/sos/sos_screen.dart';
import '../features/reminders/reminder_sync.dart';
import '../features/widgets/home_widget_sync.dart';
import 'haptics.dart';
import 'stethoscope_icon.dart';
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

class _ShellState extends State<_Shell> with SingleTickerProviderStateMixin {
  String _tab = 'home';

  /// Glissement de la page quand on change d'onglet (-1 gauche, 1 droite).
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );
  double _dir = 0;

  void _go(List<String> order, String to) {
    if (to == _tab) return;
    final a = order.indexOf(_tab), b = order.indexOf(to);
    _dir = a < 0 || b < 0 ? 0 : (b > a ? 1 : -1);
    Haptics.tap(context);
    setState(() => _tab = to);
    if (SessionScope.of(context).prefs.animations) _slide.forward(from: 0);
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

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
            child: StethoscopeIcon(color: Colors.white),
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
          onTap: () => _go([for (final t in tabs) t.$1], t.$1),
          child: Semantics(
            selected: selected,
            button: true,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  padding: EdgeInsets.symmetric(
                    horizontal: selected ? 16 : 12,
                    vertical: selected ? 4 : 3,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? KColors.accent.withValues(
                            alpha: KColors.dark ? 0.45 : 0.16,
                          )
                        : null,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: AnimatedScale(
                    scale: selected ? 1.3 : 1,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutBack,
                    child: IconTheme(
                      data: IconThemeData(
                        color: selected ? KColors.accent : KColors.ink,
                        size: 22,
                      ),
                      child: selected ? (d.selectedIcon ?? d.icon) : d.icon,
                    ),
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
          GestureDetector(
            // Glisser à gauche / à droite pour passer d'un onglet à l'autre.
            onHorizontalDragEnd: (e) {
              final v = e.primaryVelocity ?? 0;
              if (v.abs() < 500) return;
              final next = index + (v < 0 ? 1 : -1);
              if (next < 0 || next >= tabs.length) return;
              _go([for (final t in tabs) t.$1], tabs[next].$1);
            },
            child: AnimatedBuilder(
              animation: _slide,
              builder: (context, child) {
                final t = Curves.easeOutCubic.transform(_slide.value);
                return Opacity(
                  opacity: 0.4 + 0.6 * t,
                  child: FractionalTranslation(
                    translation: Offset(_dir * 0.12 * (1 - t), 0),
                    child: child,
                  ),
                );
              },
              child: IndexedStack(
                index: index,
                children: [for (final t in tabs) t.$2],
              ),
            ),
          ),
          Positioned.fill(child: KokoBuddy(page: tabs[index].$1)),
          Offstage(child: ReminderSync(demo: widget.demo)),
          Offstage(child: HomeWidgetSync(demo: widget.demo)),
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
                child: const StethoscopeIcon(size: 40, color: Colors.white),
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
