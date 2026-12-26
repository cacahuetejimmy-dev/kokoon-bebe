import 'dart:async';
import 'dart:math' as math;

import '../features/coach/coach.dart';

import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../features/agenda/agenda_screen.dart';
import '../features/consultation/consultation_screen.dart';
import '../features/dossier/dossier_screen.dart';
import '../features/guest/guest_home.dart';
import '../features/koko/koko_buddy.dart';
import '../features/koko/koko_nav.dart';
import '../features/home/home_screen.dart';
import '../features/journal/journal_card.dart';
import '../features/questions/questions_screen.dart';
import '../features/sos/sos_screen.dart';
import '../features/reminders/reminder_sync.dart';
import '../features/welcome/demo_tour.dart';
import '../features/watch/watch_sync.dart';
import '../features/widgets/home_widget_sync.dart';
import '../core/models/family.dart';
import 'haptics.dart';
import 'landscape.dart';
import 'stethoscope_icon.dart';
import 'prefs.dart';
import 'session.dart';
import 'theme.dart';
import 'koko_snack.dart';

class KokoonApp extends StatefulWidget {
  const KokoonApp({
    super.key,
    required this.session,
    this.onExitDemo,
    this.lesson,
  });
  final AppSession session;

  /// Leçon à lancer dès l'ouverture (démo ouverte pour une leçon).
  final Lesson? lesson;

  /// Renseigné en mode démo (ouvert depuis les Réglages) : bandeau « Quitter ».
  final VoidCallback? onExitDemo;

  @override
  State<KokoonApp> createState() => _KokoonAppState();
}

class _KokoonAppState extends State<KokoonApp> {
  /// Suit les pages ouvertes pour que Koko accompagne partout.
  late final _nav = KokoNav()..demo = widget.onExitDemo != null;

  @override
  void initState() {
    super.initState();
    if (widget.lesson != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => Future<void>.delayed(const Duration(milliseconds: 600), () {
          if (mounted) _nav.lesson.value = widget.lesson;
        }),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    return SessionScope(
      session: session,
      child: KokoNavScope(
        nav: _nav,
        child: _LookListener(
          prefs: session.prefs,
          builder: (look) => kokoonMaterialApp(
            home: session.me.isParent
                ? _Shell(demo: widget.onExitDemo != null)
                : const GuestHome(),
            look: look,
            onExitDemo: widget.onExitDemo,
            nav: session.me.isParent ? _nav : null,
          ),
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
  KokoNav? nav,
}) => MaterialApp(
  title: 'Kokoon Bébé',
  navigatorKey: nav?.navigatorKey,
  navigatorObservers: [?nav],
  debugShowCheckedModeBanner: false,
  theme: kokoonTheme(look),
  locale: const Locale('fr'),
  supportedLocales: const [Locale('fr')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  // Sur un grand écran (web), l'app garde une largeur de téléphone ; couchée,
  // elle prend tout l'écran.
  builder: (context, page) {
    // Koko flotte au-dessus de toutes les pages (parents seulement).
    final child = nav == null
        ? page
        : Stack(
            children: [
              page!,
              const Positioned.fill(child: KokoBuddy()),
              // Leçon en cours : doigt animé sur le bon bouton.
              Positioned.fill(
                child: ValueListenableBuilder<Lesson?>(
                  valueListenable: nav.lesson,
                  builder: (context, l, _) => l == null
                      ? const SizedBox.shrink()
                      : CoachOverlay(
                          key: ValueKey(l.id),
                          lesson: l,
                          pointer:
                              CoachPointer.values[SessionScope.of(context)
                                  .prefs
                                  .coachPointer
                                  .clamp(0, 3)],
                          onClose: () => nav.lesson.value = null,
                        ),
                ),
              ),
            ],
          );
    return LandscapeFullscreen(
      child: ColoredBox(
        color: KColors.frame,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: Land.of(context) ? double.infinity : 480,
            ),
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(look.textScale),
                disableAnimations:
                    !look.animations ||
                    MediaQuery.of(context).disableAnimations,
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
    );
  },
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

  /// Garde les onglets (saisies, défilement) quand on tourne le téléphone.
  final _pages = GlobalKey();

  /// Visite guidée pas à pas, proposée à l'ouverture de la démo.
  late bool _tour = widget.demo && DemoTour.enabled;
  KokoNav? _navTour;

  /// Une leçon remplace la visite guidée (une seule aide à la fois).
  void _lessonStarted() {
    if (mounted && _tour && _navTour?.lesson.value != null) {
      setState(() => _tour = false);
    }
  }

  void _home() {
    if (mounted) setState(() => _tab = 'home');
  }

  void _startTour() {
    if (!mounted) return;
    setState(() {
      _tour = true;
      _tab = 'home';
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nav = KokoNav.of(context);
    if (nav != _navTour) {
      _navTour?.tourRequest.removeListener(_startTour);
      _navTour?.goHome.removeListener(_home);
      _navTour?.lesson.removeListener(_lessonStarted);
      _navTour = nav;
      nav?.tourRequest.addListener(_startTour);
      nav?.goHome.addListener(_home);
      nav?.lesson.addListener(_lessonStarted);
    }
  }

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

  StreamSubscription<Uri?>? _widgetTaps;
  StreamSubscription<List<Member>>? _members;

  /// Raccourcis des widgets : kokoon://consult, meal, sleep, diaper.
  Future<void> _fromWidget(Uri? uri) async {
    if (uri == null || !mounted) return;
    final s = SessionScope.of(context);
    final child = s.selectedChildId.value;
    switch (uri.host) {
      case 'consult':
        startConsultationFromShortcut(context);
      case 'meal' || 'sleep' || 'diaper':
        if (child == null) return;
        setState(() => _tab = 'home');
        await journalShortcut(context, child, uri.host);
    }
  }

  @override
  void dispose() {
    _widgetTaps?.cancel();
    _members?.cancel();
    _navTour?.tourRequest.removeListener(_startTour);
    _navTour?.goHome.removeListener(_home);
    _navTour?.lesson.removeListener(_lessonStarted);
    _slide.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // « Papa » / « Maman » plutôt que les prénoms des parents.
      final s = SessionScope.of(context);
      FamilyWords.learn([s.me]);
      try {
        _members = s.family
            .watchMembers(s.familyId)
            .listen((m) => FamilyWords.learn(m), onError: (Object _) {});
      } catch (_) {}
      if (HomeWidgetSync.supported && !widget.demo) {
        HomeWidget.initiallyLaunchedFromHomeWidget()
            .then(_fromWidget)
            .catchError((_) {});
        _widgetTaps = HomeWidget.widgetClicked.listen(
          _fromWidget,
          onError: (Object _) {},
        );
      }
      SessionScope.of(context).errors.errors.listen((e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(KokoSnackBar(content: Text(e.message)));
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
    // Koko (au-dessus de l'app) sait sur quel onglet on est.
    final nav = KokoNav.of(context);
    if (nav != null) {
      final tab = tabs[index].$1, tour = _tour;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        nav.tab.value = tab;
        nav.tourActive.value = tour;
      });
    }
    final half = (tabs.length + 1) ~/ 2;
    // Couché, les cases sont moins hautes.
    final land = Land.of(context), big = land ? 38.0 : 62.0;
    Widget item(int i) {
      final t = tabs[i];
      final selected = i == index;
      final d = t.$3;
      return Expanded(
        child: CoachTarget(
          id: 'tab-${t.$1}',
          child: InkResponse(
            radius: 30,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            onTap: () => _go([for (final t in tabs) t.$1], t.$1),
            child: Semantics(
              selected: selected,
              button: true,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // L'onglet actif devient un grand rond, de la taille du
                  // bouton Consulter, qui sort de la barre.
                  SizedBox(
                    height: land ? big : 30,
                    child: OverflowBox(
                      maxHeight: 120,
                      maxWidth: 120,
                      alignment: Alignment.bottomCenter,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 320),
                        // Pas d'effet rebond ici : il donnerait une ombre négative.
                        curve: Curves.easeOutCubic,
                        width: selected ? big : 44,
                        height: selected ? big : 30,
                        transform: Matrix4.translationValues(
                          0,
                          selected && !land ? -4 : 0,
                          0,
                        ),
                        transformAlignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected ? KColors.accent : Colors.transparent,
                          borderRadius: BorderRadius.circular(
                            selected ? big / 2 : 15,
                          ),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: KColors.accent.withValues(
                                      alpha: 0.4,
                                    ),
                                    blurRadius: 14,
                                    offset: const Offset(0, 5),
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: IconTheme(
                            data: IconThemeData(
                              color: selected ? Colors.white : KColors.ink,
                              size: selected ? big / 2 : 22,
                            ),
                            child: selected
                                ? (d.selectedIcon ?? d.icon)
                                : d.icon,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: land ? 1 : 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      d.label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: selected ? KColors.sageDark : KColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final pages = Stack(
      key: _pages,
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
        if (_tour)
          Positioned.fill(
            child: DemoTour(
              onTab: (t) {
                if (tabs.any((x) => x.$1 == t)) {
                  _go([for (final x in tabs) x.$1], t);
                }
              },
              onClose: () => setState(() => _tour = false),
            ),
          ),
        Offstage(child: ReminderSync(demo: widget.demo)),
        Offstage(child: HomeWidgetSync(demo: widget.demo)),
        Offstage(child: WatchSync(demo: widget.demo)),
      ],
    );
    if (Land.of(context)) {
      return Scaffold(
        // Le clavier ne doit pas tasser le menu.
        resizeToAvoidBottomInset: false,
        body: LandSide(
          right: false,
          width: Land.railWidth,
          side: _SideMenu(
            items: [
              for (var i = 0; i < half; i++) item(i),
              const _SideConsult(),
              for (var i = half; i < tabs.length; i++) item(i),
            ],
          ),
          child: pages,
        ),
      );
    }
    return Scaffold(
      body: pages,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(top: 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CoachTarget(
              id: 'consult-btn',
              child: SizedBox(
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
        padding: const EdgeInsets.symmetric(horizontal: 10),
        shape: const CircularNotchedRectangle(),
        elevation: KColors.depth ? 18 : 0,
        shadowColor: KColors.dark ? Colors.black : KColors.accent,
        notchMargin: 6,
        child: Row(
          children: [
            for (var i = 0; i < half; i++) item(i),
            const SizedBox(width: 84),
            for (var i = half; i < tabs.length; i++) item(i),
            // Même nombre de cases de chaque côté pour un bouton bien centré.
            if (tabs.length.isOdd) const Spacer(),
          ],
        ),
      ),
    );
  }
}

/// Menu de l'appli en colonne, téléphone couché.
class _SideMenu extends StatelessWidget {
  const _SideMenu({required this.items});

  /// Déjà enveloppés dans des Expanded, comme dans la barre du bas.
  final List<Widget> items;

  @override
  Widget build(BuildContext context) => Material(
    color: KColors.card,
    child: SafeArea(
      // Côté page, rien à éviter.
      right: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        // Écran très bas ou grands caractères : le menu défile.
        child: LayoutBuilder(
          builder: (context, box) {
            final label = MediaQuery.textScalerOf(context).scale(17);
            final need = (items.length - 1) * (40 + label) + 56 + label;
            return SingleChildScrollView(
              child: SizedBox(
                height: math.max(box.maxHeight, need),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: items,
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _SideConsult extends StatelessWidget {
  const _SideConsult();

  @override
  Widget build(BuildContext context) => CoachTarget(
    id: 'consult-btn',
    child: Semantics(
      button: true,
      child: InkResponse(
        radius: 40,
        onTap: () => startConsultationFromShortcut(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 27,
              backgroundColor: KColors.alert,
              child: const StethoscopeIcon(size: 30, color: Colors.white),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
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
    ),
  );
}
