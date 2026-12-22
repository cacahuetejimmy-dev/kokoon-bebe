import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/treatment.dart';
import '../../app/haptics.dart';
import 'medication_names.dart';

/// Ajouter ou modifier un traitement : médicament, dose, moments, qui donne,
/// durée.
Future<void> showTreatmentSheet(
  BuildContext context, {
  required String childId,
  Treatment? existing,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: KColors.cream,
  builder: (_) => _TreatmentSheet(childId: childId, existing: existing),
);

class _TreatmentSheet extends StatefulWidget {
  const _TreatmentSheet({required this.childId, this.existing});
  final String childId;
  final Treatment? existing;

  @override
  State<_TreatmentSheet> createState() => _TreatmentSheetState();
}

class _TreatmentSheetState extends State<_TreatmentSheet> {
  late final _name = TextEditingController(text: widget.existing?.medication);
  late final _dose = TextEditingController(text: widget.existing?.dose);

  /// Médicaments déjà donnés dans la famille : proposés en premier.
  List<String> _known = const [];
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    SessionScope.of(context).treatments.watchItems().first.then((all) {
      if (!mounted) return;
      setState(
        () => _known = {
          for (final t in all)
            if (t.medication.trim().isNotEmpty) t.medication.trim(),
        }.toList(),
      );
    }).ignore();
  }

  late final _notes = TextEditingController(text: widget.existing?.notes);
  late final Map<DoseSlot, DosePlan> _plans = {
    for (final p in widget.existing?.plans ?? const <DosePlan>[]) p.slot: p,
  };
  late int? _days = widget.existing == null
      ? 5
      : widget.existing!.endDate == null
      ? null
      : widget.existing!.endDate!
                .difference(widget.existing!.startDate)
                .inDays +
            1;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _dose.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickTime(DoseSlot slot) async {
    final p = _plans[slot]!;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: p.minutes ~/ 60, minute: p.minutes % 60),
    );
    if (t != null) {
      setState(
        () => _plans[slot] = DosePlan(
          slot: slot,
          minutes: t.hour * 60 + t.minute,
          giver: p.giver,
        ),
      );
    }
  }

  void _save() {
    final s = SessionScope.of(context);
    if (_name.text.trim().isEmpty || _dose.text.trim().isEmpty) {
      setState(() => _error = 'Indiquez le médicament et la dose.');
      return;
    }
    if (_plans.isEmpty) {
      setState(() => _error = 'Choisissez au moins un moment de prise.');
      return;
    }
    final now = s.clock();
    final start =
        widget.existing?.startDate ?? DateTime(now.year, now.month, now.day);
    final end = _days == null
        ? null
        : DateTime(start.year, start.month, start.day + _days! - 1);
    final plans = _plans.values.toList()
      ..sort((a, b) => a.minutes.compareTo(b.minutes));
    final notes = _notes.text.trim();
    if (widget.existing == null) {
      s.treatments.create(
        Treatment(
          s.treatments.newMeta(),
          childId: widget.childId,
          medication: _name.text.trim(),
          dose: _dose.text.trim(),
          plans: plans,
          startDate: start,
          endDate: end,
          notes: notes.isEmpty ? null : notes,
        ),
      );
    } else {
      s.treatments.update(widget.existing!, {
        'medication': _name.text.trim(),
        'dose': _dose.text.trim(),
        'plans': [for (final p in plans) p.toMap()],
        'endDate': end,
        'notes': notes.isEmpty ? null : notes,
      });
    }
    Haptics.success(context);
    Navigator.pop(context);
  }

  InputDecoration _dec(String l, [String? hint]) => InputDecoration(
    labelText: l,
    hintText: hint,
    border: const OutlineInputBorder(),
    filled: true,
    fillColor: KColors.card,
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null
                  ? 'Nouveau traitement'
                  : 'Modifier le traitement',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: _dec('Médicament', 'Tapez 2 lettres : Dol, Amox…'),
              onChanged: (_) => setState(() {}),
            ),
            Builder(
              builder: (context) {
                final known = _known;
                final list = suggestMedications(_name.text, known: known);
                if (list.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final m in list)
                        ActionChip(
                          avatar: Icon(
                            known.contains(m)
                                ? Icons.history
                                : Icons.medication_outlined,
                            size: 16,
                          ),
                          label: Text(m),
                          onPressed: () {
                            Haptics.tap(context);
                            setState(() {
                              _name.text = m;
                              _name.selection = TextSelection.collapsed(
                                offset: m.length,
                              );
                            });
                          },
                        ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _dose,
              decoration: _dec('Dose à chaque prise', 'Ex. 2,5 ml, 1 sachet'),
            ),
            const SizedBox(height: 14),
            const SectionLabel('Moments et qui donne'),
            for (final slot in DoseSlot.values)
              _SlotRow(
                slot: slot,
                plan: _plans[slot],
                onToggle: (on) => setState(() {
                  if (on) {
                    _plans[slot] = DosePlan(
                      slot: slot,
                      minutes: slot.defaultMinutes,
                    );
                  } else {
                    _plans.remove(slot);
                  }
                }),
                onTime: () => _pickTime(slot),
                onGiver: (g) => setState(
                  () => _plans[slot] = DosePlan(
                    slot: slot,
                    minutes: _plans[slot]!.minutes,
                    giver: g,
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                '« Selon la garde » : la crèche, la nounou ou mamie pour midi et le goûter les jours où elles gardent l’enfant, les parents sinon.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: KColors.muted,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const SectionLabel('Durée'),
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed: _days == null || _days! <= 1
                      ? null
                      : () => setState(() => _days = _days! - 1),
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: Text(
                    _days == null
                        ? 'En continu'
                        : '$_days jour${_days! > 1 ? 's' : ''}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: () => setState(() => _days = (_days ?? 0) + 1),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            Align(
              child: TextButton(
                onPressed: () =>
                    setState(() => _days = _days == null ? 5 : null),
                child: Text(
                  _days == null
                      ? 'Fixer une durée'
                      : 'En continu (vitamine D…)',
                ),
              ),
            ),
            TextField(
              controller: _notes,
              minLines: 1,
              maxLines: 3,
              decoration: _dec('Consigne (facultatif)', 'Ex. pendant le repas'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(
                  color: KColors.alert,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _save,
                child: Text(
                  widget.existing == null
                      ? 'Ajouter le traitement'
                      : 'Enregistrer',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.slot,
    required this.plan,
    required this.onToggle,
    required this.onTime,
    required this.onGiver,
  });
  final DoseSlot slot;
  final DosePlan? plan;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTime;
  final ValueChanged<Giver> onGiver;

  @override
  Widget build(BuildContext context) {
    final on = plan != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 108,
            child: FilterChip(
              label: Text(slot.label),
              selected: on,
              onSelected: onToggle,
            ),
          ),
          if (on) ...[
            TextButton(onPressed: onTime, child: Text(plan!.time)),
            Expanded(
              child: DropdownButton<Giver>(
                isExpanded: true,
                value: plan!.giver,
                items: [
                  for (final g in Giver.values)
                    DropdownMenuItem(value: g, child: Text(g.label)),
                ],
                onChanged: (g) => g == null ? null : onGiver(g),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
