import 'package:material_ui/material_ui.dart';

import '../coach/coach.dart';
import '../koko/koko_spot.dart';
import '../../app/landscape.dart';
import '../../app/reveal.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import 'home_styles.dart';
import '../../core/models/child.dart';
import '../../core/models/family.dart';
import '../agenda/add_appointment_sheet.dart';
import '../agenda/agenda_logic.dart';
import '../agenda/appointment_screen.dart';
import '../agenda/pediatric_builder.dart';
import '../consultation/consultation_screen.dart';
import '../consultation/report_screen.dart';
import '../journal/journal_card.dart';
import '../koko/koko_card.dart';
import '../koko/koko_nav.dart';
import '../relay/relay.dart';
import '../relay/relay_sheet.dart';
import '../moment/moment.dart';
import '../moment/moment_view.dart';
import '../settings/settings_screen.dart';
import '../transmissions/transmissions_feed.dart';
import '../weather/weather_card.dart';
import '../family_data/family_data.dart';
import '../../core/models/treatment.dart';
import '../treatments/dose_tile.dart';
import '../treatments/treatments_screen.dart';
import '../../core/models/pediatric.dart';
import '../questions/add_question_sheet.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenAgenda});
  final VoidCallback onOpenAgenda;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return KScaffold(
      side: [
        ValueListenableBuilder<String?>(
          valueListenable: s.selectedChildId,
          builder: (context, id, _) => _QuickSide(childId: id),
        ),
      ],
      body: SafeArea(
        top: false, // le ciel monte sous la barre d'état
        child: StreamBuilder<List<Child>>(
          stream: s.children.watchItems(),
          builder: (context, snap) {
            final kids = snap.data ?? const <Child>[];
            return PediatricBuilder(
              builder: (context, o, pending) {
                final id = s.selectedChildId.value;
                if (id == null) {
                  return ListView(
                    children: [_ChildHeader(kids: kids, pending: pending)],
                  );
                }
                return MomentBuilder(
                  childId: id,
                  overview: o,
                  builder: (context, m) => _MomentHome(
                    m: m,
                    o: o,
                    kids: kids,
                    pending: pending,
                    onOpenAgenda: onOpenAgenda,
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Les cartes de l'accueil, dans l'ordre utile à ce moment de la journée.
class _MomentHome extends StatefulWidget {
  const _MomentHome({
    required this.m,
    required this.o,
    required this.kids,
    required this.pending,
    required this.onOpenAgenda,
  });

  /// null tant que le journal n'est pas lu.
  final MomentData? m;
  final PediatricOverview o;
  final List<Child> kids;
  final bool pending;
  final VoidCallback onOpenAgenda;

  @override
  State<_MomentHome> createState() => _MomentHomeState();
}

class _MomentHomeState extends State<_MomentHome> {
  /// La nuit, seul l'essentiel est affiché ; le reste s'ouvre d'un toucher.
  bool _all = false;

  /// Relais déjà ouverts tout seuls depuis le lancement.
  static final _opened = <String>{};

  /// À l'ouverture, le résumé de la journée se présente de lui-même.
  void _offerRelay(Relay r) {
    if (_opened.contains(r.id)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!mounted || _opened.contains(r.id)) return;
      // Jamais par-dessus un autre écran, un onglet ou une leçon.
      if (ModalRoute.of(context)?.isCurrent != true ||
          !TickerMode.valuesOf(context).enabled ||
          KokoNav.of(context)?.lesson.value != null) {
        return;
      }
      _opened.add(r.id);
      openRelay(context, r);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final m = widget.m, o = widget.o;
    final childId = s.selectedChildId.value!;
    final child = widget.kids.where((k) => k.id == childId).firstOrNull;
    final moment = m?.moment ?? HomeMoment.journee;
    final land = Land.of(context);

    final now = m == null ? null : MomentCard(m);
    final waiting = m?.relay?.receipt == null ? m?.relay : null;
    if (waiting != null) _offerRelay(waiting);
    final relay = waiting == null ? null : RelayCard(waiting);
    final journal = KokoSpot(
      topic: 'journal',
      child: JournalCard(
        childId: childId,
        transmissions: m?.transmissions ?? const [],
      ),
    );
    final koko = child == null ? null : KokoCard(child: child, overview: o);
    // Une consultation en cours passe devant tout le reste.
    final live = _ReportReminders(o: o, live: true);
    final todo = _ReportReminders(o: o, live: false);
    // Le jour J, la carte du moment montre déjà le RDV.
    final rdv = moment == HomeMoment.rdv
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: KokoSpot(
              topic: 'prochain-rdv',
              child: _NextAppointmentCard(
                o: o,
                onOpenAgenda: widget.onOpenAgenda,
              ),
            ),
          );
    // Couché, ce bouton est dans le panneau.
    final question = land
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: CoachTarget(
              id: 'home-question',
              child: StyledQuestionButton(
                onTap: () =>
                    showQuestionSheet(context, overview: o, childId: childId),
              ),
            ),
          );
    final words = TransmissionsFeed(childId: childId);
    const doses = KokoSpot(topic: 'traitements', child: _TreatmentsCard());
    final more = o.upcoming.length < 2
        ? null
        : Card(
            child: ListTile(
              onTap: widget.onOpenAgenda,
              title: Text(
                '${o.upcoming.length} RDV à venir',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                'Dernier prévu : ${frDayShort(o.upcoming.last.scheduledAt)} ${o.upcoming.last.scheduledAt.year}',
              ),
              trailing: const Icon(Icons.chevron_right),
            ),
          );

    final meteo = child == null
        ? null
        : KokoSpot(
            topic: 'meteo',
            child: WeatherCard(child: child),
          );

    final (List<Widget?> a, List<Widget?> b) = switch (moment) {
      HomeMoment.matin || HomeMoment.journee => (
        [live, relay, now, meteo, journal],
        [todo, koko, question, rdv, words, doses, more],
      ),
      HomeMoment.rdv => (
        [live, relay, now, meteo, question],
        [journal, todo, koko, words, doses, more],
      ),
      HomeMoment.soir => (
        [live, relay, now, meteo, words, journal],
        [todo, koko, question, rdv, doses, more],
      ),
      HomeMoment.nuit => (
        [live, now, journal],
        [
          if (_all) ...[
            meteo,
            koko,
            question,
            rdv,
            words,
            doses,
            more,
          ] else
            Center(
              child: TextButton.icon(
                onPressed: () => setState(() => _all = true),
                icon: const Icon(Icons.expand_more),
                label: const Text('Voir tout l’accueil'),
              ),
            ),
        ],
      ),
    };
    final left = a.nonNulls.toList();
    final cards = revealAll([...left, ...b.nonNulls]);
    return ListView(
      padding: const EdgeInsets.only(bottom: 90),
      children: [
        // Le ciel de l'en-tête prend toute la largeur.
        Reveal(
          child: _ChildHeader(kids: widget.kids, pending: widget.pending),
        ),
        for (final w in Land.columns(context, cards, at: left.length))
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: w,
          ),
      ],
    );
  }
}

void _openSettings(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));

/// Paysage : les gestes de l'accueil, toujours visibles sur le côté.
class _QuickSide extends StatelessWidget {
  const _QuickSide({required this.childId});
  final String? childId;

  @override
  Widget build(BuildContext context) {
    return PediatricBuilder(
      builder: (context, o, _) => Column(
        spacing: 8,
        children: [
          CoachTarget(
            id: 'home-question',
            child: SideButton(
              'Question',
              icon: Icons.add_comment_outlined,
              color: KColors.accent,
              onTap: childId == null
                  ? null
                  : () => showQuestionSheet(
                      context,
                      overview: o,
                      childId: childId!,
                    ),
            ),
          ),
          SideButton(
            'RDV',
            icon: Icons.event_outlined,
            onTap: childId == null
                ? null
                : () => showAppointmentSheet(
                    context,
                    overview: o,
                    childId: childId!,
                  ),
          ),
          SideButton(
            'Traitements',
            icon: Icons.medication_outlined,
            onTap: () => openTreatments(context),
          ),
          SideButton(
            'Réglages',
            icon: Icons.tune,
            onTap: () => _openSettings(context),
          ),
        ],
      ),
    );
  }
}

class _ChildHeader extends StatelessWidget {
  const _ChildHeader({required this.kids, required this.pending});
  final List<Child> kids;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return ValueListenableBuilder<String?>(
      valueListenable: s.selectedChildId,
      builder: (context, id, _) {
        if (kids.isEmpty) return const SizedBox.shrink();
        final current = kids.where((k) => k.id == id).firstOrNull ?? kids.first;
        if (id != current.id) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => s.selectedChildId.value = current.id,
          );
        }
        return WeatherBuilder(
          builder: (context, f) => StyledHeader(
            kids: kids,
            current: current,
            pending: pending,
            onSelect: (id) => s.selectedChildId.value = id,
            weather: f?.at(s.clock()),
          ),
        );
      },
    );
  }
}

class _NextAppointmentCard extends StatelessWidget {
  const _NextAppointmentCard({required this.o, required this.onOpenAgenda});
  final PediatricOverview o;
  final VoidCallback onOpenAgenda;

  @override
  Widget build(BuildContext context) {
    final a = o.nextPediatric ?? o.next;
    if (a == null) {
      return Card(
        child: ListTile(
          onTap: onOpenAgenda,
          title: const Text(
            'Aucun RDV prévu',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: const Text(
            'Ajoutez le prochain RDV pour y rattacher vos questions.',
          ),
        ),
      );
    }
    final n = o.openFor(a).length;
    final ready = o.readiness(a, vaccineMemoDone: a.prepDone.length >= 2);
    return StyledNextAppointment(
      a: a,
      o: o,
      ready: ready,
      questions: n,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => AppointmentScreen(appointmentId: a.id),
        ),
      ),
    );
  }
}

/// Rappels sur l'accueil : consultation en cours, compte-rendu à compléter.
class _ReportReminders extends StatelessWidget {
  const _ReportReminders({required this.o, required this.live});

  /// Consultation en cours, ou compte-rendu à compléter.
  final bool live;
  final PediatricOverview o;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return StreamBuilder<List<ConsultationReport>>(
      stream: s.consultations.watchItems(),
      builder: (context, snap) {
        final childId = s.selectedChildId.value;
        final mine = (snap.data ?? const <ConsultationReport>[])
            .where((r) => r.childId == childId && !r.validated)
            // Un compte-rendu vierge (essai annulé) n'est pas à compléter.
            .where((r) => r.startedAt != null || r.endedAt != null)
            .where((r) => r.inProgress == live)
            .toList();
        final cards = <Widget>[];
        for (final r in mine) {
          final a = o.byId(r.id);
          if (a == null) continue;
          final running = r.inProgress;
          final other = r.meta.createdBy != s.me.uid;
          if (running && other) {
            cards.add(_LiveConsultation(report: r, appointment: a, o: o));
            continue;
          }
          cards.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                color: running ? KColors.alert : null,
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: Icon(
                    running ? Icons.mic : Icons.edit_note,
                    color: running ? Colors.white : KColors.important,
                    size: 30,
                  ),
                  title: Text(
                    running
                        ? 'Consultation en cours'
                        : 'Compte-rendu à compléter',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: running ? Colors.white : KColors.ink,
                    ),
                  ),
                  subtitle: Text(
                    '${o.reasonOf(a)} · ${frDayShort(a.scheduledAt)}',
                    style: TextStyle(
                      color: running ? Colors.white70 : KColors.muted,
                    ),
                  ),
                  trailing: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 88),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        running ? 'Reprendre' : 'Compléter',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: running ? Colors.white : KColors.sageDark,
                        ),
                      ),
                    ),
                  ),
                  onTap: () => running
                      ? openConsultation(context, r.id)
                      : openReport(context, r.id),
                ),
              ),
            ),
          );
        }
        return Column(children: cards);
      },
    );
  }
}

/// L'autre parent est au cabinet : ne pas appeler, mais lui glisser une
/// question qui apparaît dans sa liste, sans sonnerie.
class _LiveConsultation extends StatelessWidget {
  const _LiveConsultation({
    required this.report,
    required this.appointment,
    required this.o,
  });
  final ConsultationReport report;
  final Appointment appointment;
  final PediatricOverview o;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return StreamBuilder<List<Member>>(
      stream: s.family.watchMembers(s.familyId),
      builder: (context, snap) {
        final who =
            (snap.data ?? const <Member>[])
                .where((m) => m.uid == report.meta.createdBy)
                .firstOrNull
                ?.label ??
            'L’autre parent';
        final start = report.startedAt ?? s.clock();
        final mins = s.clock().difference(start).inMinutes;
        final asked = askedDuring(o, appointment).length;
        final open = o.openFor(appointment).length;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            color: KColors.hero,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$who est en consultation · évitez d’appeler',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    'Depuis $mins min · $asked question${asked > 1 ? 's' : ''} posée${asked > 1 ? 's' : ''}, $open à poser',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => showQuestionSheet(
                        context,
                        overview: o,
                        childId: appointment.childId,
                        targetAppointmentId: appointment.id,
                      ),
                      icon: const Icon(Icons.bolt),
                      label: const Text('Glisser une question en direct'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// « Traitements du jour », replié pour éviter le défilement.
class _TreatmentsCard extends StatelessWidget {
  const _TreatmentsCard();

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return ValueListenableBuilder<String?>(
      valueListenable: s.selectedChildId,
      builder: (context, childId, _) => FamilyDataBuilder(
        builder: (context, data) {
          final now = data.now;
          final doses = data.dosesOn(childId, now);
          if (doses.isEmpty) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.medication_outlined),
                  title: const Text('Aucune prise de traitement aujourd’hui'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openTreatments(context),
                ),
              ),
            );
          }
          final done = doses.where((d) => d.done).length;
          final next = doses.where((d) => !d.done).firstOrNull;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                shape: const Border(),
                leading: Icon(
                  Icons.medication_outlined,
                  color: KColors.sageDark,
                ),
                title: Text(
                  'Traitements du jour · $done/${doses.length}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  next == null
                      ? 'Toutes les prises sont données'
                      : 'Prochaine : ${next.plan.time} ${next.treatment.medication} (${next.giver.label})',
                ),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                children: [
                  for (final d in doses)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: DoseTile(dose: d),
                    ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => openTreatments(context),
                      child: const Text('Qui donne quoi, tous les traitements'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
