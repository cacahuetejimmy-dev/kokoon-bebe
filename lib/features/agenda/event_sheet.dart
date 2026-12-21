import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/family_event.dart';
import '../../core/models/treatment.dart';
import '../family_data/family_data.dart';

/// Ajouter ou modifier un événement du calendrier familial.
Future<void> showEventSheet(
  BuildContext context, {
  required FamilyData data,
  FamilyEvent? existing,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: KColors.cream,
  builder: (_) => _EventSheet(data: data, existing: existing),
);

class _EventSheet extends StatefulWidget {
  const _EventSheet({required this.data, this.existing});
  final FamilyData data;
  final FamilyEvent? existing;
  @override
  State<_EventSheet> createState() => _EventSheetState();
}

class _EventSheetState extends State<_EventSheet> {
  late final _title = TextEditingController(text: widget.existing?.title);
  late String _cat = widget.existing?.category ?? 'sortie';
  late DateTime _start =
      widget.existing?.start ??
      DateTime(
        widget.data.now.year,
        widget.data.now.month,
        widget.data.now.day + 1,
      );
  late DateTime _end = widget.existing?.end ?? _start;
  late final Set<String> _kids = {...?widget.existing?.childIds};
  late Giver? _keeper = widget.existing?.keeper;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pick(bool start) async {
    final d = await showDatePicker(
      context: context,
      initialDate: start ? _start : _end,
      firstDate: DateTime(widget.data.now.year - 1),
      lastDate: DateTime(widget.data.now.year + 3),
    );
    if (d == null) return;
    setState(() {
      if (start) {
        _start = d;
        if (_end.isBefore(_start)) _end = _start;
      } else {
        _end = d.isBefore(_start) ? _start : d;
      }
    });
  }

  Future<void> _newCategory() async {
    final s = SessionScope.of(context);
    final c = TextEditingController();
    var color = 0xFF5E9E6E;
    const colors = [
      0xFF5E9E6E,
      0xFF4E8FB8,
      0xFFC0703A,
      0xFF8B6BB8,
      0xFFD0567A,
      0xFFB89A2E,
    ];
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Nouvelle catégorie'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: c,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Ex. Piscine, Baby-gym',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final k in colors)
                    GestureDetector(
                      onTap: () => set(() => color = k),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Color(k),
                        child: color == k
                            ? const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 18,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Créer'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && c.text.trim().isNotEmpty) {
      final created = s.categories.create(
        CustomCategory(
          s.categories.newMeta(),
          label: c.text.trim(),
          color: color,
        ),
      );
      setState(() => _cat = created.value.id);
    }
    c.dispose();
  }

  void _save() {
    final s = SessionScope.of(context);
    final title = _title.text.trim().isEmpty
        ? widget.data.categoryOf(_cat).label
        : _title.text.trim();
    if (_end.isBefore(_start)) {
      setState(() => _error = 'La fin est avant le début.');
      return;
    }
    if (widget.existing == null) {
      s.events.create(
        FamilyEvent(
          s.events.newMeta(),
          title: title,
          category: _cat,
          start: _start,
          end: _end,
          childIds: _kids.toList(),
          keeper: _keeper,
        ),
      );
    } else {
      s.events.update(widget.existing!, {
        'title': title,
        'category': _cat,
        'start': _start,
        'end': _end,
        'childIds': _kids.toList(),
        'keeper': _keeper?.name,
      });
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final cats = [...widget.data.categories];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? 'Ajouter au calendrier' : 'Modifier',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in cats)
                  ChoiceChip(
                    avatar: CircleAvatar(
                      backgroundColor: Color(c.color),
                      radius: 6,
                    ),
                    label: Text(c.label),
                    selected: _cat == c.key,
                    onSelected: (_) => setState(() {
                      _cat = c.key;
                      if (c.key == 'fermeture') _keeper ??= Giver.mamie;
                      if (c.key == 'vacances') _keeper ??= Giver.parents;
                    }),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: const Text('Catégorie'),
                  onPressed: _newCategory,
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Titre (facultatif)',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pick(true),
                    child: Text('Du ${frDayShort(_start)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pick(false),
                    child: Text('Au ${frDayShort(_end)}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const SectionLabel('Pour qui'),
            Wrap(
              spacing: 6,
              children: [
                FilterChip(
                  label: const Text('Toute la famille'),
                  selected: _kids.isEmpty,
                  onSelected: (_) => setState(_kids.clear),
                ),
                for (final k in widget.data.children)
                  FilterChip(
                    label: Text(k.firstName),
                    selected: _kids.contains(k.id),
                    onSelected: (on) => setState(
                      () => on ? _kids.add(k.id) : _kids.remove(k.id),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const SectionLabel('Qui garde ces jours-là ?'),
            DropdownButton<Giver?>(
              isExpanded: true,
              value: _keeper,
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('Comme d’habitude'),
                ),
                for (final g in Giver.values.where(
                  (g) => g != Giver.selonGarde,
                ))
                  DropdownMenuItem(value: g, child: Text(g.label)),
              ],
              onChanged: (g) => setState(() => _keeper = g),
            ),
            const Text(
              'Les prises « selon la garde » suivent ce choix (ex. mamie quand la crèche est fermée).',
              style: TextStyle(fontSize: 12.5, color: KColors.muted),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: const TextStyle(color: KColors.alert),
                ),
              ),
            const SizedBox(height: 16),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Enregistrer'),
              ),
            ),
            if (widget.existing != null)
              TextButton(
                onPressed: () {
                  s.events.softDelete(widget.existing!);
                  Navigator.pop(context);
                },
                child: const Text('Supprimer'),
              ),
          ],
        ),
      ),
    );
  }
}
