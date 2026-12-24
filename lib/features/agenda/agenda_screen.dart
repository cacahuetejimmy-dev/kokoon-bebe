import 'package:material_ui/material_ui.dart';

import '../coach/coach.dart';
import '../../app/session.dart';
import '../../app/style.dart';
import '../../app/theme.dart';
import 'add_appointment_sheet.dart';
import 'appointment_screen.dart';
import 'calendar_tab.dart';
import 'care_tab.dart';
import 'pediatric_builder.dart';
import 'month_summary.dart';
import '../koko/koko_help.dart';

/// Onglet Agenda : rendez-vous, calendrier familial, garde.
class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key});
  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = SegmentedButton<int>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: 0, label: Text('Rendez-vous')),
        ButtonSegment(value: 1, label: Text('Calendrier')),
        ButtonSegment(value: 2, label: Text('Garde')),
      ],
      selected: {_tab},
      onSelectionChanged: (v) => setState(() => _tab = v.first),
    );
    return switch (_tab) {
      0 => _AppointmentsTab(tabs: tabs),
      1 => CalendarTab(tabs: tabs),
      _ => CareTab(tabs: tabs),
    };
  }
}

/// Tous les RDV à venir (souvent pris des mois à l'avance), puis les passés.
class _AppointmentsTab extends StatelessWidget {
  const _AppointmentsTab({required this.tabs});
  final Widget tabs;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return PediatricBuilder(
      builder: (context, o, _) {
        final children = <Widget>[];
        String? lastMonth;
        for (final (i, a) in o.upcoming.indexed) {
          final m = capitalize(frMonth(a.scheduledAt));
          if (m != lastMonth) {
            children.add(
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 14, 0, 6),
                child: SectionLabel(m),
              ),
            );
            lastMonth = m;
          }
          final n = o.openFor(a).length;
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => AppointmentScreen(appointmentId: a.id),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Container(
                          width: 54,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: switch (KStyle.current) {
                              KStyle.carnet => Colors.transparent,
                              KStyle.mosaique =>
                                i == 0
                                    ? KColors.accent
                                    : KStyle.current.tint(
                                        o.upcoming
                                                .map(o.whoOf)
                                                .toSet()
                                                .toList()
                                                .indexOf(o.whoOf(a)) %
                                            4,
                                      ),
                              _ => i == 0 ? KColors.sageDark : KColors.sand,
                            },
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Text(
                                frDay(a.scheduledAt)
                                    .split(' ')
                                    .first
                                    .substring(0, 3)
                                    .toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: KStyle.current == KStyle.carnet
                                      ? KColors.sageDark
                                      : (i == 0 ? Colors.white : KColors.ink),
                                ),
                              ),
                              Text(
                                '${a.scheduledAt.day}',
                                style: TextStyle(
                                  fontFamily: KStyle.current.display,
                                  fontSize: KStyle.current.isNew ? 26 : 20,
                                  height: KStyle.current.isNew ? 1.1 : null,
                                  fontWeight: FontWeight.w800,
                                  color: KStyle.current == KStyle.carnet
                                      ? KColors.sageDark
                                      : (i == 0 ? Colors.white : KColors.ink),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                o.whoOf(a),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${frTime(a.scheduledAt)} · ${o.reasonOf(a)}',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: KColors.muted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                children: [
                                  Text(
                                    n == 0
                                        ? 'Aucune question'
                                        : '$n question${n > 1 ? 's' : ''}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: KColors.sageDark,
                                    ),
                                  ),
                                  if (a.withVaccine)
                                    Text(
                                      '· Vaccin : patchs + frigo',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: KColors.important,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: KColors.muted),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        if (o.upcoming.isEmpty) {
          children.add(
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Aucun RDV à venir.', textAlign: TextAlign.center),
            ),
          );
        }
        if (o.past.isNotEmpty) {
          children.add(
            Padding(
              padding: EdgeInsets.fromLTRB(4, 18, 0, 6),
              child: SectionLabel('RDV passés', color: KColors.muted),
            ),
          );
          for (final a in o.past.take(10)) {
            children.add(
              ListTile(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => AppointmentScreen(appointmentId: a.id),
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                title: Text(
                  o.whoOf(a),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${capitalize(frDay(a.scheduledAt))} · ${o.reasonOf(a)}',
                ),
              ),
            );
          }
        }
        return Scaffold(
          appBar: AppBar(
            title: const Text('Agenda'),
            actions: [
              TextButton.icon(
                onPressed: () => openMonthSummary(context),
                icon: const Icon(Icons.bar_chart),
                label: const Text('Bilan du mois'),
              ),
              KokoHelpButton(HelpTopic.rdv),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(52),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: tabs,
              ),
            ),
          ),
          floatingActionButton: CoachTarget(
            id: 'add-rdv',
            child: FloatingActionButton.extended(
              heroTag: 'fab-rdv',
              backgroundColor: KColors.accent,
              foregroundColor: Colors.white,
              onPressed: () => showAppointmentSheet(
                context,
                overview: o,
                childId: s.selectedChildId.value!,
              ),
              icon: const Icon(Icons.add),
              label: const Text(
                'RDV',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
            children: children,
          ),
        );
      },
    );
  }
}
