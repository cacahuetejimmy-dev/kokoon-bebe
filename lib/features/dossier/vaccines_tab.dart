import 'package:material_ui/material_ui.dart';

import '../coach/coach.dart';
import '../../app/haptics.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/child.dart';
import '../../core/models/pediatric.dart';

/// Repères du calendrier vaccinal français du nourrisson (2025), à vérifier
/// avec le carnet de santé et le pédiatre.
const vaccineSchedule = <(int, String, List<String>)>[
  (2, '2 mois', ['Hexavalent (DTCaP-Hib-HepB)', 'Pneumocoque', 'Rotavirus']),
  (3, '3 mois', ['Méningocoque B', 'Rotavirus']),
  (4, '4 mois', ['Hexavalent (DTCaP-Hib-HepB)', 'Pneumocoque']),
  (5, '5 mois', ['Méningocoque B']),
  (6, '6 mois', ['Méningocoques ACWY']),
  (11, '11 mois', ['Hexavalent (DTCaP-Hib-HepB)', 'Pneumocoque']),
  (12, '12 mois', ['ROR', 'Méningocoques ACWY', 'Méningocoque B']),
  (16, '16 à 18 mois', ['ROR']),
];

class VaccinesTab extends StatelessWidget {
  const VaccinesTab({super.key, required this.child});
  final Child child;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final now = s.clock();
    return StreamBuilder<List<Vaccination>>(
      stream: s.vaccinations.watchItems(),
      builder: (context, snap) {
        final done =
            (snap.data ?? const <Vaccination>[])
                .where((v) => v.childId == child.id)
                .toList()
              ..sort((a, b) => a.date.compareTo(b.date));
        // Associe chaque dose faite à une étape du calendrier, dans l'ordre.
        // Calculé une seule fois ici : la liste se reconstruit au défilement,
        // et un calcul fait pendant l'affichage faisait disparaître les coches.
        final used = <Vaccination>{};
        Vaccination? match(String name) {
          final v = done
              .where((d) => d.name == name && !used.contains(d))
              .firstOrNull;
          if (v != null) used.add(v);
          return v;
        }

        final matched = [
          for (final (_, _, names) in vaccineSchedule)
            [for (final n in names) (n, match(n))],
        ];

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Text(
              'Repères du calendrier vaccinal (France, 2025). Le carnet de santé et le pédiatre font foi.',
              style: TextStyle(color: KColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            for (final (si, (months, label, _)) in vaccineSchedule.indexed) ...[
              Builder(
                builder: (context) {
                  final due = DateTime(
                    child.birthDate.year,
                    child.birthDate.month + months,
                    child.birthDate.day,
                  );
                  final rows = matched[si];
                  final allDone = rows.every((r) => r.$2 != null);
                  final late =
                      !allDone &&
                      now.isAfter(due.add(const Duration(days: 30)));
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: allDone
                        ? KColors.soft
                        : (late ? KColors.warm : KColors.card),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 8, 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (allDone) ...[
                                Icon(
                                  Icons.check_circle,
                                  size: 22,
                                  color: _green,
                                ),
                                const SizedBox(width: 6),
                              ],
                              Expanded(
                                child: Text(
                                  allDone
                                      ? label
                                      : '$label · ${now.isBefore(due) ? 'vers le ${frDate(due)}' : 'à faire'}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (!allDone &&
                                  rows.where((r) => r.$2 == null).length > 1 &&
                                  now.isAfter(due))
                                TextButton(
                                  onPressed: () => _recordAll(context, [
                                    for (final r in rows)
                                      if (r.$2 == null) r.$1,
                                  ], due),
                                  child: const Text('Tout cocher'),
                                ),
                            ],
                          ),
                          for (final (n, v) in rows)
                            Row(
                              children: [
                                CoachTarget(
                                  id: v == null
                                      ? 'vaccine-first'
                                      : 'vaccine-done',
                                  child: IconButton(
                                    tooltip: v == null
                                        ? 'Marquer comme fait'
                                        : 'Modifier',
                                    onPressed: () => v == null
                                        ? _record(context, n, date: due)
                                        : _edit(context, v),
                                    icon: Icon(
                                      v == null
                                          ? Icons.radio_button_unchecked
                                          : Icons.check_circle,
                                      size: 26,
                                      color: v == null ? KColors.muted : _green,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    v == null
                                        ? n
                                        : '$n · ${frDayShort(v.date)}${v.lot == null ? '' : ' · lot ${v.lot}'}',
                                  ),
                                ),
                                if (v != null)
                                  IconButton(
                                    tooltip: 'Modifier la date ou le lot',
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                    ),
                                    onPressed: () => _edit(context, v),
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
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: () => _record(context, null),
              icon: const Icon(Icons.add),
              label: const Text('Autre vaccin'),
            ),
            for (final v in done.where((d) => !used.contains(d)))
              ListTile(
                leading: Icon(Icons.check_circle, color: _green),
                title: Text(v.name),
                subtitle: Text(frDate(v.date)),
                trailing: const Icon(Icons.edit_outlined, size: 18),
                onTap: () => _edit(context, v),
              ),
          ],
        );
      },
    );
  }

  static const _green = Color(0xFF2E9E5B);

  Future<void> _record(
    BuildContext context,
    String? name, {
    DateTime? date,
  }) async {
    final s = SessionScope.of(context);
    final now = s.clock();
    final r = await showDialog<(String, DateTime, String?)>(
      context: context,
      builder: (_) => _VaccineDialog(
        name: name,
        now: now,
        date: date == null || date.isAfter(now) ? now : date,
      ),
    );
    if (r == null || !context.mounted) return;
    Haptics.success(context);
    s.vaccinations.create(
      Vaccination(
        s.vaccinations.newMeta(),
        childId: child.id,
        name: r.$1,
        date: r.$2,
        lot: r.$3,
      ),
    );
  }
}

extension on VaccinesTab {
  /// Corriger la date ou le lot d'un vaccin déjà noté, ou le retirer.
  Future<void> _edit(BuildContext context, Vaccination v) async {
    final s = SessionScope.of(context);
    final r = await showDialog<(String, DateTime, String?)>(
      context: context,
      builder: (_) => _VaccineDialog(
        name: v.name,
        now: s.clock(),
        date: v.date,
        lot: v.lot,
        editing: true,
      ),
    );
    if (r == null || !context.mounted) return;
    if (r.$1.isEmpty) {
      Haptics.warn(context);
      s.vaccinations.softDelete(v);
      return;
    }
    Haptics.success(context);
    s.vaccinations.update(v, {'name': r.$1, 'date': r.$2, 'lot': r.$3});
  }

  /// Rattraper une étape passée : tous ses vaccins d'un coup, même date.
  Future<void> _recordAll(
    BuildContext context,
    List<String> names,
    DateTime due,
  ) async {
    final s = SessionScope.of(context);
    final now = s.clock();
    final d = await showDatePicker(
      context: context,
      helpText: 'Date des ${names.length} vaccins',
      initialDate: due.isAfter(now) ? now : due,
      firstDate: DateTime(now.year - 18),
      lastDate: now,
    );
    if (d == null || !context.mounted) return;
    Haptics.success(context);
    for (final n in names) {
      s.vaccinations.create(
        Vaccination(
          s.vaccinations.newMeta(),
          childId: child.id,
          name: n,
          date: d,
        ),
      );
    }
  }
}

class _VaccineDialog extends StatefulWidget {
  const _VaccineDialog({
    this.name,
    required this.now,
    this.date,
    this.lot,
    this.editing = false,
  });
  final String? name;
  final DateTime now;
  final DateTime? date;
  final String? lot;
  final bool editing;
  @override
  State<_VaccineDialog> createState() => _VaccineDialogState();
}

class _VaccineDialogState extends State<_VaccineDialog> {
  late final _name = TextEditingController(text: widget.name);
  late final _lot = TextEditingController(text: widget.lot);
  late DateTime _date = widget.date ?? widget.now;

  @override
  void dispose() {
    _name.dispose();
    _lot.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.editing ? 'Modifier le vaccin' : 'Vaccin fait'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'Vaccin'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: _date,
              firstDate: DateTime(widget.now.year - 18),
              lastDate: widget.now,
            );
            if (d != null) setState(() => _date = d);
          },
          icon: const Icon(Icons.event),
          label: Text('Le ${frDate(_date)}'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _lot,
          decoration: const InputDecoration(
            labelText: 'N° de lot (étiquette du carnet)',
          ),
        ),
      ],
    ),
    actions: [
      if (widget.editing)
        TextButton(
          onPressed: () => Navigator.pop(context, ('', _date, null)),
          child: Text('Retirer', style: TextStyle(color: KColors.alert)),
        ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: () {
          if (_name.text.trim().isEmpty) return;
          Navigator.pop(context, (
            _name.text.trim(),
            _date,
            _lot.text.trim().isEmpty ? null : _lot.text.trim(),
          ));
        },
        child: const Text('Enregistrer'),
      ),
    ],
  );
}
