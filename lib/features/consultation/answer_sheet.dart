import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/pediatric.dart';

/// Noter la réponse du médecin à une question (au cabinet ou plus tard).
Future<void> showAnswerSheet(
  BuildContext context,
  PediatricQuestion question,
  Appointment appointment,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: KColors.cream,
  builder: (_) => SessionScope(
    session: SessionScope.of(context),
    child: _AnswerSheet(question: question, appointment: appointment),
  ),
);

class _AnswerSheet extends StatefulWidget {
  const _AnswerSheet({required this.question, required this.appointment});
  final PediatricQuestion question;
  final Appointment appointment;

  @override
  State<_AnswerSheet> createState() => _AnswerSheetState();
}

class _AnswerSheetState extends State<_AnswerSheet> {
  late final _answer = TextEditingController(text: widget.question.answer);

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  void _save(QuestionStatus status) {
    final s = SessionScope.of(context);
    final text = _answer.text.trim();
    s.questions.update(widget.question, {
      'status': status.name,
      'answer': text.isEmpty ? null : text,
      // Une question posée reste attachée à ce RDV ; reportée, elle repart
      // vers le prochain RDV chez le pédiatre.
      'appointmentId': status == QuestionStatus.postponed
          ? null
          : widget.appointment.id,
    });
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    final asked = q.status == QuestionStatus.asked;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            q.text,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _answer,
            minLines: 2,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Réponse du médecin',
              hintText: 'Facultatif : vous pourrez compléter après le RDV',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              icon: const Icon(Icons.check),
              label: Text(asked ? 'Enregistrer' : 'Question posée'),
              onPressed: () => _save(QuestionStatus.asked),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (asked)
                Expanded(
                  child: TextButton(
                    onPressed: () => _save(QuestionStatus.pending),
                    child: const Text('Remettre à poser'),
                  ),
                ),
              Expanded(
                child: TextButton(
                  onPressed: () => _save(QuestionStatus.postponed),
                  child: const Text('Reporter au prochain RDV'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
