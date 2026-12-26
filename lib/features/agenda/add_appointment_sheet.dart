import 'package:material_ui/material_ui.dart';

import '../coach/coach.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/pediatric.dart';
import 'agenda_logic.dart';
import '../../app/koko_snack.dart';

/// Nouveau RDV (souvent pris des mois à l'avance).
Future<void> showAppointmentSheet(
  BuildContext context, {
  required PediatricOverview overview,
  required String childId,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: KColors.cream,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (_) => _AppointmentSheet(overview: overview, childId: childId),
);

class _AppointmentSheet extends StatefulWidget {
  const _AppointmentSheet({required this.overview, required this.childId});
  final PediatricOverview overview;
  final String childId;
  @override
  State<_AppointmentSheet> createState() => _AppointmentSheetState();
}

class _AppointmentSheetState extends State<_AppointmentSheet> {
  String? _practitionerId;
  final _newName = TextEditingController();
  PractitionerKind _newKind = PractitionerKind.pediatre;
  DateTime? _day;
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);
  final _reason = TextEditingController();
  bool _vaccine = false;

  @override
  void initState() {
    super.initState();
    _practitionerId = widget.overview.practitioners.values.firstOrNull?.id;
  }

  @override
  void dispose() {
    _newName.dispose();
    _reason.dispose();
    super.dispose();
  }

  bool get _creatingPro => _practitionerId == null;
  bool get _valid =>
      _day != null && (!_creatingPro || _newName.text.trim().isNotEmpty);

  void _save() {
    final s = SessionScope.of(context);
    var proId = _practitionerId;
    if (proId == null) {
      final p = Practitioner(
        s.practitioners.newMeta(),
        name: _newName.text.trim(),
        kind: _newKind,
      );
      s.practitioners.create(p);
      proId = p.id;
    }
    final at = DateTime(
      _day!.year,
      _day!.month,
      _day!.day,
      _time.hour,
      _time.minute,
    );
    s.appointments.create(
      Appointment(
        s.appointments.newMeta(),
        childId: widget.childId,
        scheduledAt: at,
        practitionerId: proId,
        reason: _vaccine ? AppointmentReason.vaccin : AppointmentReason.suivi,
        reasonDetail: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
        withVaccine: _vaccine,
      ),
    );
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      KokoSnackBar(
        content: Text(
          'RDV ajouté pour le ${frDayIn(at, s.clock())} à ${frTime(at)}.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pros = widget.overview.practitioners.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final now = SessionScope.of(context).clock();
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Nouveau RDV',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            const Text(
              'Avec qui ?',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final p in pros)
                  ChoiceChip(
                    label: Text('${p.name} · ${p.kind.label}'),
                    selected: _practitionerId == p.id,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _practitionerId == p.id
                          ? Colors.white
                          : KColors.ink,
                    ),
                    onSelected: (_) => setState(() => _practitionerId = p.id),
                  ),
                ChoiceChip(
                  label: const Text('+ Autre praticien'),
                  selected: _creatingPro,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _creatingPro ? Colors.white : KColors.ink,
                  ),
                  onSelected: (_) => setState(() => _practitionerId = null),
                ),
              ],
            ),
            if (_creatingPro) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _newName,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Nom (ex. Dr Paul Roux)',
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<PractitionerKind>(
                initialValue: _newKind,
                items: [
                  for (final k in PractitionerKind.values)
                    DropdownMenuItem(value: k, child: Text(k.label)),
                ],
                onChanged: (v) => setState(() => _newKind = v ?? _newKind),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.event),
                    label: Text(
                      _day == null
                          ? 'Choisir la date'
                          : capitalize(frDayIn(_day!, now)),
                    ),
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: _day ?? now,
                        firstDate: DateTime(now.year - 1),
                        lastDate: DateTime(now.year + 3),
                        locale: const Locale('fr'),
                      );
                      if (d != null) setState(() => _day = d);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.schedule),
                  label: Text(
                    frTime(DateTime(0, 1, 1, _time.hour, _time.minute)),
                  ),
                  onPressed: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: _time,
                    );
                    if (t != null) setState(() => _time = t);
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _reason,
              decoration: const InputDecoration(
                hintText: 'Motif (ex. visite du 6e mois)',
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Vaccin prévu',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Ajoute le mémo : patchs 45 min à 1 h avant, vaccins à sortir du frigo.',
              ),
              value: _vaccine,
              onChanged: (v) => setState(() => _vaccine = v),
            ),
            const SizedBox(height: 10),
            CoachTarget(
              id: 'rdv-save',
              child: FilledButton(
                onPressed: _valid ? _save : null,
                child: const Text('Ajouter le RDV'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
