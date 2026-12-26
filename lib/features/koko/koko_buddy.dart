import 'dart:math' as math;

import '../help/help_screen.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/haptics.dart';
import '../../app/landscape.dart';
import '../../app/prefs.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../agenda/add_appointment_sheet.dart';
import '../agenda/agenda_logic.dart';
import '../agenda/appointment_screen.dart';
import '../agenda/month_summary.dart';
import '../agenda/pediatric_builder.dart';
import '../family_data/family_data.dart';
import '../questions/add_question_sheet.dart';
import '../questions/frequent_questions.dart';
import '../journal/prep_summary_screen.dart';
import 'koko_avatar.dart';
import 'age_tips.dart';
import 'koko_help.dart';
import 'koko_nav.dart';
import 'koko_spot.dart';
import '../consultation/consultation_screen.dart';
import '../settings/settings_screen.dart';
import '../reminders/reminder_plan.dart';
import '../treatments/treatments_screen.dart';
import '../agenda/care_tab.dart' show hm;
import '../../core/models/treatment.dart' show Giver, DoseSlotInfo;

/// Ce que Koko propose de faire en un geste.
enum BuddyAction {
  frequentQuestions,
  addQuestion,
  openNextRdv,
  addRdv,
  monthSummary,
  prepSummary,
  help,
  consult,
  settings,
  faq,
  tour,
  treatments,
  none,
}

class BuddyTip {
  const BuddyTip(this.text, {this.cta, this.action = BuddyAction.none});
  final String text;
  final String? cta;
  final BuddyAction action;
}

/// Ce que Koko dit d'un rappel arrivé sur le téléphone.
BuddyTip noticeTip(ReminderNotice n) {
  final more = n.count > 1
      ? ' (et ${n.count - 1} autre${n.count > 2 ? 's' : ''} rappel${n.count > 2 ? 's' : ''})'
      : '';
  final body = n.body.isEmpty ? '' : ' ${n.body}';
  return switch (n.kind) {
    ReminderKind.dose => BuddyTip(
      'Rappel de traitement : ${n.title}.$body$more',
      cta: 'Voir la prise',
      action: BuddyAction.treatments,
    ),
    ReminderKind.appointment => BuddyTip(
      'Rappel : ${n.title}.$body$more',
      cta: 'Voir le RDV',
      action: BuddyAction.openNextRdv,
    ),
    ReminderKind.leave => BuddyTip('Rappel : ${n.title}.$body$more'),
  };
}

/// Conseils de Koko pour une page, du plus utile au plus calme.
/// Uniquement de l'organisation, jamais d'avis médical.
List<BuddyTip> buddyTips(
  String page, {
  required String childName,
  required int ageMonths,
  required PediatricOverview o,
  required FamilyData data,
  required String childId,
  int? ageDays,
  bool more = false,
}) {
  final tips = <BuddyTip>[];
  // Repères officiels selon l'âge (sources citées, jamais de diagnostic).
  final official = [
    for (final t in ageTipTexts(ageMonths, ageDays ?? ageMonths * 30))
      BuddyTip(t),
  ];
  final next = o.nextPediatric;
  final pending = next == null ? <Object>[] : o.openFor(next);
  switch (page) {
    case 'questions':
      if (next != null && pending.isEmpty) {
        tips.add(
          BuddyTip(
            'RDV pédiatre ${frDayShort(next.scheduledAt)} et aucune question '
            'pour l’instant. Je vous montre celles que les parents posent le '
            'plus à $ageMonths mois ?',
            cta: 'Questions fréquentes',
            action: BuddyAction.frequentQuestions,
          ),
        );
      } else if (pending.isNotEmpty) {
        final important = o.openFor(next!).where((q) => q.important).length;
        tips.add(
          BuddyTip(
            important == 0
                ? '${pending.length} question${pending.length > 1 ? 's' : ''} prête${pending.length > 1 ? 's' : ''}. '
                      'Marquez la plus importante : elle passera en premier.'
                : '${pending.length} question${pending.length > 1 ? 's' : ''} prête${pending.length > 1 ? 's' : ''} '
                      'pour le RDV du ${frDayShort(next.scheduledAt).replaceAll('.', '')}. Le jour J, '
                      'tout est dans Consulter.',
          ),
        );
      }
      if (next != null) {
        tips.add(
          const BuddyTip(
            'J’ai relu le journal depuis le dernier RDV : repas, sommeil, '
            'couches, fièvre. Je vous fais la synthèse et je propose des questions ?',
            cta: 'Voir la synthèse',
            action: BuddyAction.prepSummary,
          ),
        );
      }
      tips.add(
        const BuddyTip(
          'Une idée en tête, même au milieu de la nuit ? Notez-la '
          'tout de suite, je la garde pour le RDV.',
          cta: 'Noter',
          action: BuddyAction.addQuestion,
        ),
      );
      tips.add(
        const BuddyTip(
          'Je peux compléter votre liste avec des questions adaptées à son âge.',
          cta: 'Voir',
          action: BuddyAction.frequentQuestions,
        ),
      );
    case 'agenda':
      final n = o.next;
      if (n != null && n.scheduledAt.difference(data.now).inDays <= 7) {
        final days =
            DateTime(n.scheduledAt.year, n.scheduledAt.month, n.scheduledAt.day)
                .difference(
                  DateTime(data.now.year, data.now.month, data.now.day),
                )
                .inDays;
        tips.add(
          BuddyTip(
            '${days == 0
                ? 'RDV aujourd’hui'
                : days == 1
                ? 'RDV demain'
                : 'RDV dans $days jours'} : '
            '${o.whoOf(n)} à ${frTime(n.scheduledAt)}.'
            '${n.withVaccine ? ' Patchs 1 h avant et vaccins à sortir du frigo.' : ''}',
            cta: 'Préparer',
            action: BuddyAction.openNextRdv,
          ),
        );
      }
      final m = monthSummary(data, childId, data.now);
      final away = m.careDays.entries
          .where((e) => e.key.name != 'parents')
          .fold(0, (a, e) => a + e.value);
      tips.add(
        BuddyTip(
          'Ce mois-ci pour $childName : $away jour${away > 1 ? 's' : ''} de garde '
          'et ${m.appointments} RDV. Le détail est dans le bilan.',
          cta: 'Bilan du mois',
          action: BuddyAction.monthSummary,
        ),
      );
      tips.add(
        const BuddyTip(
          'Un RDV pris au téléphone ? Ajoutez-le tout de suite : je '
          'prépare les rappels et la liste de questions.',
          cta: 'Ajouter un RDV',
          action: BuddyAction.addRdv,
        ),
      );
    case 'dossier':
      tips.add(
        const BuddyTip(
          'Une ordonnance papier ? Prenez-la en photo à la fin du RDV : '
          'je la range et je propose le planning des prises.',
        ),
      );
      tips.add(
        const BuddyTip(
          'Un point bizarre sur la courbe ? Touchez la mesure pour la '
          'corriger ou la retirer.',
          cta: 'Aide du dossier',
          action: BuddyAction.help,
        ),
      );
      tips.add(
        const BuddyTip(
          'Les comptes-rendus de tous les RDV passés sont dans l’onglet '
          'Consultations, et les photos ou vidéos dans Preuves.',
        ),
      );
    case 'home':
      // Une prise des parents est passée et pas cochée : en premier.
      final late = data
          .dosesOn(null, data.now)
          .where(
            (d) =>
                d.given == null &&
                d.giver == Giver.parents &&
                d.due.isBefore(data.now) &&
                data.now.difference(d.due).inHours < 4,
          )
          .lastOrNull;
      if (late != null) {
        tips.add(
          BuddyTip(
            'Prise ${late.plan.slot.label.toLowerCase()} de '
            '${late.treatment.medication} (${hm(late.due.hour * 60 + late.due.minute)}) '
            'pas encore cochée. Une fois donnée, cochez-la pour que tout le '
            'monde le voie.',
            cta: 'Voir la prise',
            action: BuddyAction.treatments,
          ),
        );
      }
      if (next != null) {
        tips.add(
          BuddyTip(
            'Prochain pédiatre ${frDayShort(next.scheduledAt)}. Je résume '
            'le journal depuis le dernier RDV et je propose des questions ?',
            cta: 'Voir la synthèse',
            action: BuddyAction.prepSummary,
          ),
        );
      }
      tips.add(
        const BuddyTip(
          'Un biberon, une tétée, un dodo ? Notez-le d’un geste ici : '
          'je m’en sers pour préparer le prochain RDV.',
        ),
      );
      tips.add(
        const BuddyTip(
          'Le jour du RDV, touchez le stéthoscope rouge : accord, '
          'questions, enregistrement et compte-rendu.',
          cta: 'Consulter',
          action: BuddyAction.consult,
        ),
      );
      tips.add(
        const BuddyTip(
          'Nouvelle dans l’appli ? Je vous fais la visite en 8 étapes, '
          'onglet par onglet. Et l’aide répond à vos « comment faire ».',
          cta: 'Visite guidée',
          action: BuddyAction.tour,
        ),
      );
    case 'sos':
      tips.add(
        const BuddyTip(
          'En cas de doute, appelez le 15. Ici je vous aide seulement à '
          'appeler vite : je ne remplace pas un avis médical.',
        ),
      );
      tips.add(
        const BuddyTip(
          'Un numéro se compose d’un seul toucher. Gardez le carnet de '
          'santé à portée de main pendant l’appel.',
        ),
      );
    case 'rdv':
      tips.add(
        const BuddyTip(
          'Cochez « Avant de partir » au fur et à mesure : l’autre parent '
          'voit aussi ce qui est prêt.',
        ),
      );
      if (next != null) {
        tips.add(
          const BuddyTip(
            'Je peux résumer le journal depuis le dernier RDV et vous '
            'proposer des questions pour celui-ci.',
            cta: 'Voir la synthèse',
            action: BuddyAction.prepSummary,
          ),
        );
      }
      tips.add(
        const BuddyTip(
          'Le jour J, touchez Consulter : je retrouve ce RDV, ses '
          'questions, et j’enregistre si le médecin est d’accord.',
        ),
      );
    case 'synthese':
      tips.add(
        const BuddyTip(
          'Ajoutez les questions qui vous parlent : elles iront dans la '
          'liste du RDV. C’est un résumé de vos notes, pas un avis médical.',
        ),
      );
    case 'compte-rendu':
      tips.add(
        const BuddyTip(
          'Une ordonnance ? Prenez-la en photo ici : je lis les '
          'médicaments et je propose le planning, à vérifier par vous.',
        ),
      );
      tips.add(
        const BuddyTip(
          'Un chiffre manque ? Laissez vide : je vous rappellerai de '
          'compléter plus tard.',
        ),
      );
    case 'preuve':
      tips.add(
        const BuddyTip(
          'Rattachez cette preuve au bon RDV : je la ressortirai le jour '
          'de la consultation.',
        ),
      );
    case 'aide':
      tips.add(
        const BuddyTip(
          'Tapez un mot dans la recherche (tétée, vaccin, garde…) : je '
          'vous montre la bonne réponse. Ou laissez-moi vous faire la visite.',
          cta: 'Visite guidée',
          action: BuddyAction.tour,
        ),
      );
    case 'reglages':
      tips.add(
        const BuddyTip(
          'Une question sur l’appli ? Toutes les réponses sont dans l’aide, '
          'avec une recherche.',
          cta: 'Ouvrir l’aide',
          action: BuddyAction.faq,
        ),
      );
      tips.add(
        const BuddyTip(
          'Je parle trop, ou pas assez ? Rubrique Assistant : vous pouvez '
          'me rendre discret, très présent, ou me masquer.',
        ),
      );
    case 'traitements':
      tips.add(
        const BuddyTip(
          'Chaque prise cochée l’est pour tout le monde : pas de double '
          'dose entre parents, nounou ou crèche.',
        ),
      );
    case 'fiche':
      tips.add(
        const BuddyTip(
          'Écartez deux doigts pour agrandir la page. Elle ne contient que ce '
          'que vous avez noté : relisez-la avant de la partager.',
        ),
      );
    case 'bilan':
      tips.add(
        const BuddyTip(
          'Les jours de fermeture comptent seulement du lundi au '
          'vendredi : un week-end n’est pas une fermeture.',
        ),
      );
    default:
      tips.add(
        const BuddyTip(
          'Comment faire ceci ou cela ? Toutes les réponses sont dans l’aide.',
          cta: 'Aide',
          action: BuddyAction.faq,
        ),
      );
      tips.add(
        const BuddyTip(
          'Je reste là si besoin. Je gêne ? Faites-moi glisser, ou '
          'touchez-moi pour un conseil.',
        ),
      );
  }
  switch (page) {
    case 'home':
      tips.insertAll(tips.isEmpty ? 0 : 1, official);
    case 'questions' || 'dossier' || 'rdv':
      tips.insertAll(tips.isEmpty ? 0 : 1, more ? official : official.take(2));
    default:
      if (more) tips.addAll(official.take(2));
  }
  return tips;
}

/// Conseil quand on pose Koko sur une zone de l'écran (voir KokoSpot).
/// Organisation de l'appli et repères officiels cités, jamais d'avis médical.
BuddyTip? spotTip(
  String topic, {
  required int ageMonths,
  required int ageDays,
  required PediatricOverview o,
}) {
  final official = ageTipTexts(ageMonths, ageDays);
  String? find(String word) =>
      official.where((t) => t.contains(word)).firstOrNull;
  return switch (topic) {
    'journal' => BuddyTip(
      'Ici, le journal : tétées, biberons, dodos, couches. Chaque note me '
      'sert pour la synthèse avant le RDV.'
      '${find('dormir') == null ? '' : '\n\n${find('dormir')}'}',
    ),
    'prochain-rdv' => BuddyTip(
      o.nextPediatric == null
          ? 'Le prochain RDV s’affiche ici. Touchez la carte pour le préparer.'
          : 'Le prochain RDV : le pourcentage monte quand les questions et '
                'le mémo sont prêts. Je vous résume le journal pour lui ?',
      cta: o.nextPediatric == null ? null : 'Voir la synthèse',
      action: o.nextPediatric == null
          ? BuddyAction.none
          : BuddyAction.prepSummary,
    ),
    'meteo' => const BuddyTip(
      'La météo du jour et la tenue qui va avec. Touchez pour voir heure par '
      'heure et les conseils. Touchez sa nuque pendant la sortie : si elle '
      'est mouillée, enlevez une couche.\n(Source : Institut national de '
      'santé publique du Québec)',
    ),
    'garde' => const BuddyTip(
      'La garde du jour : qui dépose, qui récupère, et quand partir du '
      'travail. La semaine type se règle dans RDV > Garde.',
    ),
    'traitements' => const BuddyTip(
      'Les prises du jour. Une prise cochée l’est pour tout le monde : pas '
      'de double dose. Les doses, c’est toujours l’ordonnance qui les donne.',
    ),
    'avant-rdv' => const BuddyTip(
      'Le mémo vaccin : cochez au fur et à mesure, l’autre parent voit '
      'ce qui est prêt. Les patchs se posent 45 min à 1 h avant.',
    ),
    'vaccins' => const BuddyTip(
      'Les vaccins : touchez le rond pour cocher un vaccin fait et noter '
      'le lot. Le calendrier officiel est aussi dans le carnet de santé.',
    ),
    'croissance' => const BuddyTip(
      'Les courbes de poids, taille et tour de tête. Touchez un point pour '
      'le corriger. C’est le pédiatre qui interprète la courbe.',
    ),
    'consultations' => const BuddyTip(
      'Tous les comptes-rendus des RDV passés. Touchez-en un pour relire '
      'les réponses, consignes et ordonnances.',
    ),
    'documents' => const BuddyTip(
      'Ordonnances et documents : prenez-les en photo, je les range ici '
      'pour les remontrer à un autre médecin.',
    ),
    'preuves' => const BuddyTip(
      'Les preuves sont datées et rattachées à un RDV : je les ressors le '
      'jour de la consultation.',
    ),
    _ => null,
  };
}

/// Koko flotte au-dessus de toutes les pages de l'app : il saute d'une
/// place à l'autre quand on change de page, donne un conseil avec une
/// action, et se laisse pousser s'il gêne. Sa présence se règle dans
/// Réglages > Assistant (masqué, discret, normal, très présent).
class KokoBuddy extends StatefulWidget {
  const KokoBuddy({super.key});

  /// Les tests de parcours le coupent (il a son propre test).
  static bool enabled = true;

  @override
  State<KokoBuddy> createState() => _KokoBuddyState();
}

class _KokoBuddyState extends State<KokoBuddy> with TickerProviderStateMixin {
  /// Saut de page en page : Koko suit la personne.
  late final _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
    value: 1,
  );

  /// Koko vit en continu : il se balance, respire, salue de temps en temps.
  late final _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5200),
  );

  /// Pendant qu'on le tient : il grossit un peu et penche selon le geste.
  bool _held = false;
  double _tilt = 0;

  /// Dernière position affichée (haut-gauche de Koko), pour sauter d'ici.
  Offset? _shown;
  Offset? _fromPos;

  /// Rangé d'un appui long : seule une languette reste au bord de l'écran.
  bool _gone = false;

  void _setGone(bool v) {
    Haptics.tap(context);
    setState(() {
      _gone = v;
      _open = !v && _level.index >= KokoLevel.normal.index;
      _spotTopic = null;
    });
    _arm();
  }

  /// Languette pour faire revenir Koko.
  Widget _peek(BuildContext context, AppPrefs p, double bottom) => Align(
    alignment: Alignment.bottomRight,
    child: Padding(
      padding: EdgeInsets.only(bottom: bottom + 8),
      child: Semantics(
        button: true,
        label: 'Faire revenir ${p.kokoName}',
        child: GestureDetector(
          onTap: () => _setGone(false),
          child: Container(
            width: 34,
            height: 52,
            decoration: BoxDecoration(
              color: KColors.card,
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(26),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 10,
                  offset: const Offset(-2, 3),
                ),
              ],
            ),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 4),
            child: ClipRect(
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: 0.62,
                child: KokoAvatar(size: 40, animate: p.animations),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// Conseil sur la zone où l'on vient de poser Koko.
  String? _spotTopic;
  final _avatarKey = GlobalKey();

  void _dropped() {
    final box = _avatarKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return;
    final topic = KokoSpot.topicAt(
      box.localToGlobal(box.size.center(Offset.zero)),
    );
    if (topic == null) return;
    Haptics.tap(context);
    setState(() {
      _spotTopic = topic;
      _open = true;
    });
    _arm();
  }

  /// Déplacement choisi à la main, par page (Koko gêne ? on le pousse).
  final _drag = <String, Offset>{};

  static Alignment _spot(String page) => switch (page) {
    'agenda' || 'rdv' || 'preuve' => Alignment.bottomLeft,
    _ => Alignment.bottomRight,
  };

  /// Rappel arrivé sur le téléphone : Koko le montre en priorité.
  ReminderNotice? _notice = reminderNotice.value;

  void _noticed() {
    if (!mounted) return;
    final n = reminderNotice.value;
    if (n != null) Haptics.tap(context);
    setState(() {
      _notice = n;
      if (n != null) {
        _open = true;
        _gone = false;
      }
    });
    _arm();
  }

  void _clearNotice() {
    reminderNotice.value = null;
  }

  @override
  void initState() {
    super.initState();
    reminderNotice.addListener(_noticed);
  }

  KokoNav? _nav;
  String _page = 'home';
  bool _open = false;
  int _i = 0;
  Timer? _hide;
  Timer? _again;
  final _closedPages = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!kokoAnimationsDisabled && !still && !_idle.isAnimating) {
      _idle.repeat();
    } else if (still && _idle.isAnimating) {
      _idle.stop();
    }
    final nav = KokoNav.of(context);
    if (nav != _nav) {
      _nav?.page.removeListener(_moved);
      _nav?.tourActive.removeListener(_tour);
      _nav?.lesson.removeListener(_tour);
      _nav = nav;
      nav?.page.addListener(_moved);
      nav?.tourActive.addListener(_tour);
      nav?.lesson.addListener(_tour);
      _page = nav?.page.value ?? 'home';
      WidgetsBinding.instance.addPostFrameCallback((_) => _greet());
    }
  }

  void _tour() => setState(() {});

  KokoLevel get _level => SessionScope.of(context).prefs.kokoLevel;

  /// Sur l'accueil, la carte Koko parle déjà : la bulle attend qu'on la touche.
  bool get _cardOnHome =>
      _page == 'home' && SessionScope.of(context).prefs.kokoOnHome;

  void _moved() {
    final next = _nav!.page.value;
    if (next == _page || !mounted) return;
    if (next == 'hidden') {
      // Fenêtre ouverte : Koko s'efface sans oublier où il était.
      setState(() => _page = next);
      return;
    }
    _fromPos = _page == 'hidden' ? null : _shown;
    _hop.forward(from: 0);
    setState(() {
      _page = next;
      _i = 0;
      _spotTopic = null;
    });
    _greet();
  }

  /// Ouvre la bulle en arrivant sur une page, selon le réglage.
  void _greet() {
    if (!mounted) return;
    final level = _level;
    final speak =
        _notice != null ||
        (level.index >= KokoLevel.normal.index &&
            !_closedPages.contains(_page) &&
            // Pas de lui-même par-dessus la fiche à relire ou à montrer.
            _page != 'fiche' &&
            !_cardOnHome);
    setState(() => _open = speak);
    _arm();
  }

  void _arm() {
    _hide?.cancel();
    _again?.cancel();
    if (!mounted || !KokoBuddy.enabled) return;
    final fort = _level == KokoLevel.fort;
    if (_open && _notice != null) {
      // Un rappel reste une minute à l'écran.
      _hide = Timer(const Duration(seconds: 60), () {
        if (mounted) setState(() => _open = false);
        _clearNotice();
      });
    } else if (_open) {
      _hide = Timer(Duration(seconds: fort ? 20 : 10), () {
        if (mounted) setState(() => _open = false);
        _arm();
      });
    } else if (fort && _page != 'fiche' && !_closedPages.contains(_page)) {
      // Très présent : il revient avec une autre idée.
      _again = Timer(const Duration(seconds: 45), () {
        if (!mounted) return;
        setState(() {
          _i++;
          _open = true;
        });
        _arm();
      });
    }
  }

  @override
  void dispose() {
    reminderNotice.removeListener(_noticed);
    _nav?.page.removeListener(_moved);
    _nav?.tourActive.removeListener(_tour);
    _nav?.lesson.removeListener(_tour);
    _hop.dispose();
    _idle.dispose();
    _hide?.cancel();
    _again?.cancel();
    super.dispose();
  }

  void _run(BuddyTip t, PediatricOverview o, String childId) {
    Haptics.tap(context);
    if (_notice != null) _clearNotice();
    setState(() => _open = false);
    _arm();
    final ctx = _nav?.navigatorKey.currentContext;
    if (ctx == null) return;
    switch (t.action) {
      case BuddyAction.frequentQuestions:
        showFrequentQuestions(ctx, childId: childId, existing: o.questions);
      case BuddyAction.addQuestion:
        showQuestionSheet(ctx, overview: o, childId: childId);
      case BuddyAction.openNextRdv:
        final a = o.next;
        if (a != null) {
          Navigator.of(ctx).push(
            MaterialPageRoute<void>(
              builder: (_) => AppointmentScreen(appointmentId: a.id),
            ),
          );
        }
      case BuddyAction.addRdv:
        showAppointmentSheet(ctx, overview: o, childId: childId);
      case BuddyAction.monthSummary:
        openMonthSummary(ctx);
      case BuddyAction.prepSummary:
        final a = o.nextPediatric;
        if (a != null) openPrepSummary(ctx, a.id);
      case BuddyAction.help:
        showKokoHelp(ctx, HelpTopic.dossier);
      case BuddyAction.consult:
        startConsultationFromShortcut(ctx);
      case BuddyAction.settings:
        Navigator.of(
          ctx,
        ).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
      case BuddyAction.faq:
        openHelp(ctx);
      case BuddyAction.tour:
        startTour(ctx);
      case BuddyAction.treatments:
        Navigator.of(ctx).push(
          MaterialPageRoute<void>(builder: (_) => const TreatmentsScreen()),
        );
      case BuddyAction.none:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final p = s.prefs;
    return ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        final mq = MediaQuery.of(context);
        final visible =
            KokoBuddy.enabled &&
            (p.kokoLevel != KokoLevel.off || _notice != null) &&
            _page != 'hidden' &&
            !(_nav?.tourActive.value ?? false) &&
            _nav?.lesson.value == null &&
            mq.viewInsets.bottom == 0;
        if (!visible) return const SizedBox.shrink();
        // Au-dessus du menu du bas sur les onglets, plus bas ailleurs.
        final bottom = (_nav?.onShell ?? true) && !Land.of(context)
            ? 96.0
            : 16 +
                  mq.padding.bottom +
                  // Au-dessus de « Partager en PDF ».
                  (_page == 'fiche' && !Land.of(context) ? 72 : 0);
        if (_gone) return _peek(context, p, bottom);
        return _content(context, p, bottom);
      },
    );
  }

  Widget _content(BuildContext context, AppPrefs p, double bottom) {
    final s = SessionScope.of(context);
    return ValueListenableBuilder<String?>(
      valueListenable: s.selectedChildId,
      builder: (context, childId, _) => PediatricBuilder(
        builder: (context, o, _) => FamilyDataBuilder(
          builder: (context, data) {
            final kid = data.child(childId);
            if (kid == null || childId == null) {
              return const SizedBox.shrink();
            }
            final tips = buddyTips(
              _page,
              childName: kid.firstName,
              ageMonths: ageInMonths(kid.birthDate, data.now),
              o: o,
              data: data,
              childId: childId,
              ageDays: data.now.difference(kid.birthDate).inDays,
              more: p.kokoLevel == KokoLevel.fort,
            );
            if (tips.isEmpty) return const SizedBox.shrink();
            final spot = _spotTopic == null
                ? null
                : spotTip(
                    _spotTopic!,
                    ageMonths: ageInMonths(kid.birthDate, data.now),
                    ageDays: data.now.difference(kid.birthDate).inDays,
                    o: o,
                  );
            final t = _notice != null
                ? noticeTip(_notice!)
                : spot ?? tips[_i % tips.length];
            return LayoutBuilder(
              builder: (context, box) => AnimatedBuilder(
                animation: Listenable.merge([_hop, _idle]),
                builder: (context, _) =>
                    _place(context, box, bottom, p, t, tips, o, childId),
              ),
            );
          },
        ),
      ),
    );
  }

  static const _size = 56.0;

  /// Place Koko et sa bulle : la bulle s'ouvre toujours du côté où il y a
  /// de la place, au-dessus ou en dessous de Koko, sans sortir de l'écran.
  Widget _place(
    BuildContext context,
    BoxConstraints box,
    double bottom,
    AppPrefs p,
    BuddyTip t,
    List<BuddyTip> tips,
    PediatricOverview o,
    String childId,
  ) {
    final w = box.maxWidth, h = box.maxHeight;
    final top = MediaQuery.paddingOf(context).top + 8;
    // Couché, Koko reste sur la page, entre le menu et le panneau.
    final (l, r) = Land.reserved(context, shell: _nav?.onShell ?? true);
    Offset clampPos(Offset v) => Offset(
      v.dx.clamp(l + 8, math.max(l + 8, w - r - _size - 8)),
      v.dy.clamp(top, math.max(top, h - _size - 8)),
    );
    final spot = _spot(_page);
    final base = Offset(
      spot.x > 0 ? w - r - _size - 14 : l + 14,
      // Au-dessus du bouton « + Question », pas dessus (couché, le bouton
      // est dans le panneau).
      h - bottom - _size - (_page == 'questions' && !Land.of(context) ? 62 : 0),
    );
    final target = clampPos(base + (_drag[_page] ?? Offset.zero));
    // Saut de page en page : arc + petit écrasement à l'atterrissage.
    final k = _hop.value;
    final e = Curves.easeInOut.transform(k);
    final from = _fromPos ?? target;
    final lift = _fromPos == null || (from - target).distance < 4
        ? 0.0
        : -90 * math.sin(math.pi * k);
    final squash = k > 0.85 && _fromPos != null ? 1 - (1 - k) * 0.8 : 1.0;
    final pos = Offset.lerp(from, target, e)! + Offset(0, lift);
    _shown = target;

    // Vie de Koko : il flotte, se balance, et salue toutes les 5 s.
    final i = _idle.value;
    final float = _held ? 0.0 : math.sin(i * 2 * math.pi) * 5;
    final sway = _held
        ? _tilt
        : math.sin(i * 4 * math.pi) * 0.06 +
              (i > 0.82 && i < 0.98
                  ? math.sin((i - 0.82) / 0.16 * 4 * math.pi) * 0.22
                  : 0.0);
    final scale = _held ? 1.15 : 1.0;

    // La bulle va du côté de l'écran où il y a de la place pour lire.
    final kokoRight = pos.dx + _size / 2 > (l + w - r) / 2;
    final below = pos.dy < h * 0.42;
    final bubbleW = math.min(340.0, w - l - r - 24);
    final bubbleLeft = kokoRight
        ? math.max(l + 12, pos.dx + _size - bubbleW)
        : math.min(pos.dx, w - r - bubbleW - 12);
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: bubbleLeft,
            width: bubbleW,
            top: below ? pos.dy + _size + 8 + float : null,
            bottom: below ? null : h - pos.dy + 8 - float,
            child: Align(
              alignment: kokoRight
                  ? (below ? Alignment.topRight : Alignment.bottomRight)
                  : (below ? Alignment.topLeft : Alignment.bottomLeft),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: ScaleTransition(
                    alignment: Alignment(kokoRight ? 1 : -1, below ? -1 : 1),
                    scale: a,
                    child: c,
                  ),
                ),
                child: !_open
                    ? const SizedBox.shrink()
                    : _bubble(
                        context,
                        p,
                        t,
                        tips,
                        o,
                        childId,
                        bubbleW + 40,
                        tail: (
                          (pos.dx + _size / 2 - bubbleLeft).clamp(
                            22.0,
                            bubbleW - 22,
                          ),
                          below,
                          kokoRight,
                        ),
                      ),
              ),
            ),
          ),
          Positioned(
            left: pos.dx,
            top: pos.dy + float,
            child: Transform.rotate(
              angle: sway,
              child: Transform.scale(
                scale: scale,
                child: Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.diagonal3Values(2 - squash, squash, 1),
                  child: _avatar(context, p),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(
    BuildContext context,
    AppPrefs p,
    BuddyTip t,
    List<BuddyTip> tips,
    PediatricOverview o,
    String childId,
    double width, {
    (double, bool, bool)? tail,
  }) => CustomPaint(
    key: ValueKey('$_page$_i'),
    // Petite pointe de la bulle, tournée vers Koko.
    foregroundPainter: tail == null
        ? null
        : _TailPainter(
            x: tail.$1,
            up: tail.$2,
            color: KColors.card,
            border: KColors.line,
          ),
    child: _bubbleBox(context, p, t, tips, o, childId, width),
  );

  Widget _bubbleBox(
    BuildContext context,
    AppPrefs p,
    BuddyTip t,
    List<BuddyTip> tips,
    PediatricOverview o,
    String childId,
    double width,
  ) => Container(
    width: width - 40,
    padding: const EdgeInsets.fromLTRB(14, 12, 6, 4),
    decoration: BoxDecoration(
      color: KColors.card,
      borderRadius: BorderRadius.circular(KColors.radius),
      border: Border.all(color: KColors.line, width: 1.5),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.18),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: p.kokoName,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: KColors.sageDark,
                ),
              ),
              TextSpan(
                text: _spotTopic == null
                    ? '  · posez-moi sur une carte · appui long pour me ranger'
                    : '  · ce que je sais ici',
                style: TextStyle(color: KColors.muted),
              ),
            ],
          ),
          style: const TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Text(t.text, style: TextStyle(color: KColors.ink)),
        ),
        Wrap(
          alignment: WrapAlignment.end,
          children: [
            if (_notice == null && (tips.length > 1 || _spotTopic != null))
              TextButton(
                onPressed: () {
                  Haptics.tap(context);
                  setState(() {
                    if (_spotTopic != null) {
                      _spotTopic = null;
                    } else {
                      _i++;
                    }
                  });
                  _arm();
                },
                child: const Text('Autre conseil'),
              ),
            TextButton(
              onPressed: () {
                if (_notice != null) {
                  setState(() => _open = false);
                  _clearNotice();
                  return;
                }
                setState(() {
                  _open = false;
                  _closedPages.add(_page);
                });
                _arm();
              },
              child: Text(_notice != null ? 'Vu' : 'Plus tard'),
            ),
            if (t.cta != null)
              FilledButton(
                onPressed: () => _run(t, o, childId),
                child: Text(t.cta!),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _avatar(BuildContext context, AppPrefs p) => Semantics(
    button: true,
    label: 'Assistant ${p.kokoName}',
    child: GestureDetector(
      // Appui long : Koko se range au bord de l'écran.
      onLongPress: () => _setGone(true),
      // Glisser Koko pour le déplacer s'il cache quelque chose.
      onPanStart: (_) {
        Haptics.tap(context);
        _hop.value = 1;
        _fromPos = null;
        setState(() => _held = true);
      },
      onPanUpdate: (d) {
        final size = MediaQuery.sizeOf(context);
        final o = (_drag[_page] ?? Offset.zero) + d.delta;
        setState(() {
          _tilt = (d.delta.dx * 0.04).clamp(-0.35, 0.35);
          _drag[_page] = Offset(
            o.dx.clamp(-size.width, size.width),
            o.dy.clamp(-size.height, 80),
          );
        });
      },
      onPanEnd: (_) {
        setState(() {
          _held = false;
          _tilt = 0;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) => _dropped());
      },
      onTap: () {
        Haptics.tap(context);
        setState(() {
          if (_open) {
            _i++;
          } else {
            _open = true;
            _closedPages.remove(_page);
          }
        });
        _arm();
      },
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: KColors.card,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(4),
        child: KokoAvatar(key: _avatarKey, size: 48, animate: p.animations),
      ),
    ),
  );
}

/// Pointe de la bulle de Koko, du côté où il se trouve.
class _TailPainter extends CustomPainter {
  _TailPainter({
    required this.x,
    required this.up,
    required this.color,
    required this.border,
  });
  final double x;
  final bool up;
  final Color color;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final y = up ? 0.0 : size.height;
    final d = up ? -9.0 : 9.0;
    final path = Path()
      ..moveTo(x - 9, y)
      ..lineTo(x, y + d)
      ..lineTo(x + 9, y);
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      Path()
        ..moveTo(x - 9, y)
        ..lineTo(x, y + d)
        ..lineTo(x + 9, y),
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    // Efface le bord de la bulle sous la pointe.
    canvas.drawLine(
      Offset(x - 8, y),
      Offset(x + 8, y),
      Paint()
        ..color = color
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_TailPainter old) =>
      old.x != x || old.up != up || old.color != color;
}
