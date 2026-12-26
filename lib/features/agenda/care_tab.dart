import 'package:material_ui/material_ui.dart';

import '../../app/landscape.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/childcare.dart';
import '../../core/models/family.dart';
import '../../core/models/treatment.dart';
import '../family_data/family_data.dart';
import 'month_summary.dart';
import '../koko/koko_help.dart';

const _weekdays = [
  'Lundi',
  'Mardi',
  'Mercredi',
  'Jeudi',
  'Vendredi',
  'Samedi',
  'Dimanche',
];

String hm(int? m) =>
    m == null ? '–' : '${m ~/ 60}h${(m % 60).toString().padLeft(2, '0')}';

/// Heure à laquelle partir du travail pour récupérer l'enfant.
int? leaveAt(CareDay d, int reminderMinutes) =>
    d.pickMinutes == null ? null : d.pickMinutes! - reminderMinutes;

/// Enregistre la semaine type (crée le document la première fois).
void saveCarePlan(
  AppSession s,
  String childId,
  CarePlan? current,
  Map<int, CareDay> days, {
  int? reminder,
}) {
  if (current == null) {
    s.carePlans.create(
      CarePlan(
        s.carePlans.newMeta(id: childId),
        days: days,
        leaveReminderMinutes: reminder ?? 40,
      ),
    );
  } else {
    s.carePlans.update(current, {
      'days': {for (final e in days.entries) '${e.key}': e.value.toMap()},
      'leaveReminderMinutes': ?reminder,
    });
  }
}

/// Garde : qui garde, qui dépose le matin, qui récupère le soir, et le rappel
/// pour quitter le travail.
class CareTab extends StatelessWidget {
  const CareTab({super.key, required this.tabs});
  final Widget tabs;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return ValueListenableBuilder<String?>(
      valueListenable: s.selectedChildId,
      builder: (context, childId, _) => FamilyDataBuilder(
        builder: (context, data) {
          final kid = data.child(childId);
          final plan = childId == null ? null : data.planOf(childId);
          final days = plan?.days ?? CarePlan.defaultDays;
          final reminder = plan?.leaveReminderMinutes ?? 40;
          final today = data.now;
          final todayCare = childId == null
              ? null
              : data.careDay(childId, today);
          final tomorrow = DateTime(today.year, today.month, today.day + 1);
          final tomorrowCare = childId == null
              ? null
              : data.careDay(childId, tomorrow);
          return KScaffold(
            appBar: AppBar(
              title: const Text('Agenda'),
              actions: [
                TextButton.icon(
                  onPressed: () => openMonthSummary(context),
                  icon: const Icon(Icons.bar_chart),
                  label: const Text('Bilan du mois'),
                ),
                KokoHelpButton(HelpTopic.garde),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(52),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: tabs,
                ),
              ),
            ),
            side: [tabs],
            body: childId == null || kid == null
                ? const Center(
                    child: Text('Choisissez un enfant sur l’accueil.'),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    children: [
                      if (data.children.length > 1)
                        Wrap(
                          spacing: 6,
                          children: [
                            for (final k in data.children)
                              ChoiceChip(
                                label: Text(k.firstName),
                                selected: k.id == childId,
                                onSelected: (_) =>
                                    s.selectedChildId.value = k.id,
                              ),
                          ],
                        ),
                      _DayCard(
                        title: 'Aujourd’hui',
                        day: todayCare!,
                        reminder: reminder,
                      ),
                      _DayCard(
                        title: 'Demain',
                        day: tomorrowCare!,
                        reminder: reminder,
                      ),
                      const SizedBox(height: 12),
                      SectionLabel('Semaine type de ${kid.firstName}'),
                      for (var d = 1; d <= 7; d++)
                        Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text(
                              '${_weekdays[d - 1]} · ${days[d]!.keeper == Giver.parents ? 'à la maison' : days[d]!.keeper.label}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: days[d]!.away
                                ? Text(
                                    'Dépôt ${hm(days[d]!.dropMinutes)}${days[d]!.dropBy == null ? '' : ' par ${FamilyWords.who(days[d]!.dropBy!)}'} · retour ${hm(days[d]!.pickMinutes)}${days[d]!.pickBy == null ? '' : ' par ${FamilyWords.who(days[d]!.pickBy!)}'}',
                                  )
                                : null,
                            trailing: const Icon(Icons.edit_outlined),
                            onTap: () =>
                                _editDay(context, data, childId, plan, days, d),
                          ),
                        ),
                      const SizedBox(height: 12),
                      const SectionLabel('Rappel pour partir du travail'),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              IconButton.filledTonal(
                                onPressed: reminder <= 10
                                    ? null
                                    : () => saveCarePlan(
                                        s,
                                        childId,
                                        plan,
                                        days,
                                        reminder: reminder - 5,
                                      ),
                                icon: const Icon(Icons.remove),
                              ),
                              Expanded(
                                child: Text(
                                  '$reminder min avant la récupération',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              IconButton.filledTonal(
                                onPressed: () => saveCarePlan(
                                  s,
                                  childId,
                                  plan,
                                  days,
                                  reminder: reminder + 5,
                                ),
                                icon: const Icon(Icons.add),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Text(
                        'Les jours de vacances ou de fermeture ajoutés au calendrier remplacent la semaine type.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: KColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }

  Future<void> _editDay(
    BuildContext context,
    FamilyData data,
    String childId,
    CarePlan? plan,
    Map<int, CareDay> days,
    int weekday,
  ) async {
    final s = SessionScope.of(context);
    final members = await s.family
        .watchMembers(s.familyId)
        .first
        .catchError((_) => <Member>[]);
    if (!context.mounted) return;
    final updated = await showModalBottomSheet<(CareDay, Set<int>)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: KColors.cream,
      builder: (_) => _DaySheet(
        weekday: weekday,
        day: days[weekday]!,
        days: days,
        people: carePeople(members, s.me),
      ),
    );
    if (updated != null) {
      saveCarePlan(s, childId, plan, {
        ...days,
        for (final d in {weekday, ...updated.$2}) d: updated.$1,
      });
    }
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.title,
    required this.day,
    required this.reminder,
  });
  final String title;
  final CareDay day;
  final int reminder;
  @override
  Widget build(BuildContext context) {
    final leave = leaveAt(day, reminder);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$title · ${day.away ? day.keeper.label : 'à la maison'}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            if (day.away) ...[
              const SizedBox(height: 4),
              Text(
                'Matin : ${FamilyWords.whoOrNull(day.dropBy) ?? 'à préciser'} dépose à ${hm(day.dropMinutes)}',
              ),
              Text(
                'Soir : ${FamilyWords.whoOrNull(day.pickBy) ?? 'à préciser'} récupère à ${hm(day.pickMinutes)}',
              ),
              if (leave != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '⏰ Partir du travail à ${hm(leave)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: KColors.important,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Personnes proposées pour déposer / récupérer : chaque membre une seule
/// fois, sous son prénom (« Jimy » remplace « Papa » s'il s'est déclaré papa).
List<String> carePeople(List<Member> members, Member me) {
  final all = {
    for (final m in [me, ...members]) m.uid: m,
  }.values.toList();
  final out = <String>[];
  void add(String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    if (out.any((o) => o.toLowerCase() == n.toLowerCase())) return;
    out.add(n);
  }

  for (final role in [ParentRole.maman, ParentRole.papa]) {
    add(role.label);
  }
  FamilyWords.learn(all);
  for (final m in all) {
    add(FamilyWords.who(m.label));
  }
  bool has(String word) =>
      out.any((o) => o.toLowerCase().contains(word.toLowerCase()));
  if (!has('mamie')) add('Mamie');
  if (!has('nounou')) add('Nounou');
  return out;
}

class _DaySheet extends StatefulWidget {
  const _DaySheet({
    required this.weekday,
    required this.day,
    required this.days,
    required this.people,
  });
  final int weekday;
  final CareDay day;
  final Map<int, CareDay> days;
  final List<String> people;
  @override
  State<_DaySheet> createState() => _DaySheetState();
}

class _DaySheetState extends State<_DaySheet> {
  late Giver _keeper = widget.day.keeper;
  late String? _dropBy = widget.day.dropBy;
  late String? _pickBy = widget.day.pickBy;
  late int _drop = widget.day.dropMinutes ?? 8 * 60 + 30;
  late int _pick = widget.day.pickMinutes ?? 17 * 60 + 30;

  /// Autres jours qui recevront la même organisation.
  final Set<int> _alsoDays = {};

  /// Jour précédent (en remontant la semaine) où l'enfant est gardé.
  (int, CareDay)? get _previous {
    for (var i = 1; i < 7; i++) {
      final d = (widget.weekday - 1 - i) % 7 + 1;
      final day = widget.days[d];
      if (day != null && day.away) return (d, day);
    }
    return null;
  }

  void _copy(CareDay d) => setState(() {
    _keeper = d.keeper;
    _dropBy = d.dropBy;
    _pickBy = d.pickBy;
    _drop = d.dropMinutes ?? _drop;
    _pick = d.pickMinutes ?? _pick;
  });

  Future<int?> _time(int m) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
    );
    return t == null ? null : t.hour * 60 + t.minute;
  }

  Widget _people(String? value, ValueChanged<String> onPick) => Wrap(
    spacing: 6,
    children: [
      for (final p in widget.people.toSet())
        ChoiceChip(
          label: Text(p),
          selected: value == p,
          onSelected: (_) => onPick(p),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final away = _keeper != Giver.parents;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _weekdays[widget.weekday - 1],
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          if (_previous case (final pd, final prev)?) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _copy(prev),
              icon: const Icon(Icons.content_copy, size: 18),
              label: Text(
                'Comme ${_weekdays[pd - 1].toLowerCase()} : ${prev.keeper.label}, '
                '${hm(prev.dropMinutes)}–${hm(prev.pickMinutes)}',
              ),
            ),
          ],
          const SizedBox(height: 10),
          const SectionLabel('Qui garde'),
          Wrap(
            spacing: 6,
            children: [
              for (final g in Giver.values.where((g) => g != Giver.selonGarde))
                ChoiceChip(
                  label: Text(g == Giver.parents ? 'À la maison' : g.label),
                  selected: _keeper == g,
                  onSelected: (_) => setState(() => _keeper = g),
                ),
            ],
          ),
          if (away) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(child: SectionLabel('Le matin, qui dépose')),
                TextButton(
                  onPressed: () async {
                    final m = await _time(_drop);
                    if (m != null) setState(() => _drop = m);
                  },
                  child: Text(hm(_drop)),
                ),
              ],
            ),
            _people(_dropBy, (p) => setState(() => _dropBy = p)),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(child: SectionLabel('Le soir, qui récupère')),
                TextButton(
                  onPressed: () async {
                    final m = await _time(_pick);
                    if (m != null) setState(() => _pick = m);
                  },
                  child: Text(hm(_pick)),
                ),
              ],
            ),
            _people(_pickBy, (p) => setState(() => _pickBy = p)),
          ],
          const SizedBox(height: 14),
          const SectionLabel('Pareil pour les autres jours'),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ActionChip(
                label: const Text('Lun → ven'),
                onPressed: () => setState(
                  () => _alsoDays
                    ..clear()
                    ..addAll([1, 2, 3, 4, 5]..remove(widget.weekday)),
                ),
              ),
              for (var d = 1; d <= 7; d++)
                if (d != widget.weekday)
                  FilterChip(
                    label: Text(_weekdays[d - 1].substring(0, 3)),
                    selected: _alsoDays.contains(d),
                    onSelected: (v) => setState(
                      () => v ? _alsoDays.add(d) : _alsoDays.remove(d),
                    ),
                  ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: () => Navigator.pop(context, (
                away
                    ? CareDay(
                        keeper: _keeper,
                        dropBy: _dropBy,
                        dropMinutes: _drop,
                        pickBy: _pickBy,
                        pickMinutes: _pick,
                      )
                    : const CareDay(),
                _alsoDays,
              )),
              child: Text(
                _alsoDays.isEmpty
                    ? 'Enregistrer'
                    : 'Enregistrer pour ${_alsoDays.length + 1} jours',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Utilisé par l'accueil : résumé de la garde du jour.
/// L'encart « Garde aujourd'hui » disparaît de l'accueil une fois l'heure
/// de récupération passée (le bébé est rentré, l'info ne sert plus).
bool careCardVisible(CareDay d, DateTime now) {
  final pick = d.pickMinutes;
  if (!d.away || pick == null) return true;
  return now.hour * 60 + now.minute < pick;
}

String careSummary(CareDay d, int reminder) {
  if (!d.away) return 'À la maison aujourd’hui';
  final leave = leaveAt(d, reminder);
  return '${d.keeper.label} · ${FamilyWords.whoOrNull(d.pickBy) ?? 'retour'} à ${hm(d.pickMinutes)}${leave == null ? '' : ' · partir à ${hm(leave)}'}';
}
