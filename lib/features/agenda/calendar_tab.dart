import '../../core/models/family.dart';

import 'package:material_ui/material_ui.dart';

import '../koko/koko_avatar.dart';

import '../../app/landscape.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/family_event.dart';
import '../../core/models/pediatric.dart';
import '../../core/models/treatment.dart';
import '../family_data/family_data.dart';
import 'appointment_screen.dart';
import 'event_sheet.dart';
import 'month_summary.dart';
import '../koko/koko_help.dart';

/// Une ligne du calendrier familial : un RDV ou un événement, un jour donné.
class CalendarItem {
  const CalendarItem({
    required this.day,
    required this.title,
    required this.subtitle,
    required this.color,
    this.time,
    this.appointment,
    this.event,
    this.childIds = const [],
  });
  final DateTime day;
  final String title;
  final String subtitle;
  final Color color;
  final DateTime? time;
  final Appointment? appointment;
  final FamilyEvent? event;
  final List<String> childIds;
}

/// Éléments du calendrier sur [days] jours à partir d'aujourd'hui.
List<CalendarItem> calendarItems(
  FamilyData data, {
  String? childId,
  int days = 60,
  DateTime? from,
}) {
  final today = from ?? DateTime(data.now.year, data.now.month, data.now.day);
  final last = today.add(Duration(days: days));
  final items = <CalendarItem>[];
  for (final a in data.appointments) {
    if (a.status == AppointmentStatus.cancelled) continue;
    if (childId != null && a.childId != childId) continue;
    final d = DateTime(
      a.scheduledAt.year,
      a.scheduledAt.month,
      a.scheduledAt.day,
    );
    if (d.isBefore(today) || d.isAfter(last)) continue;
    final p = data.practitionerOf(a);
    items.add(
      CalendarItem(
        day: d,
        time: a.scheduledAt,
        title: '${data.child(a.childId)?.firstName ?? ''} · ${a.whoLabel(p)}',
        subtitle: [?a.reasonDetail, if (a.withVaccine) 'vaccin'].join(' · '),
        color: data.colorOf(a.childId),
        appointment: a,
        childIds: [a.childId],
      ),
    );
  }
  for (final e in data.events) {
    if (childId != null && !e.concerns(childId)) continue;
    final cat = data.categoryOf(e.category);
    for (
      var d = e.start;
      !d.isAfter(e.end);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      final day = DateTime(d.year, d.month, d.day);
      if (day.isBefore(today) || day.isAfter(last)) continue;
      items.add(
        CalendarItem(
          day: day,
          time: e.allDay ? null : e.start,
          title: e.title,
          subtitle: [
            cat.label,
            if (e.childIds.isNotEmpty)
              e.childIds
                  .map((id) => data.child(id)?.firstName ?? '')
                  .join(', '),
            if (e.keeper != null) 'garde : ${e.keeper!.label.toLowerCase()}',
          ].join(' · '),
          color: Color(cat.color),
          event: e,
          childIds: e.childIds,
        ),
      );
    }
  }
  items.sort((a, b) {
    final c = a.day.compareTo(b.day);
    if (c != 0) return c;
    return (a.time ?? a.day).compareTo(b.time ?? b.day);
  });
  return items;
}

/// Calendrier familial : tous les RDV et événements de tous les enfants,
/// filtrable, avec les jours off et les jours chargés en un coup d'œil.
class CalendarTab extends StatefulWidget {
  const CalendarTab({super.key, required this.tabs});
  final Widget tabs;
  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  String? _child; // null = toute la famille
  bool _month = true;
  DateTime? _shown; // premier jour du mois affiché
  DateTime? _picked;

  @override
  Widget build(BuildContext context) {
    return FamilyDataBuilder(
      builder: (context, data) {
        final items = calendarItems(data, childId: _child);
        final byDay = <DateTime, List<CalendarItem>>{};
        for (final i in items) {
          byDay.putIfAbsent(i.day, () => []).add(i);
        }
        final rdv = items.where((i) => i.appointment != null).length;
        // Jours off : du lundi au vendredi seulement (un week-end de
        // fermeture n'est pas une fermeture).
        final offDays = byDay.entries
            .where((e) => e.key.weekday <= DateTime.friday)
            .map((e) => e.value)
            .where(
              (l) => l.any(
                (i) =>
                    i.event?.category == 'vacances' ||
                    i.event?.category == 'fermeture',
              ),
            )
            .length;
        final busy = byDay.values
            .where((l) => l.where((i) => i.appointment != null).length >= 2)
            .length;
        return KScaffold(
          appBar: AppBar(
            title: const Text('Agenda'),
            actions: [
              TextButton.icon(
                onPressed: () => openMonthSummary(context),
                icon: const Icon(Icons.bar_chart),
                label: const Text('Bilan du mois'),
              ),
              KokoHelpButton(HelpTopic.calendrier),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(52),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: widget.tabs,
              ),
            ),
          ),
          side: [widget.tabs],
          floatingActionButton: _month
              ? null
              : FloatingActionButton.extended(
                  heroTag: 'fab-cal',
                  onPressed: () => showEventSheet(context, data: data),
                  icon: const Icon(Icons.add),
                  label: const Text('Événement'),
                ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
            children: [
              Wrap(
                runSpacing: 4,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: const Text('Toute la famille'),
                      selected: _child == null,
                      onSelected: (_) => setState(() => _child = null),
                    ),
                  ),
                  for (final k in data.children)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        avatar: CircleAvatar(
                          radius: 6,
                          backgroundColor: data.colorOf(k.id),
                        ),
                        label: Text(k.firstName),
                        selected: _child == k.id,
                        onSelected: (_) => setState(() => _child = k.id),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _Stat('$rdv', 'RDV d’ici 2 mois'),
                  _Stat('$offDays', 'jours off'),
                  _Stat('$busy', 'jours à 2 RDV'),
                ],
              ),
              const SizedBox(height: 10),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: true, label: Text('Mois')),
                  ButtonSegment(value: false, label: Text('Liste')),
                ],
                selected: {_month},
                onSelectionChanged: (v) => setState(() => _month = v.first),
              ),
              const SizedBox(height: 8),
              if (_month)
                _MonthView(
                  data: data,
                  childId: _child,
                  month: _shown ?? DateTime(data.now.year, data.now.month),
                  picked:
                      _picked ??
                      DateTime(data.now.year, data.now.month, data.now.day),
                  onMonth: (m) => setState(() => _shown = m),
                  onPick: (d) => setState(() => _picked = d),
                )
              else if (byDay.isEmpty)
                Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Rien de prévu dans les 2 prochains mois.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: KColors.muted),
                  ),
                ),
              if (!_month)
                for (final e in byDay.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 12, 0, 4),
                    child: SectionLabel(
                      '${capitalize(frDay(e.key))}${e.value.where((i) => i.appointment != null).length >= 2 ? ' · 2 RDV' : ''}',
                    ),
                  ),
                  for (final i in e.value) _ItemTile(item: i, data: data),
                ],
            ],
          ),
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Card(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: KColors.muted),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.item, required this.data});
  final CalendarItem item;
  final FamilyData data;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: Container(
        width: 6,
        height: 36,
        decoration: BoxDecoration(
          color: item.color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      title: Text(
        [if (item.time != null) frTime(item.time!), item.title].join(' · '),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: item.subtitle.isEmpty ? null : Text(item.subtitle),
      trailing: Icon(
        item.appointment != null
            ? Icons.medical_services_outlined
            : Icons.event,
        color: item.color,
      ),
      onTap: () {
        if (item.appointment != null) {
          SessionScope.of(context).selectedChildId.value =
              item.appointment!.childId;
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) =>
                  AppointmentScreen(appointmentId: item.appointment!.id),
            ),
          );
        } else if (item.event != null) {
          showEventSheet(context, data: data, existing: item.event);
        }
      },
    ),
  );
}

/// Vue mois : chaque jour coloré par ses événements (vacances, fermeture…),
/// une pastille par RDV, et le détail du jour touché en dessous.
class _MonthView extends StatelessWidget {
  const _MonthView({
    required this.data,
    required this.childId,
    required this.month,
    required this.picked,
    required this.onMonth,
    required this.onPick,
  });
  final FamilyData data;
  final String? childId;
  final DateTime month;
  final DateTime picked;
  final ValueChanged<DateTime> onMonth;
  final ValueChanged<DateTime> onPick;

  static const _months = [
    'Janvier',
    'Février',
    'Mars',
    'Avril',
    'Mai',
    'Juin',
    'Juillet',
    'Août',
    'Septembre',
    'Octobre',
    'Novembre',
    'Décembre',
  ];

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month);
    final nextMonth = DateTime(month.year, month.month + 1);
    final daysIn = nextMonth.difference(first).inDays;
    final items = calendarItems(
      data,
      childId: childId,
      from: first,
      days: daysIn - 1,
    );
    final byDay = <DateTime, List<CalendarItem>>{};
    for (final i in items) {
      byDay.putIfAbsent(i.day, () => []).add(i);
    }
    final today = DateTime(data.now.year, data.now.month, data.now.day);
    final lead = first.weekday - 1;
    final accent = Theme.of(context).colorScheme.primary;
    final dayItems = byDay[picked] ?? const <CalendarItem>[];
    final care = childId == null && data.children.length > 1
        ? null
        : data.careDay(childId ?? data.children.firstOrNull?.id ?? '', picked);

    // Conseil de Koko : les jours à 2 RDV ou un RDV pendant une fermeture.
    String? warning;
    for (final e in byDay.entries) {
      final rdv = e.value.where((i) => i.appointment != null).length;
      final closed = e.value.any((i) => i.event?.category == 'fermeture');
      if (rdv >= 2) {
        warning =
            'Le ${frDayShort(e.key)}, il y a $rdv RDV le même jour : vérifiez qui y va.';
        break;
      }
      if (rdv >= 1 && closed) {
        warning =
            'Le ${frDayShort(e.key)}, un RDV tombe un jour de fermeture : pensez à la garde.';
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (warning != null)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: KColors.warm,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const KokoAvatar(size: 32),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(warning, style: const TextStyle(fontSize: 13)),
                ),
              ],
            ),
          ),
        Row(
          children: [
            IconButton.outlined(
              tooltip: 'Mois précédent',
              onPressed: () => onMonth(DateTime(month.year, month.month - 1)),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                '${_months[month.month - 1]} ${month.year}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton.outlined(
              tooltip: 'Mois suivant',
              onPressed: () => onMonth(DateTime(month.year, month.month + 1)),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final d in ['L', 'M', 'M', 'J', 'V', 'S', 'D'])
              Expanded(
                child: Text(
                  d,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: KColors.muted,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          childAspectRatio: 0.9,
          children: [
            for (var i = 0; i < lead; i++) const SizedBox.shrink(),
            for (var n = 1; n <= daysIn; n++)
              Builder(
                builder: (context) {
                  final day = DateTime(month.year, month.month, n);
                  final list = byDay[day] ?? const <CalendarItem>[];
                  final ev = list.where((i) => i.event != null).firstOrNull;
                  final rdvs = list
                      .where((i) => i.appointment != null)
                      .toList();
                  final isToday = day == today;
                  final isPicked = day == picked;
                  return Material(
                    color: ev == null
                        ? KColors.card
                        : ev.color.withValues(alpha: 0.45),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isPicked
                            ? accent
                            : (isToday ? KColors.important : KColors.line),
                        width: isPicked || isToday ? 2 : 1,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onPick(day),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$n',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isToday || rdvs.isNotEmpty
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (final r in rdvs.take(3))
                                Container(
                                  width: 7,
                                  height: 7,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: day.isBefore(today)
                                        ? KColors.muted
                                        : r.color,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 4,
          children: [
            for (final k in data.children)
              _Legend(
                color: data.colorOf(k.id),
                label: 'RDV ${k.firstName}',
                round: true,
              ),
            for (final c in data.categories.take(6))
              _Legend(color: Color(c.color), label: c.label),
          ],
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  capitalize(frDay(picked)),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                if (dayItems.isEmpty)
                  Text(
                    'Rien de prévu ce jour-là.',
                    style: TextStyle(color: KColors.muted),
                  ),
                for (final i in dayItems) _ItemTile(item: i, data: data),
                if (care != null && !care.away)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: KColors.sand,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'Garde : ${care.keeper.label}'
                      '${care.dropBy == null ? '' : ' · dépose ${FamilyWords.who(care.dropBy!)}'}'
                      '${care.pickBy == null ? '' : ' · récupère ${FamilyWords.who(care.pickBy!)}'}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => showEventSheet(context, data: data),
                  icon: const Icon(Icons.add),
                  label: const Text('Événement'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label, this.round = false});
  final Color color;
  final String label;
  final bool round;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: round ? 8 : 12,
        height: round ? 8 : 12,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(round ? 4 : 3),
        ),
      ),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(fontSize: 12)),
    ],
  );
}
