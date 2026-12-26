import 'package:material_ui/material_ui.dart';

import '../../app/landscape.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/pediatric.dart';
import '../agenda/agenda_logic.dart';
import '../agenda/pediatric_builder.dart';
import 'add_question_sheet.dart';
import 'frequent_questions.dart';
import '../journal/prep_summary_screen.dart';
import '../koko/koko_help.dart';
import '../../app/confirm.dart';
import '../../app/koko_snack.dart';

/// La boîte à questions pour le pédiatre, partagée entre les deux parents.
class QuestionsScreen extends StatefulWidget {
  const QuestionsScreen({super.key});
  @override
  State<QuestionsScreen> createState() => _QuestionsScreenState();
}

class _QuestionsScreenState extends State<QuestionsScreen> {
  QuestionStatus _tab = QuestionStatus.pending;

  static const _order = [
    QuestionStatus.pending,
    QuestionStatus.postponed,
    QuestionStatus.asked,
  ];

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return PediatricBuilder(
      builder: (context, o, _) {
        final list = o.questions.where((q) => q.status == _tab).toList()
          ..sort(
            (a, b) => a.important == b.important
                ? b.meta.createdAt.compareTo(a.meta.createdAt)
                : (a.important ? -1 : 1),
          );
        int count(QuestionStatus st) =>
            o.questions.where((q) => q.status == st).length;
        return KScaffold(
          appBar: AppBar(
            title: const Text('Boîte à questions'),
            actions: const [KokoHelpButton(HelpTopic.questions)],
          ),
          side: [
            SideTabs(
              [
                'À poser (${count(QuestionStatus.pending)})',
                'Reportées (${count(QuestionStatus.postponed)})',
                'Posées (${count(QuestionStatus.asked)})',
              ],
              index: _order.indexOf(_tab),
              select: (i) => setState(() => _tab = _order[i]),
            ),
          ],
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'fab-questions',
            backgroundColor: KColors.accent,
            foregroundColor: Colors.white,
            onPressed: () => showQuestionSheet(
              context,
              overview: o,
              childId: s.selectedChildId.value!,
            ),
            icon: const Icon(Icons.add),
            label: const Text(
              'Question',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            children: [
              if (!Land.of(context))
                SegmentedButton<QuestionStatus>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: QuestionStatus.pending,
                      label: Text('À poser (${count(QuestionStatus.pending)})'),
                    ),
                    ButtonSegment(
                      value: QuestionStatus.postponed,
                      label: Text(
                        'Reportées (${count(QuestionStatus.postponed)})',
                      ),
                    ),
                    ButtonSegment(
                      value: QuestionStatus.asked,
                      label: Text('Posées (${count(QuestionStatus.asked)})'),
                    ),
                  ],
                  selected: {_tab},
                  onSelectionChanged: (v) => setState(() => _tab = v.first),
                ),
              const SizedBox(height: 12),
              if (_tab == QuestionStatus.pending)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () async {
                      final n = await showFrequentQuestions(
                        context,
                        childId: s.selectedChildId.value!,
                        existing: o.questions,
                      );
                      if (n != null && n > 0 && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          KokoSnackBar(
                            content: Text(
                              '$n question${n > 1 ? 's' : ''} ajoutée${n > 1 ? 's' : ''}.',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.playlist_add_check),
                    label: const Text('Questions fréquentes, prêtes à cocher'),
                  ),
                ),
              if (_tab == QuestionStatus.pending && o.nextPediatric != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () =>
                        openPrepSummary(context, o.nextPediatric!.id),
                    icon: const Icon(Icons.insights),
                    label: const Text(
                      'Synthèse du journal depuis le dernier RDV',
                    ),
                  ),
                ),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _tab == QuestionStatus.pending
                        ? 'Aucune question pour l’instant. Dès qu’une idée vous vient, notez-la ici : elle sera prête le jour du RDV.'
                        : 'Rien ici pour le moment.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: KColors.muted),
                  ),
                ),
              ...Land.columns(context, [
                for (final q in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: QuestionTile(question: q, overview: o),
                  ),
              ]),
            ],
          ),
        );
      },
    );
  }
}

class QuestionTile extends StatelessWidget {
  const QuestionTile({
    super.key,
    required this.question,
    required this.overview,
  });
  final PediatricQuestion question;
  final PediatricOverview overview;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final q = question;
    final target = overview.targetOf(q);
    final mine = q.meta.createdBy == s.me.uid;
    return Dismissible(
      key: ValueKey(q.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: KColors.alert,
          borderRadius: BorderRadius.circular(KColors.radius),
        ),
        child: const Text(
          'Corbeille',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      ),
      confirmDismiss: (_) =>
          confirmDelete(context, 'Supprimer cette question ?', message: q.text),
      onDismissed: (_) => s.questions.softDelete(q),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(KColors.radius),
          onTap: () => showQuestionSheet(
            context,
            overview: overview,
            childId: q.childId,
            editing: q,
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: 6, right: 10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: q.important ? KColors.important : KColors.sage,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        q.text,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _Tag(q.category.label, KColors.soft),
                          if (q.important) _Tag('Important', KColors.alertSoft),
                          if (target != null && q.isOpen)
                            _Tag(
                              'Pour le ${frDayShort(target.scheduledAt)}',
                              KColors.sand,
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${mine ? 'Vous' : 'L’autre parent'} · ${frDayShort(q.meta.createdAt)} à ${frTime(q.meta.createdAt)}',
                        style: TextStyle(fontSize: 12, color: KColors.muted),
                      ),
                      if (q.answer?.isNotEmpty == true) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Réponse : ${q.answer}',
                          style: TextStyle(
                            fontSize: 14,
                            color: KColors.sageDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.color);
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
    ),
  );
}
