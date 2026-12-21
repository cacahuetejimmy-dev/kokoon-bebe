import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/child.dart';

/// Ajouter un enfant, ou modifier sa fiche.
Future<void> showChildSheet(BuildContext context, {Child? child}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: KColors.cream,
      builder: (_) => _ChildSheet(child: child),
    );

class _ChildSheet extends StatefulWidget {
  const _ChildSheet({this.child});
  final Child? child;
  @override
  State<_ChildSheet> createState() => _ChildSheetState();
}

class _ChildSheetState extends State<_ChildSheet> {
  late final _name = TextEditingController(text: widget.child?.firstName);
  late final _allergies = TextEditingController(
    text: widget.child?.allergies.join(', '),
  );
  late final _history = TextEditingController(
    text: widget.child?.medicalHistory,
  );
  late DateTime? _birth = widget.child?.birthDate;
  late Sex _sex = widget.child?.sex ?? Sex.nonPrecise;
  late String? _blood = widget.child?.bloodGroup;

  @override
  void dispose() {
    _name.dispose();
    _allergies.dispose();
    _history.dispose();
    super.dispose();
  }

  Future<void> _pickBirth() async {
    final now = SessionScope.of(context).clock();
    final d = await showDatePicker(
      context: context,
      initialDate: _birth ?? now,
      firstDate: DateTime(now.year - 18),
      lastDate: now.add(const Duration(days: 270)),
      locale: const Locale('fr'),
    );
    if (d != null) setState(() => _birth = d);
  }

  void _save() {
    final s = SessionScope.of(context);
    final name = _name.text.trim();
    if (name.isEmpty || _birth == null) return;
    final allergies = [
      for (final a in _allergies.text.split(','))
        if (a.trim().isNotEmpty) a.trim(),
    ];
    final history = _history.text.trim().isEmpty ? null : _history.text.trim();
    final c = widget.child;
    if (c == null) {
      final id = s.children.newMeta();
      s.children.create(
        Child(
          id,
          firstName: name,
          birthDate: _birth!,
          sex: _sex,
          bloodGroup: _blood,
          allergies: allergies,
          medicalHistory: history,
        ),
      );
      s.selectedChildId.value = id.id;
    } else {
      s.children.update(
        c,
        Child(
          c.meta,
          firstName: name,
          birthDate: _birth!,
          sex: _sex,
          bloodGroup: _blood,
          allergies: allergies,
          medicalHistory: history,
        ).toFields(),
      );
    }
    Navigator.pop(context);
  }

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
              widget.child == null
                  ? 'Ajouter un enfant'
                  : 'Fiche de ${widget.child!.firstName}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Prénom',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _pickBirth,
              icon: const Icon(Icons.cake_outlined),
              label: Text(
                _birth == null
                    ? 'Date de naissance'
                    : 'Né(e) le ${frDate(_birth!)}',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: [
                for (final (v, l) in [
                  (Sex.fille, 'Fille'),
                  (Sex.garcon, 'Garçon'),
                  (Sex.nonPrecise, 'Non précisé'),
                ])
                  ChoiceChip(
                    label: Text(l),
                    selected: _sex == v,
                    onSelected: (_) => setState(() => _sex = v),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String?>(
              initialValue: _blood,
              decoration: const InputDecoration(
                labelText: 'Groupe sanguin',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('Inconnu')),
                for (final g in [
                  'O+',
                  'O-',
                  'A+',
                  'A-',
                  'B+',
                  'B-',
                  'AB+',
                  'AB-',
                ])
                  DropdownMenuItem(value: g, child: Text(g)),
              ],
              onChanged: (v) => setState(() => _blood = v),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _allergies,
              decoration: const InputDecoration(
                labelText: 'Allergies (séparées par des virgules)',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _history,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Antécédents, naissance, à savoir',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Enregistrer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
