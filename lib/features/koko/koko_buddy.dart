import 'dart:math' as math;
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/haptics.dart';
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
import 'koko_help.dart';

/// Ce que Koko propose de faire en un geste.
enum BuddyAction {
  frequentQuestions,
  addQuestion,
  openNextRdv,
  addRdv,
  monthSummary,
  prepSummary,
  help,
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
}) {
  final tips = <BuddyTip>[];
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
  }
  return tips;
}

/// Koko qui accompagne sur les pages : il change de place à chaque page,
/// propose un conseil avec une action, puis se fait discret.
class KokoBuddy extends StatefulWidget {
  const KokoBuddy({super.key, required this.page});
  final String page;

  static const pages = {'questions', 'agenda', 'dossier'};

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
    'agenda' => Alignment.bottomLeft,
    'dossier' => const Alignment(1, 0.6),
    _ => Alignment.bottomRight,
  };

  bool _open = true;
  int _i = 0;
  Timer? _hide;
  final _closedPages = <String>{};

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didUpdateWidget(KokoBuddy old) {
    super.didUpdateWidget(old);
    if (old.page != widget.page) {
      _from = KokoBuddy.pages.contains(old.page)
          ? _spot(old.page)
          : const Alignment(0, 1.4);
      _hop.forward(from: 0);
      _i = 0;
      _open = !_closedPages.contains(widget.page);
      _arm();
    }
  }

  void _arm() {
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 10), () {
      if (mounted) setState(() => _open = false);
    });
  }

  @override
  void dispose() {
    _hop.dispose();
    _hide?.cancel();
    super.dispose();
  }

  void _run(BuddyTip t, PediatricOverview o, String childId) {
    Haptics.tap(context);
    setState(() => _open = false);
    switch (t.action) {
      case BuddyAction.frequentQuestions:
        showFrequentQuestions(context, childId: childId, existing: o.questions);
      case BuddyAction.addQuestion:
        showQuestionSheet(context, overview: o, childId: childId);
      case BuddyAction.openNextRdv:
        final a = o.next;
        if (a != null) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppointmentScreen(appointmentId: a.id),
            ),
          );
        }
      case BuddyAction.addRdv:
        showAppointmentSheet(context, overview: o, childId: childId);
      case BuddyAction.monthSummary:
        openMonthSummary(context);
      case BuddyAction.prepSummary:
        final a = o.nextPediatric;
        if (a != null) openPrepSummary(context, a.id);
      case BuddyAction.help:
        showKokoHelp(context, HelpTopic.dossier);
      case BuddyAction.none:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final p = s.prefs;
    final visible =
        KokoBuddy.enabled &&
        p.kokoFollow &&
        KokoBuddy.pages.contains(widget.page);
    // Koko change de côté selon la page : il « se déplace » avec vous.
    final right = _spot(widget.page).x > 0;
    return ValueListenableBuilder<String?>(
      valueListenable: s.selectedChildId,
      builder: (context, childId, _) => PediatricBuilder(
        builder: (context, o, _) => FamilyDataBuilder(
          builder: (context, data) {
            final kid = data.child(childId);
            if (!visible || kid == null || childId == null) {
              return const SizedBox.shrink();
            }
            final tips = buddyTips(
              widget.page,
              childName: kid.firstName,
              ageMonths: ageInMonths(kid.birthDate, data.now),
              o: o,
              data: data,
              childId: childId,
            );
            if (tips.isEmpty) return const SizedBox.shrink();
            final t = tips[_i % tips.length];
            final width = MediaQuery.sizeOf(context).width;
            return AnimatedBuilder(
              animation: _hop,
              builder: (context, child) {
                final t = _hop.value;
                final e = Curves.easeInOut.transform(t);
                // Arc de saut + petit écrasement à l'atterrissage.
                final lift = -110 * math.sin(math.pi * t);
                final squash = t > 0.85 ? 1 - (1 - t) * 0.8 : 1.0;
                return Align(
                  alignment: Alignment.lerp(_from, _spot(widget.page), e)!,
                  child: Transform.translate(
                    offset:
                        Offset(0, lift) + (_drag[widget.page] ?? Offset.zero),
                    child: Transform(
                      alignment: Alignment.bottomCenter,
                      transform: Matrix4.diagonal3Values(2 - squash, squash, 1),
                      child: child,
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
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
                          : Container(
                              key: ValueKey('${widget.page}$_i'),
                              constraints: BoxConstraints(
                                maxWidth: (width - 40).clamp(200, 340),
                              ),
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
                                          style: TextStyle(
                                            color: KColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  const SizedBox(height: 2),
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Text(
                                      t.text,
                                      style: TextStyle(color: KColors.ink),
                                    ),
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
                                        onPressed: () => setState(() {
                                          _open = false;
                                          _closedPages.add(widget.page);
                                        }),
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
                            ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Assistant ${p.kokoName}',
                      child: GestureDetector(
                        // Glisser Koko pour le déplacer s'il cache quelque chose.
                        onPanUpdate: (d) {
                          final size = MediaQuery.sizeOf(context);
                          final o =
                              (_drag[widget.page] ?? Offset.zero) + d.delta;
                          setState(
                            () => _drag[widget.page] = Offset(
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
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
