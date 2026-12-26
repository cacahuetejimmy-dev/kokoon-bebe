import 'package:material_ui/material_ui.dart';

import '../coach/coach.dart';
import '../agenda/agenda_screen.dart';
import '../agenda/appointment_screen.dart';
import '../agenda/month_summary.dart';
import '../consultation/consultation_screen.dart';
import '../consultation/report_screen.dart';
import '../dossier/dossier_screen.dart';
import '../evidence/evidence_viewer.dart';
import '../fiche/fiche_screen.dart';
import '../help/help_screen.dart';
import '../journal/prep_summary_screen.dart';
import '../settings/settings_screen.dart';
import '../treatments/treatments_screen.dart';

/// Où se trouve la personne dans l'app, pour que Koko la suive partout :
/// onglet du menu du bas, écran ouvert par-dessus, fenêtre ouverte.
/// Une par app (la démo ouverte depuis les Réglages a la sienne).
class KokoNav extends NavigatorObserver {
  KokoNav() {
    tab.addListener(_refresh);
  }

  static KokoNav? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<KokoNavScope>()?.nav;

  /// Clé du navigateur principal (actions de Koko depuis la surcouche).
  final navigatorKey = GlobalKey<NavigatorState>();

  /// Onglet du menu du bas (home, questions, agenda, dossier, sos).
  final tab = ValueNotifier<String>('home');

  /// Leçon « montrez-moi » en cours (doigt qui montre où appuyer).
  final lesson = ValueNotifier<Lesson?>(null);

  /// Vrai dans la démo ouverte depuis les Réglages.
  bool demo = false;

  /// Demande de retour à l'onglet Accueil (début d'une leçon).
  final goHome = ValueNotifier<int>(0);

  /// Demande de visite guidée (Aide, Koko) : le menu l'écoute.
  final tourRequest = ValueNotifier<int>(0);

  /// Visite guidée en cours : Koko lui laisse la place.
  final tourActive = ValueNotifier<bool>(false);

  /// Page vue par Koko : l'onglet, ou l'écran ouvert par-dessus,
  /// ou `hidden` (fenêtre, consultation en cours…).
  final page = ValueNotifier<String>('home');

  /// Vrai quand on est sur un onglet du menu du bas (pas d'écran par-dessus).
  bool onShell = true;

  final _routes = <Route<dynamic>>[];

  void _refresh() {
    final r = _routes;
    String next;
    if (r.isNotEmpty && r.last is! PageRoute) {
      next = 'hidden'; // Fenêtre ou feuille ouverte.
    } else {
      final pages = r.whereType<PageRoute<dynamic>>().toList();
      onShell = pages.length <= 1;
      next = onShell ? tab.value : _name(pages.last);
    }
    if (page.value != next) page.value = next;
  }

  /// Nom de page à partir de l'écran ouvert (types comparés directement :
  /// les noms de classes sont raccourcis dans la version web).
  String _name(PageRoute<dynamic> route) {
    Widget? w;
    if (route is MaterialPageRoute) {
      final ctx = navigatorKey.currentContext ?? route.navigator?.context;
      if (ctx != null) {
        try {
          w = route.builder(ctx);
        } catch (_) {}
      }
    }
    return switch (w) {
      AppointmentScreen() => 'rdv',
      ConsultationScreen() || DemoHost() => 'hidden',
      PrepSummaryScreen() => 'synthese',
      ReportScreen() => 'compte-rendu',
      EvidenceViewer() => 'preuve',
      SettingsScreen() => 'reglages',
      AgendaScreen() => 'agenda',
      DossierScreen() => 'dossier',
      TreatmentsScreen() => 'traitements',
      MonthSummaryScreen() => 'bilan',
      HelpScreen() => 'aide',
      FicheScreen() => 'fiche',
      _ => 'detail',
    };
  }

  void _later() => WidgetsBinding.instance.addPostFrameCallback((_) {
    _refresh();
  });

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.add(route);
    _later();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _later();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _later();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (newRoute != null) {
      if (i >= 0) {
        _routes[i] = newRoute;
      } else {
        _routes.add(newRoute);
      }
    }
    _later();
  }
}

class KokoNavScope extends InheritedWidget {
  const KokoNavScope({super.key, required this.nav, required super.child});
  final KokoNav nav;
  @override
  bool updateShouldNotify(KokoNavScope old) => old.nav != nav;
}
