import 'package:material_ui/material_ui.dart';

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
        final used = <Vaccination>{};
        Vaccination? match(String name) {
          final v = done
              .where((d) => d.name == name && !used.contains(d))
              .firstOrNull;
          if (v != null) used.add(v);
          return v;
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            const Text(
              'Repères du calendrier vaccinal (France, 2025). Le carnet de santé et le pédiatre font foi.',
              style: TextStyle(color: KColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            for (final (months, label, names) in vaccineSchedule) ...[
              Builder(
                builder: (context) {
                  final due = DateTime(
                    child.birthDate.year,
                    child.birthDate.month + months,
                    child.birthDate.day,
                  );
                  final rows = [for (final n in names) (n, match(n))];
                  final allDone = rows.every((r) => r.$2 != null);
                  final late =
                      !allDone &&
                      now.isAfter(due.add(const Duration(days: 30)));
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: allDone
                        ? KColors.soft
                        : (late ? KColors.warm : Colors.white),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 8, 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$label · ${allDone ? 'fait' : (now.isBefore(due) ? 'vers le ${frDate(due)}' : 'à faire')}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          for (final (n, v) in rows)
                            Row(
                              children: [
                                Icon(
                                  v == null
                                      ? Icons.radio_button_unchecked
                                      : Icons.check_circle,
                                  size: 20,
                                  color: v == null
                                      ? KColors.muted
                                      : KColors.sageDark,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    v == null
                                        ? n
                                        : '$n · ${frDayShort(v.date)}${v.lot == null ? '' : ' · lot ${v.lot}'}',
                                  ),
                                ),
                                if (v == null)
                                  TextButton(
                                    onPressed: () => _record(context, n),
                                    child: const Text('Fait'),
                                  )
                                else
                                  IconButton(
                                    tooltip: 'Annuler',
                                    icon: const Icon(Icons.undo, size: 18),
                                    onPressed: () =>
                                        s.vaccinations.softDelete(v),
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
                leading: const Icon(
                  Icons.vaccines_outlined,
                  color: KColors.sageDark,
                ),
                title: Text(v.name),
                subtitle: Text(frDate(v.date)),
              ),
          ],
        );
      },
    );
  }

  Future<void> _record(BuildContext context, String? name) async {
    final s = SessionScope.of(context);
    final r = await showDialog<(String, DateTime, String?)>(
      context: context,
      builder: (_) => _VaccineDialog(name: name, now: s.clock()),
    );
    if (r == null) return;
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

class _VaccineDialog extends StatefulWidget {
  const _VaccineDialog({this.name, required this.now});
  final String? name;
  final DateTime now;
  @override
  State<_VaccineDialog> createState() => _VaccineDialogState();
}

class _VaccineDialogState extends State<_VaccineDialog> {
  late final _name = TextEditingController(text: widget.name);
  final _lot = TextEditingController();
  late DateTime _date = widget.now;

  @override
  void dispose() {
    _name.dispose();
    _lot.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Vaccin fait'),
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
