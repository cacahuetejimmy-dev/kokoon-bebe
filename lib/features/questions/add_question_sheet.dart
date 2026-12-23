import 'package:material_ui/material_ui.dart';

import '../coach/coach.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/pediatric.dart';
import '../agenda/agenda_logic.dart';
import 'frequent_questions.dart';
import '../../app/haptics.dart';

/// Ajout (ou modification) d'une question. Le texte est gardé en brouillon
/// à chaque frappe : rien n'est perdu si l'app se ferme.
Future<void> showQuestionSheet(
  BuildContext context, {
  required PediatricOverview overview,
  required String childId,
  PediatricQuestion? editing,
  String? targetAppointmentId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: KColors.cream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _QuestionSheet(
      overview: overview,
      childId: childId,
      editing: editing,
      initialTarget: targetAppointmentId,
    ),
  );
}

class _QuestionSheet extends StatefulWidget {
  const _QuestionSheet({
    required this.overview,
    required this.childId,
    this.editing,
    this.initialTarget,
  });
  final PediatricOverview overview;
  final String childId;
  final PediatricQuestion? editing;
  final String? initialTarget;

  @override
  State<_QuestionSheet> createState() => _QuestionSheetState();
}

class _QuestionSheetState extends State<_QuestionSheet> {
  late final TextEditingController _text;
  late QuestionCategory _cat;
  late bool _important;
  String? _target;
  late final String _draftKey;
  bool _restored = false;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _text = TextEditingController(text: e?.text ?? '');
    _cat = e?.category ?? QuestionCategory.autre;
    _important = e?.important ?? false;
    _target = e?.appointmentId ?? widget.initialTarget;
    _draftKey = e == null ? 'question:new' : 'question:${e.id}';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_restored || widget.editing != null) return;
    _restored = true;
    final draft = SessionScope.of(context).drafts.read(_draftKey);
    if (draft != null) {
      _text.text = draft.fields['text'] as String? ?? '';
      _cat =
          QuestionCategory.values
              .where((c) => c.name == draft.fields['category'])
              .firstOrNull ??
          _cat;
      _important = draft.fields['important'] == true;
    }
  }

  void _saveDraft() => SessionScope.of(context).drafts.save(_draftKey, {
    'text': _text.text,
    'category': _cat.name,
    'important': _important,
  });

  Future<void> _submit() async {
    final s = SessionScope.of(context);
    final text = _text.text.trim();
    if (text.isEmpty) return;
    final e = widget.editing;
    if (e == null) {
      s.questions.create(
        PediatricQuestion(
          s.questions.newMeta(),
          childId: widget.childId,
          text: text,
          category: _cat,
          important: _important,
          appointmentId: _target,
        ),
      );
    } else {
      s.questions.update(e, {
        'text': text,
        'category': _cat.name,
        'important': _important,
        'appointmentId': _target,
      });
    }
    await s.drafts.discard(_draftKey);
    if (!mounted) return;
    Haptics.success(context);
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.overview;
    final targets = <(String?, String)>[
      (
        null,
        o.nextPediatric == null
            ? 'Prochain pédiatre'
            : 'Prochain pédiatre (${frDayShort(o.nextPediatric!.scheduledAt)})',
      ),
      for (final a in o.upcoming)
        (a.id, '${capitalize(frDayShort(a.scheduledAt))} · ${o.whoOf(a)}'),
    ];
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
            Text(
              widget.editing == null
                  ? 'Nouvelle question'
                  : 'Modifier la question',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            CoachTarget(
              id: 'q-field',
              child: TextField(
                controller: _text,
                autofocus: widget.editing == null,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => _saveDraft(),
                decoration: const InputDecoration(
                  hintText:
                      'Ex. Il respire bruyamment la nuit, est-ce normal ?',
                ),
              ),
            ),
            if (widget.editing == null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () async {
                    final nav = Navigator.of(context);
                    final n = await showFrequentQuestions(
                      context,
                      childId: widget.childId,
                      existing: widget.overview.questions,
                    );
                    if (n != null && n > 0 && _text.text.trim().isEmpty) {
                      nav.pop();
                    }
                  },
                  icon: const Icon(Icons.playlist_add_check, size: 20),
                  label: const Text('Choisir parmi les questions fréquentes'),
                ),
              ),
            const SizedBox(height: 14),
            const Text('Thème', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in QuestionCategory.values)
                  ChoiceChip(
                    label: Text(c.label),
                    selected: _cat == c,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _cat == c ? Colors.white : KColors.ink,
                    ),
                    onSelected: (_) {
                      setState(() => _cat = c);
                      _saveDraft();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 10),
            CoachTarget(
              id: 'q-important',
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Important : à poser en premier',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                value: _important,
                onChanged: (v) {
                  setState(() => _important = v);
                  _saveDraft();
                },
              ),
            ),
            const Text(
              'Pour quel RDV ?',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String?>(
              initialValue: _target,
              isExpanded: true,
              items: [
                for (final t in targets)
                  DropdownMenuItem(
                    value: t.$1,
                    child: Text(t.$2, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _target = v),
            ),
            const SizedBox(height: 18),
            ListenableBuilder(
              listenable: _text,
              builder: (_, _) => CoachTarget(
                id: 'q-save',
                child: FilledButton(
                  onPressed: _text.text.trim().isEmpty ? null : _submit,
                  child: Text(
                    widget.editing == null
                        ? 'Ajouter la question'
                        : 'Enregistrer',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
