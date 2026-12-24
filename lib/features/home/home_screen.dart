import 'package:material_ui/material_ui.dart';

import '../coach/coach.dart';
import '../koko/koko_spot.dart';
import '../../app/person_pill.dart';
import '../../app/reveal.dart';
import '../../app/session.dart';
import '../../app/style.dart';
import '../../app/theme.dart';
import 'home_styles.dart';
import '../../core/models/child.dart';
import '../../core/models/family.dart';
import '../agenda/agenda_logic.dart';
import '../agenda/appointment_screen.dart';
import '../agenda/pediatric_builder.dart';
import '../consultation/consultation_screen.dart';
import '../consultation/report_screen.dart';
import '../agenda/care_tab.dart';
import '../journal/journal_card.dart';
import '../koko/koko_card.dart';
import '../settings/settings_screen.dart';
import '../transmissions/transmissions_feed.dart';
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
    return Scaffold(
      body: SafeArea(
        top: KStyle.current != KStyle.cocon,
        child: StreamBuilder<List<Child>>(
          stream: s.children.watchItems(),
          builder: (context, snap) {
            final kids = snap.data ?? const <Child>[];
            return PediatricBuilder(
              builder: (context, o, pending) {
                final st = KStyle.current;
                final cocon = st == KStyle.cocon;
                final side = st == KStyle.carnet ? 22.0 : 16.0;
                List<Widget> pad(List<Widget> l) => !cocon
                    ? l
                    : [
                        l.first,
                        for (final w in l.skip(1))
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: w,
                          ),
                      ];
                return ListView(
                  padding: cocon
                      ? const EdgeInsets.only(bottom: 90)
                      : EdgeInsets.fromLTRB(side, 12, side, 90),
                  children: revealAll(
                    pad([
                      _ChildHeader(kids: kids, pending: pending),
                      SizedBox(height: cocon ? 0 : 14),
                      if (kids
                              .where((k) => k.id == s.selectedChildId.value)
                              .firstOrNull
                          case final child?)
                        KokoCard(child: child, overview: o),
                      _ReportReminders(o: o),
                      KokoSpot(
                        topic: 'prochain-rdv',
                        child: _NextAppointmentCard(
                          o: o,
                          onOpenAgenda: onOpenAgenda,
                        ),
                      ),
                      const SizedBox(height: 12),
                      CoachTarget(
                        id: 'home-question',
                        child: st.isNew
                            ? StyledQuestionButton(
                                onTap: s.selectedChildId.value == null
                                    ? null
                                    : () => showQuestionSheet(
                                        context,
                                        overview: o,
                                        childId: s.selectedChildId.value!,
                                      ),
                              )
                            : SizedBox(
                                height: 56,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: KColors.sand,
                                    side: BorderSide(
                                      color: KColors.sage,
                                      width: 2,
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  onPressed: s.selectedChildId.value == null
                                      ? null
                                      : () => showQuestionSheet(
                                          context,
                                          overview: o,
                                          childId: s.selectedChildId.value!,
                                        ),
                                  icon: const Icon(Icons.add_circle_outline),
                                  label: const Text(
                                    'Noter une question pour le pédiatre',
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(height: 12),
                      if (s.selectedChildId.value case final id?)
                        KokoSpot(
                          topic: 'journal',
                          child: JournalCard(childId: id),
                        ),
                      const KokoSpot(topic: 'garde', child: _CareTodayCard()),
                      TransmissionsFeed(childId: s.selectedChildId.value),
                      const KokoSpot(
                        topic: 'traitements',
                        child: _TreatmentsCard(),
                      ),
                      if (o.upcoming.length > 1)
                        Card(
                          child: ListTile(
                            onTap: onOpenAgenda,
                            title: Text(
                              '${o.upcoming.length} RDV à venir',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            subtitle: Text(
                              'Dernier prévu : ${frDayShort(o.upcoming.last.scheduledAt)} ${o.upcoming.last.scheduledAt.year}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                          ),
                        ),
                    ]),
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
        if (KStyle.current.isNew) {
          return StyledHeader(
            kids: kids,
            current: current,
            pending: pending,
            onSelect: (id) => s.selectedChildId.value = id,
          );
        }
        const palette = [
          Color(0xFF5E7C46),
          Color(0xFFC0703A),
          Color(0xFF4E8FB8),
          Color(0xFF8B6BB8),
        ];
        final hour = s.clock().hour;
        final hello = hour < 5 || hour >= 18 ? 'Bonsoir' : 'Bonjour';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KOKOON BÉBÉ · ${capitalize(frDay(s.clock())).toUpperCase()}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: KColors.muted,
                        ),
                      ),
                      Text(
                        '$hello ${s.me.label} 👋',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const PersonPill(),
                const SizedBox(width: 4),
                IconButton.outlined(
                  tooltip: 'Réglages',
                  icon: const Icon(Icons.tune),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SettingsScreen(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (i, k) in kids.indexed)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _KidChip(
                        child: k,
                        color: palette[i % palette.length],
                        selected: k.id == current.id,
                        onTap: () => s.selectedChildId.value = k.id,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${current.firstName} · ${current.ageLabel(s.clock())}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: KColors.muted,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: pending ? KColors.warm : KColors.soft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    pending ? 'En attente d’envoi' : '✓ Synchronisé',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Onglet enfant de la maquette : pastille colorée avec l'initiale.
class _KidChip extends StatelessWidget {
  const _KidChip({
    required this.child,
    required this.color,
    required this.selected,
    required this.onTap,
  });
  final Child child;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: selected ? 1.0 : 0.95,
    duration: const Duration(milliseconds: 180),
    child: Material(
      color: selected ? color.withValues(alpha: 0.14) : KColors.card,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? color : KColors.line,
          width: selected ? 2 : 1.5,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(5, 5, 14, 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: color,
                child: Text(
                  child.firstName.characters.first.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                child.firstName,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _NextAppointmentCard extends StatelessWidget {
  const _NextAppointmentCard({required this.o, required this.onOpenAgenda});
  final PediatricOverview o;
  final VoidCallback onOpenAgenda;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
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
    if (KStyle.current.isNew) {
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
    return Material(
      color: KColors.accent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => AppointmentScreen(appointmentId: a.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PROCHAIN RDV · ${relativeDay(a.scheduledAt, s.clock()).toUpperCase()}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${capitalize(frDay(a.scheduledAt))} · ${frTime(a.scheduledAt)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${o.whoOf(a)} · ${o.reasonOf(a)}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 60,
                    height: 60,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox.expand(
                          child: CircularProgressIndicator(
                            value: ready / 100,
                            strokeWidth: 5,
                            color: Colors.white,
                            backgroundColor: Colors.white24,
                          ),
                        ),
                        Text(
                          '$ready%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _Pill('$n question${n > 1 ? 's' : ''} en attente'),
                  if (a.withVaccine)
                    _Pill(
                      'Vaccin : ${a.prepDone.length}/${vaccinePrep.length} prêt',
                      warm: true,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, {this.warm = false});
  final String text;
  final bool warm;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: warm ? KColors.warm : KColors.cream,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
    ),
  );
}

/// Rappels sur l'accueil : consultation en cours, compte-rendu à compléter.
class _ReportReminders extends StatelessWidget {
  const _ReportReminders({required this.o});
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
              child: Material(
                color: running
                    ? KColors.alert
                    : switch (KStyle.current) {
                        KStyle.cocon => KColors.card,
                        KStyle.carnet => KColors.warm,
                        KStyle.mosaique => KStyle.current.tint(3),
                        _ => KColors.warm,
                      },
                borderRadius: BorderRadius.circular(KStyle.current.radius),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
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
                  trailing: Text(
                    running ? 'Reprendre' : 'Compléter',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: running ? Colors.white : KColors.sageDark,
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

/// Garde du jour : qui récupère, et quand partir du travail.
class _CareTodayCard extends StatelessWidget {
  const _CareTodayCard();

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return ValueListenableBuilder<String?>(
      valueListenable: s.selectedChildId,
      builder: (context, childId, _) => FamilyDataBuilder(
        builder: (context, data) {
          if (childId == null) return const SizedBox.shrink();
          final day = data.careDay(childId, data.now);
          if (!careCardVisible(day, data.now)) return const SizedBox.shrink();
          final reminder = data.planOf(childId)?.leaveReminderMinutes ?? 40;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: ListTile(
                leading: Icon(
                  day.away
                      ? Icons.child_friendly_outlined
                      : Icons.home_outlined,
                  color: KColors.sageDark,
                ),
                title: const Text(
                  'Garde aujourd’hui',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(careSummary(day, reminder)),
              ),
            ),
          );
        },
      ),
    );
  }
}
