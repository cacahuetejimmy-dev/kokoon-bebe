import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/family_event.dart';
import '../../core/models/pediatric.dart';
import '../../core/models/treatment.dart';
import '../family_data/family_data.dart';
import 'appointment_screen.dart';
import 'event_sheet.dart';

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
}) {
  final today = DateTime(data.now.year, data.now.month, data.now.day);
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
        title:
            '${data.child(a.childId)?.firstName ?? ''} · ${p?.name ?? 'Pédiatre'}',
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
        final offDays = byDay.values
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
        return Scaffold(
          appBar: AppBar(
            title: const Text('Agenda'),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(52),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: widget.tabs,
              ),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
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
              const SizedBox(height: 8),
              if (byDay.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Rien de prévu dans les 2 prochains mois.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: KColors.muted),
                  ),
                ),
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
              style: const TextStyle(fontSize: 11.5, color: KColors.muted),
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
