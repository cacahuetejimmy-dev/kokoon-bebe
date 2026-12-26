import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/landscape.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/treatment.dart';
import '../family_data/family_data.dart';
import 'dose_tile.dart';
import 'treatment_sheet.dart';
import '../koko/koko_help.dart';
import '../../app/confirm.dart';
import '../../app/koko_snack.dart';

Future<void> openTreatments(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => const TreatmentsScreen()));

/// Traitements : prises du jour, « qui reçoit quoi », liste des traitements.
class TreatmentsScreen extends StatefulWidget {
  const TreatmentsScreen({super.key});
  @override
  State<TreatmentsScreen> createState() => _TreatmentsScreenState();
}

class _TreatmentsScreenState extends State<TreatmentsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return ValueListenableBuilder<String?>(
      valueListenable: s.selectedChildId,
      builder: (context, childId, _) => FamilyDataBuilder(
        builder: (context, data) {
          final name = data.child(childId)?.firstName ?? '';
          final today = DateTime(data.now.year, data.now.month, data.now.day);
          return KScaffold(
            appBar: AppBar(
              title: Text('Traitements · $name'),
              actions: const [KokoHelpButton(HelpTopic.traitements)],
            ),
            side: [
              SideTabs(
                const ['Aujourd’hui', 'Qui donne', 'Tous'],
                index: _tab,
                select: (i) => setState(() => _tab = i),
              ),
            ],
            floatingActionButton: childId == null
                ? null
                : FloatingActionButton.extended(
                    heroTag: 'fab-traitement',
                    onPressed: () =>
                        showTreatmentSheet(context, childId: childId),
                    icon: const Icon(Icons.add),
                    label: const Text('Traitement'),
                  ),
            body: Column(
              children: [
                if (!Land.of(context))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: SegmentedButton<int>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: 0, label: Text('Aujourd’hui')),
                        ButtonSegment(value: 1, label: Text('Qui donne')),
                        ButtonSegment(value: 2, label: Text('Tous')),
                      ],
                      selected: {_tab},
                      onSelectionChanged: (v) => setState(() => _tab = v.first),
                    ),
                  ),
                Expanded(
                  child: switch (_tab) {
                    0 => _Today(data: data, childId: childId, day: today),
                    1 => _WhoGives(data: data, childId: childId, day: today),
                    _ => _All(data: data, childId: childId),
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Today extends StatelessWidget {
  const _Today({required this.data, required this.childId, required this.day});
  final FamilyData data;
  final String? childId;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final doses = data.dosesOn(childId, day);
    if (doses.isEmpty) {
      return const _Empty('Aucune prise aujourd’hui.');
    }
    final keeper = childId == null ? null : data.keeper(childId!, day);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        if (keeper != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Aujourd’hui, garde : ${keeper.label}. Une prise cochée l’est pour toute la famille.',
              style: TextStyle(color: KColors.muted, height: 1.4),
            ),
          ),
        for (final d in doses)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DoseTile(dose: d),
          ),
      ],
    );
  }
}

class _WhoGives extends StatelessWidget {
  const _WhoGives({
    required this.data,
    required this.childId,
    required this.day,
  });
  final FamilyData data;
  final String? childId;
  final DateTime day;

  String _message(Giver g, List<ScheduledDose> ds, String name, String when) {
    final lines = [
      for (final d in ds)
        '• ${d.plan.time} : ${d.treatment.medication}, ${d.treatment.dose}${d.treatment.notes == null ? '' : ' (${d.treatment.notes})'}',
    ];
    return 'Bonjour, pour $name $when :\n${lines.join('\n')}\nMerci de cocher la prise dans Kokoon une fois donnée.';
  }

  @override
  Widget build(BuildContext context) {
    final name = data.child(childId)?.firstName ?? 'l’enfant';
    final tomorrow = DateTime(day.year, day.month, day.day + 1);
    final sections = <Widget>[];
    for (final (d, label) in [(day, 'aujourd’hui'), (tomorrow, 'demain')]) {
      final byGiver = <Giver, List<ScheduledDose>>{};
      for (final x in data.dosesOn(childId, d)) {
        byGiver.putIfAbsent(x.giver, () => []).add(x);
      }
      if (byGiver.isEmpty) continue;
      sections.add(SectionLabel('${capitalize(label)} · ${frDay(d)}'));
      for (final e in byGiver.entries) {
        sections.add(
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.key.label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  for (final x in e.value)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${x.plan.time} · ${x.treatment.medication} · ${x.treatment.dose}${x.done ? ' ✓' : ''}',
                      ),
                    ),
                  if (e.key != Giver.parents)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(
                              text: _message(e.key, e.value, name, label),
                            ),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            KokoSnackBar(
                              content: Text(
                                'Message pour ${e.key.label.toLowerCase()} copié.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Copier le message'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      }
    }
    if (sections.isEmpty) return const _Empty('Aucune prise prévue.');
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        Text(
          'Chacun ne reçoit que ses prises. Le message copié se colle dans un SMS pour la crèche ou la nounou.',
          style: TextStyle(color: KColors.muted, height: 1.4),
        ),
        const SizedBox(height: 8),
        ...sections,
      ],
    );
  }
}

class _All extends StatelessWidget {
  const _All({required this.data, required this.childId});
  final FamilyData data;
  final String? childId;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final list =
        data.treatments
            .where((t) => childId == null || t.childId == childId)
            .toList()
          ..sort((a, b) => b.startDate.compareTo(a.startDate));
    if (list.isEmpty) {
      return const _Empty(
        'Aucun traitement. Ajoutez-en un avec le bouton « Traitement ».',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        for (final t in list)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              onTap: () =>
                  showTreatmentSheet(context, childId: t.childId, existing: t),
              title: Text(
                '${t.medication} · ${t.dose}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                [
                  t.plans.map((p) => '${p.slot.label} ${p.time}').join(', '),
                  _status(t, data.now),
                ].join('\n'),
              ),
              isThreeLine: true,
              trailing: IconButton(
                tooltip: 'Mettre à la corbeille',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await confirmDelete(
                    context,
                    'Supprimer le traitement ${t.medication} ?',
                    message: 'Ses prises ne seront plus proposées.',
                  )) {
                    s.treatments.softDelete(t);
                  }
                },
              ),
            ),
          ),
      ],
    );
  }

  static String _status(Treatment t, DateTime now) {
    final left = t.daysLeft(now);
    if (left == null) return 'En continu';
    if (left <= 0) return 'Terminé';
    if (left == 1) return 'Dernier jour aujourd’hui';
    return 'Encore $left jours';
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: KColors.muted),
      ),
    ),
  );
}
