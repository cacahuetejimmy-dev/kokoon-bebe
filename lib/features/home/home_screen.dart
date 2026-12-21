import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/child.dart';
import '../agenda/agenda_logic.dart';
import '../agenda/appointment_screen.dart';
import '../agenda/pediatric_builder.dart';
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
