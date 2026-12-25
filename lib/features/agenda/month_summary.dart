import 'package:material_ui/material_ui.dart';

import '../../app/landscape.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/pediatric.dart';
import '../../core/models/treatment.dart';
import '../family_data/family_data.dart';
import '../koko/koko_help.dart';

/// Chiffres d'un mois pour un enfant : jours de garde par personne,
/// RDV par type, événements du calendrier.
class MonthSummary {
  MonthSummary({
    required this.month,
    required this.careDays,
    required this.carePast,
    required this.appointments,
    required this.byKind,
    required this.visits,
    required this.vaccines,
    required this.unplanned,
    required this.cancelled,
    required this.eventDays,
  });

  final DateTime month;

  /// Jours par personne qui garde (parents = à la maison), sur tout le mois.
  final Map<Giver, int> careDays;

  /// Même chose, mais seulement jusqu'à aujourd'hui (jours « faits »).
  final Map<Giver, int> carePast;
  final int appointments;
  final Map<String, int> byKind;
  final int visits;
  final int vaccines;
  final int unplanned;
  final int cancelled;

  /// Nombre de jours par catégorie d'événement (vacances, fermeture…).
  final Map<String, int> eventDays;
}

MonthSummary monthSummary(FamilyData data, String childId, DateTime month) {
  final first = DateTime(month.year, month.month);
  final next = DateTime(month.year, month.month + 1);
  final today = DateTime(data.now.year, data.now.month, data.now.day);
  final care = <Giver, int>{};
  final past = <Giver, int>{};
  for (
    var d = first;
    d.isBefore(next);
    d = DateTime(d.year, d.month, d.day + 1)
  ) {
    final k = data.careDay(childId, d).keeper;
    care[k] = (care[k] ?? 0) + 1;
    if (!d.isAfter(today)) past[k] = (past[k] ?? 0) + 1;
  }

  final appts = data.appointments
      .where(
        (a) =>
            a.childId == childId &&
            !a.scheduledAt.isBefore(first) &&
            a.scheduledAt.isBefore(next),
      )
      .toList();
  final kept = appts.where((a) => a.status != AppointmentStatus.cancelled);
  final byKind = <String, int>{};
  for (final a in kept) {
    final label =
        a.unplannedPlace ?? data.practitionerOf(a)?.kind.label ?? 'Autre';
    byKind[label] = (byKind[label] ?? 0) + 1;
  }

  final eventDays = <String, int>{};
  for (final e in data.events) {
    if (e.childIds.isNotEmpty && !e.childIds.contains(childId)) continue;
    final label = data.categoryOf(e.category).label;
    // Fermetures et vacances : seuls les jours du lundi au vendredi comptent.
    final weekdaysOnly = e.category == 'fermeture' || e.category == 'vacances';
    // Même convention que le calendrier : le jour de fin est compris.
    final lastDay = DateTime(e.end.year, e.end.month, e.end.day);
    var n = 0;
    for (
      var d = DateTime(e.start.year, e.start.month, e.start.day);
      !d.isAfter(lastDay);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      if (d.isBefore(first) || !d.isBefore(next)) continue;
      if (weekdaysOnly && d.weekday > DateTime.friday) continue;
      n++;
    }
    if (n > 0) eventDays[label] = (eventDays[label] ?? 0) + n;
  }

  return MonthSummary(
    month: first,
    careDays: care,
    carePast: past,
    appointments: kept.length,
    byKind: byKind,
    visits: kept
        .where((a) => a.reason == AppointmentReason.visiteObligatoire)
        .length,
    vaccines: kept.where((a) => a.withVaccine).length,
    unplanned: kept
        .where((a) => (a.reasonDetail ?? '').startsWith('RDV imprévu'))
        .length,
    cancelled: appts.length - kept.length,
    eventDays: eventDays,
  );
}

const _months = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

String _careLabel(Giver g) => switch (g) {
  Giver.parents => 'À la maison (parents)',
  Giver.creche => 'Crèche',
  Giver.nounou => 'Nounou',
  Giver.mamie => 'Mamie',
  Giver.selonGarde => 'Autre',
};

Future<void> openMonthSummary(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => const MonthSummaryScreen()));

class MonthSummaryScreen extends StatefulWidget {
  const MonthSummaryScreen({super.key});
  @override
  State<MonthSummaryScreen> createState() => _MonthSummaryScreenState();
}

class _MonthSummaryScreenState extends State<MonthSummaryScreen> {
  int _offset = 0;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return KScaffold(
      appBar: AppBar(
        title: const Text('Bilan du mois'),
        actions: const [KokoHelpButton(HelpTopic.bilan)],
      ),
      body: ValueListenableBuilder<String?>(
        valueListenable: s.selectedChildId,
        builder: (context, childId, _) => FamilyDataBuilder(
          builder: (context, data) {
            final kid = data.child(childId);
            if (childId == null || kid == null) {
              return const Center(child: Text('Choisissez un enfant.'));
            }
            final month = DateTime(data.now.year, data.now.month + _offset);
            final m = monthSummary(data, childId, month);
            final current = _offset == 0;
            final awayPast = m.carePast.entries
                .where((e) => e.key != Giver.parents)
                .fold(0, (a, e) => a + e.value);
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Mois précédent',
                      onPressed: () => setState(() => _offset--),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        '${_months[month.month - 1]} ${month.year} · ${kid.firstName}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Mois suivant',
                      onPressed: () => setState(() => _offset++),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _Section(
                  icon: Icons.child_friendly_outlined,
                  title: 'Garde',
                  note: current
                      ? '$awayPast jour${awayPast > 1 ? 's' : ''} de garde déjà passé${awayPast > 1 ? 's' : ''} ce mois-ci'
                      : null,
                  rows: [
                    for (final g in [
                      Giver.creche,
                      Giver.nounou,
                      Giver.mamie,
                      Giver.parents,
                    ])
                      if ((m.careDays[g] ?? 0) > 0)
                        (
                          _careLabel(g),
                          '${m.careDays[g]} j'
                              '${current && m.carePast[g] != m.careDays[g] ? ' (${m.carePast[g] ?? 0} déjà)' : ''}',
                        ),
                  ],
                ),
                _Section(
                  icon: Icons.medical_services_outlined,
                  title: 'Rendez-vous',
                  rows: [
                    ('Total', '${m.appointments}'),
                    for (final e in m.byKind.entries) (e.key, '${e.value}'),
                    if (m.visits > 0)
                      ('dont visites obligatoires', '${m.visits}'),
                    if (m.vaccines > 0) ('dont avec vaccin', '${m.vaccines}'),
                    if (m.unplanned > 0) ('dont imprévus', '${m.unplanned}'),
                    if (m.cancelled > 0) ('Annulés', '${m.cancelled}'),
                  ],
                ),
                _Section(
                  icon: Icons.event_outlined,
                  title: 'Calendrier',
                  rows: [
                    for (final e in m.eventDays.entries)
                      (e.key, '${e.value} j'),
                  ],
                  empty: 'Aucun événement ce mois-ci.',
                ),
                Text(
                  'Garde calculée d’après la semaine type et le calendrier '
                  '(vacances, fermetures, gardes ponctuelles).',
                  style: TextStyle(color: KColors.muted, fontSize: 12),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.rows,
    this.note,
    this.empty = 'Rien ce mois-ci.',
  });
  final IconData icon;
  final String title;
  final List<(String, String)> rows;
  final String? note;
  final String empty;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: KColors.accent),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(note!, style: TextStyle(color: KColors.muted)),
              ),
            const SizedBox(height: 6),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(empty, style: TextStyle(color: KColors.muted)),
              ),
            for (final (l, v) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(child: Text(l)),
                    Text(
                      v,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
