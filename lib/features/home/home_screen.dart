import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/child.dart';
import '../../core/models/family.dart';
import '../agenda/agenda_logic.dart';
import '../agenda/appointment_screen.dart';
import '../agenda/pediatric_builder.dart';
import '../consultation/consultation_screen.dart';
import '../consultation/report_screen.dart';
import '../agenda/care_tab.dart';
import '../family/family_screen.dart';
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
        child: StreamBuilder<List<Child>>(
          stream: s.children.watchItems(),
          builder: (context, snap) {
            final kids = snap.data ?? const <Child>[];
            return PediatricBuilder(
              builder: (context, o, pending) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  children: [
                    _ChildHeader(kids: kids, pending: pending),
                    const SizedBox(height: 14),
                    if (kids
                            .where((k) => k.id == s.selectedChildId.value)
                            .firstOrNull
                        case final child?)
                      KokoCard(child: child, overview: o),
                    _ReportReminders(o: o),
                    _NextAppointmentCard(o: o, onOpenAgenda: onOpenAgenda),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 56,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: KColors.sand,
                          side: const BorderSide(color: KColors.sage, width: 2),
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
                    const SizedBox(height: 12),
                    if (s.selectedChildId.value case final id?)
                      JournalCard(childId: id),
                    const _CareTodayCard(),
                    TransmissionsFeed(childId: s.selectedChildId.value),
                    const _TreatmentsCard(),
                    if (o.upcoming.length > 1)
                      Card(
                        child: ListTile(
                          onTap: onOpenAgenda,
                          title: Text(
                            '${o.upcoming.length} RDV à venir',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            'Dernier prévu : ${frDayShort(o.upcoming.last.scheduledAt)} ${o.upcoming.last.scheduledAt.year}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                        ),
                      ),
                  ],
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
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (kids.length > 1)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final k in kids)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(k.firstName),
                          selected: k.id == current.id,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: k.id == current.id
                                ? Colors.white
                                : KColors.ink,
                          ),
                          onSelected: (_) => s.selectedChildId.value = k.id,
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: KColors.soft,
                  child: Text(
                    current.firstName.characters.first,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: KColors.sageDark,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        current.firstName,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        current.ageLabel(s.clock()),
                        style: const TextStyle(color: KColors.muted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: pending ? const Color(0xFFF6E3B4) : KColors.soft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    pending ? 'En attente d’envoi' : 'Synchronisé',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Famille et invitations',
                  icon: const Icon(Icons.group_outlined),
                  onPressed: () => openFamilyScreen(context),
                ),
                IconButton(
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
          ],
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
    return Material(
      color: KColors.sageDark,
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
                          style: const TextStyle(
                            color: KColors.soft,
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
                        CircularProgressIndicator(
                          value: ready / 100,
                          strokeWidth: 6,
                          color: Colors.white,
                          backgroundColor: Colors.white24,
                        ),
                        Text(
                          '$ready %',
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
                color: running ? KColors.alert : KColors.warm,
                borderRadius: BorderRadius.circular(20),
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
            color: KColors.ink,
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
                leading: const Icon(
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
