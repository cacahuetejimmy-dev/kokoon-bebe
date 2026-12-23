import 'dart:math' as math;
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/haptics.dart';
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
import '../consultation/consultation_screen.dart';
import '../settings/settings_screen.dart';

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
  none,
}

class BuddyTip {
  const BuddyTip(this.text, {this.cta, this.action = BuddyAction.none});
  final String text;
  final String? cta;
  final BuddyAction action;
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
    case 'reglages':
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

class _KokoBuddyState extends State<KokoBuddy>
    with SingleTickerProviderStateMixin {
  /// Saut de page en page : Koko suit la personne.
  late final _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
    value: 1,
  );
  Alignment _from = Alignment.bottomRight;

  /// Déplacement choisi à la main, par page (Koko gêne ? on le pousse).
  final _drag = <String, Offset>{};

  static Alignment _spot(String page) => switch (page) {
    'agenda' || 'rdv' || 'preuve' => Alignment.bottomLeft,
    _ => Alignment.bottomRight,
  };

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
    final nav = KokoNav.of(context);
    if (nav != _nav) {
      _nav?.page.removeListener(_moved);
      _nav?.tourActive.removeListener(_tour);
      _nav = nav;
      nav?.page.addListener(_moved);
      nav?.tourActive.addListener(_tour);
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
    _from = _page == 'hidden' ? _spot(next) : _spot(_page);
    if (_from != _spot(next)) _hop.forward(from: 0);
    setState(() {
      _page = next;
      _i = 0;
    });
    _greet();
  }

  /// Ouvre la bulle en arrivant sur une page, selon le réglage.
  void _greet() {
    if (!mounted) return;
    final level = _level;
    final speak =
        level.index >= KokoLevel.normal.index &&
        !_closedPages.contains(_page) &&
        !_cardOnHome;
    setState(() => _open = speak);
    _arm();
  }

  void _arm() {
    _hide?.cancel();
    _again?.cancel();
    if (!mounted || !KokoBuddy.enabled) return;
    final fort = _level == KokoLevel.fort;
    if (_open) {
      _hide = Timer(Duration(seconds: fort ? 20 : 10), () {
        if (mounted) setState(() => _open = false);
        _arm();
      });
    } else if (fort && !_closedPages.contains(_page)) {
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
    _nav?.page.removeListener(_moved);
    _nav?.tourActive.removeListener(_tour);
    _hop.dispose();
    _hide?.cancel();
    _again?.cancel();
    super.dispose();
  }

  void _run(BuddyTip t, PediatricOverview o, String childId) {
    Haptics.tap(context);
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
            p.kokoLevel != KokoLevel.off &&
            _page != 'hidden' &&
            !(_nav?.tourActive.value ?? false) &&
            mq.viewInsets.bottom == 0;
        if (!visible) return const SizedBox.shrink();
        // Au-dessus du menu du bas sur les onglets, plus bas ailleurs.
        final bottom = (_nav?.onShell ?? true) ? 96.0 : 16 + mq.padding.bottom;
        return _content(context, p, bottom);
      },
    );
  }

  Widget _content(BuildContext context, AppPrefs p, double bottom) {
    final s = SessionScope.of(context);
    final right = _spot(_page).x > 0;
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
            final t = tips[_i % tips.length];
            final width = MediaQuery.sizeOf(context).width;
            return AnimatedBuilder(
              animation: _hop,
              builder: (context, child) {
                final h = _hop.value;
                final e = Curves.easeInOut.transform(h);
                // Arc de saut + petit écrasement à l'atterrissage.
                final lift = -110 * math.sin(math.pi * h);
                final squash = h > 0.85 ? 1 - (1 - h) * 0.8 : 1.0;
                return Align(
                  alignment: Alignment.lerp(_from, _spot(_page), e)!,
                  child: Transform.translate(
                    offset: Offset(0, lift) + (_drag[_page] ?? Offset.zero),
                    child: Transform(
                      alignment: Alignment.bottomCenter,
                      transform: Matrix4.diagonal3Values(2 - squash, squash, 1),
                      child: child,
                    ),
                  ),
                );
              },
              child: Material(
                type: MaterialType.transparency,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(12, 0, 12, bottom),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: right
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        transitionBuilder: (c, a) => FadeTransition(
                          opacity: a,
                          child: ScaleTransition(
                            alignment: right
                                ? Alignment.bottomRight
                                : Alignment.bottomLeft,
                            scale: a,
                            child: c,
                          ),
                        ),
                        child: !_open
                            ? const SizedBox.shrink()
                            : _bubble(context, p, t, tips, o, childId, width),
                      ),
                      _avatar(context, p),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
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
    double width,
  ) => Container(
    key: ValueKey('$_page$_i'),
    constraints: BoxConstraints(maxWidth: (width - 40).clamp(200, 340)),
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.fromLTRB(14, 12, 6, 4),
    decoration: BoxDecoration(
      color: KColors.warm,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: KColors.accent.withValues(alpha: 0.35),
        width: 1.5,
      ),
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
                  color: KColors.accent,
                ),
              ),
              TextSpan(
                text: '  · je gêne ? faites-moi glisser',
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
            if (tips.length > 1)
              TextButton(
                onPressed: () {
                  Haptics.tap(context);
                  setState(() => _i++);
                  _arm();
                },
                child: const Text('Autre conseil'),
              ),
            TextButton(
              onPressed: () {
                setState(() {
                  _open = false;
                  _closedPages.add(_page);
                });
                _arm();
              },
              child: const Text('Plus tard'),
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
      // Glisser Koko pour le déplacer s'il cache quelque chose.
      onPanUpdate: (d) {
        final size = MediaQuery.sizeOf(context);
        final o = (_drag[_page] ?? Offset.zero) + d.delta;
        setState(
          () => _drag[_page] = Offset(
            o.dx.clamp(-size.width + 80, size.width - 80),
            o.dy.clamp(-size.height + 220, 80),
          ),
        );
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
        child: KokoAvatar(size: 48, animate: p.animations),
      ),
    ),
  );
}
